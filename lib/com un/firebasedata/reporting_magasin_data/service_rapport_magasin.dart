import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_produit_magasin.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_ajustement.dart';
import 'package:intl/intl.dart';

/// Service pour gérer les données des rapports pour les gérants de magasin
class ServiceReporting {
  // Singleton pattern
  static final ServiceReporting _instance = ServiceReporting._internal();
  factory ServiceReporting() => _instance;
  ServiceReporting._internal();

  // Instance de FirebaseFirestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Gestionnaires associés
  final GestionnaireProduitsMagasin _gestionnaireProduits =
      GestionnaireProduitsMagasin();
  final GestionnaireAjustementBon _gestionnaireAjustement =
      GestionnaireAjustementBon();

  /// Récupère les données des ventes pour une période spécifique
  /// Retourne les données formatées pour l'affichage et les graphiques
  Future<Map<String, dynamic>> getReportingVentes({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String? vendeurId,
    bool inclureVentesAnnulees = false,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      // Par défaut, on prend les 30 derniers jours
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Construire la requête
      Query query = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .orderBy('date', descending: true);

      // Filtrer par dates
      query = query
          .where('date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(finPeriode));

      // Filtrer par vendeur si spécifié
      if (vendeurId != null && vendeurId.isNotEmpty) {
        query = query.where('idVendeur', isEqualTo: vendeurId);
      }

      // Exclure les ventes annulées par défaut
      if (!inclureVentesAnnulees) {
        query = query.where('annule', isEqualTo: false);
      }

      // Exécuter la requête
      QuerySnapshot snapshot = await query.get();

      if (snapshot.docs.isEmpty) {
        return {
          'success': true,
          'message': 'Aucune vente trouvée pour cette période',
          'donnees': _creerDonneesVentesVides(debutPeriode, finPeriode),
        };
      }

      // Structures pour stocker les données agrégées
      Map<String, num> venteParJour = {};
      Map<String, num> ventesParProduit = {};
      Map<String, num> ventesParVendeur = {};
      List<Map<String, dynamic>> ventesData = [];

      // Variables pour calculer les totaux
      num totalVentes = 0;
      num totalProduits = 0;
      num montantMaxJour = 0;
      num montantMinJour = double.infinity;
      int nombreVentes = 0;

      // Calculer le nombre de jours dans la période
      int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;

      // Initialiser les données par jour avec des 0 pour tous les jours de la période
      for (int i = 0; i < nombreJours; i++) {
        DateTime jour = debutPeriode.add(Duration(days: i));
        String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
        venteParJour[jourFormate] = 0;
      }

      // Parcourir les résultats
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Extraire la date de vente
        Timestamp dateVente = data['date'];
        DateTime dateVenteDateTime = dateVente.toDate();
        String jourVente = DateFormat('yyyy-MM-dd').format(dateVenteDateTime);

        // Ajouter au montant total du jour
        num montantVente = data['totalVente'] ?? 0;
        venteParJour[jourVente] = (venteParJour[jourVente] ?? 0) + montantVente;

        // Compter les ventes par vendeur
        String vendeurId = data['idVendeur'] ?? 'inconnu';
        String vendeurNom = data['nomVendeur'] ?? 'Inconnu';
        String vendeurKey = '$vendeurId:$vendeurNom';
        ventesParVendeur[vendeurKey] =
            (ventesParVendeur[vendeurKey] ?? 0) + montantVente;

        // Compter les ventes par produit
        List<dynamic> produits = data['produits'] ?? [];
        for (var produit in produits) {
          String produitId = produit['idProduit'] ?? '';
          String produitNom = produit['nomProduit'] ?? 'Inconnu';
          String produitKey = '$produitId:$produitNom';
          num prixTotal = produit['prixTotalProduit'] ?? 0;

          ventesParProduit[produitKey] =
              (ventesParProduit[produitKey] ?? 0) + prixTotal;
          totalProduits += (produit['qteProduit'] ?? 0);
        }

        // Mettre à jour les totaux
        totalVentes += montantVente;
        nombreVentes++;

        // Ajouter aux données détaillées
        ventesData.add({
          'id': doc.id,
          'date': dateVenteDateTime,
          'montant': montantVente,
          'vendeur': vendeurNom,
          'vendeurId': vendeurId,
          'nombreProduits': produits.length,
          'annule': data['annule'] ?? false,
        });
      }

      // Trouver le min et max par jour
      for (var montant in venteParJour.values) {
        if (montant > montantMaxJour) montantMaxJour = montant;
        if (montant < montantMinJour && montant > 0) montantMinJour = montant;
      }
      if (montantMinJour == double.infinity) montantMinJour = 0;

      // Formater les données pour les graphiques
      List<Map<String, dynamic>> venteParJourGraph =
          venteParJour.entries.map((entry) {
        return {
          'date': entry.key,
          'montant': entry.value,
        };
      }).toList();

      // Trier par date
      venteParJourGraph.sort((a, b) => a['date'].compareTo(b['date']));

      // Préparer les données des tops produits
      List<Map<String, dynamic>> topProduits =
          ventesParProduit.entries.map((entry) {
        List<String> keyParts = entry.key.split(':');
        return {
          'id': keyParts[0],
          'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
          'montant': entry.value,
          'pourcentage': totalVentes > 0
              ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par montant décroissant
      topProduits
          .sort((a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

      // Préparer les données des tops vendeurs
      List<Map<String, dynamic>> topVendeurs =
          ventesParVendeur.entries.map((entry) {
        List<String> keyParts = entry.key.split(':');
        return {
          'id': keyParts[0],
          'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
          'montant': entry.value,
          'pourcentage': totalVentes > 0
              ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par montant décroissant
      topVendeurs
          .sort((a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

      // Calculer quelques statistiques
      num moyenneVentesParJour =
          nombreJours > 0 ? totalVentes / nombreJours : 0;
      num moyenneMontantParVente =
          nombreVentes > 0 ? totalVentes / nombreVentes : 0;
      num moyenneProduitParVente =
          nombreVentes > 0 ? totalProduits / nombreVentes : 0;

      // Regrouper toutes les données
      Map<String, dynamic> resultat = {
        'success': true,
        'donnees': {
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
            'nombreJours': nombreJours,
          },
          'totaux': {
            'montant': totalVentes,
            'nombreVentes': nombreVentes,
            'nombreProduits': totalProduits,
            'moyenneVentesParJour': moyenneVentesParJour,
            'moyenneMontantParVente': moyenneMontantParVente,
            'moyenneProduitParVente': moyenneProduitParVente,
            'montantMaxJour': montantMaxJour,
            'montantMinJour': montantMinJour,
          },
          'graphiques': {
            'venteParJour': venteParJourGraph,
            'topProduits': topProduits.take(10).toList(), // Top 10 seulement
            'topVendeurs': topVendeurs,
          },
          'detailsVentes': ventesData,
        }
      };

      return resultat;
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des données de ventes: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
        'donnees': _creerDonneesVentesVides(dateDebut, dateFin),
      };
    }
  }

  /// Crée une structure de données vide pour les ventes
  Map<String, dynamic> _creerDonneesVentesVides(
      DateTime? dateDebut, DateTime? dateFin) {
    final DateTime now = DateTime.now();
    final DateTime fin = dateFin ?? now;
    final DateTime debut = dateDebut ?? fin.subtract(Duration(days: 30));
    int nombreJours = fin.difference(debut).inDays + 1;

    // Créer une structure de données vide mais complète
    List<Map<String, dynamic>> venteParJourVide = [];
    for (int i = 0; i < nombreJours; i++) {
      DateTime jour = debut.add(Duration(days: i));
      String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
      venteParJourVide.add({
        'date': jourFormate,
        'montant': 0,
      });
    }

    return {
      'periode': {
        'debut': debut,
        'fin': fin,
        'nombreJours': nombreJours,
      },
      'totaux': {
        'montant': 0,
        'nombreVentes': 0,
        'nombreProduits': 0,
        'moyenneVentesParJour': 0,
        'moyenneMontantParVente': 0,
        'moyenneProduitParVente': 0,
        'montantMaxJour': 0,
        'montantMinJour': 0,
      },
      'graphiques': {
        'venteParJour': venteParJourVide,
        'topProduits': [],
        'topVendeurs': [],
      },
      'detailsVentes': [],
    };
  }

  /// Récupère les données des stocks et mouvements pour une période spécifique
  Future<Map<String, dynamic>> getReportingStock({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String? produitId,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer tous les produits actifs du magasin
      List<ProduitMagasin> produits;
      if (produitId != null && produitId.isNotEmpty) {
        // Récupérer un produit spécifique
        ProduitMagasin? produitSpecifique =
            await _gestionnaireProduits.getProduitMagasin(magasinId, produitId);
        produits = produitSpecifique != null ? [produitSpecifique] : [];
      } else {
        // Récupérer tous les produits
        produits = await _gestionnaireProduits.getProduitsMagasin(magasinId);
      }

      if (produits.isEmpty) {
        return {
          'success': true,
          'message': 'Aucun produit trouvé dans ce magasin',
          'donnees': _creerDonneesStockVides(debutPeriode, finPeriode),
        };
      }

      // Récupérer les informations du magasin pour avoir le nom
      DocumentSnapshot magasinSnapshot =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinSnapshot.exists) {
        Map<String, dynamic> magasinData =
            magasinSnapshot.data() as Map<String, dynamic>;
        magasinNom = magasinData['nom'] ?? 'Magasin inconnu';
      }

      // Structures pour stocker les données
      List<Map<String, dynamic>> produitsData = [];
      num valeurTotaleStock = 0;
      int nombreProduitsStockCritique = 0;
      int nombreProduitsStockNul = 0;

      // Récupérer les entrées en stock pour la période
      QuerySnapshot entreeSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .where('dateCreation',
              isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
          .where('dateCreation',
              isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
          .orderBy('dateCreation', descending: true)
          .get();

      // Récupérer les ventes (sorties de stock) pour la période
      QuerySnapshot venteSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .where('date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
          .where('annule', isEqualTo: false)
          .orderBy('date', descending: true)
          .get();

      // Comptabiliser les mouvements de stock par produit
      Map<String, Map<String, dynamic>> mouvementsParProduit = {};

      // Traiter les entrées en stock
      for (var doc in entreeSnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        List<dynamic> produitsList = data['produits'] ?? [];

        // Récupérer le nom du fournisseur et s'assurer qu'il est correct
        String fournisseur = data['fournisseur'] ?? 'Fournisseur inconnu';

        // Si le fournisseur est vide ou null, essayer de le récupérer par son ID
        if (fournisseur.isEmpty || fournisseur == 'null') {
          String fournisseurId = data['fournisseurId'] ?? '';
          if (fournisseurId.isNotEmpty) {
            try {
              DocumentSnapshot fournisseurDoc = await _firestore
                  .collection('fournisseurs')
                  .doc(fournisseurId)
                  .get();

              if (fournisseurDoc.exists) {
                Map<String, dynamic> fournisseurData =
                    fournisseurDoc.data() as Map<String, dynamic>;
                fournisseur = fournisseurData['nom'] ?? 'Fournisseur inconnu';
              }
            } catch (e) {
              print('Erreur lors de la récupération du fournisseur: $e');
            }
          }
        }

        for (var produit in produitsList) {
          String produitId = produit['id'] ?? '';
          if (produitId.isEmpty) continue;

          if (!mouvementsParProduit.containsKey(produitId)) {
            mouvementsParProduit[produitId] = {
              'entrees': 0,
              'sorties': 0,
              'ajustements': 0,
              'mouvements': [],
            };
          }

          num quantite = (produit['qte'] ?? 0);
          mouvementsParProduit[produitId]?['entrees'] =
              (mouvementsParProduit[produitId]?['entrees'] as num) + quantite;

          // Ajouter aux mouvements détaillés
          mouvementsParProduit[produitId]?['mouvements'].add({
            'id': doc.id,
            'type': 'entree',
            'date': data['dateCreation']?.toDate(),
            'quantite': quantite,
            'reference': data['numBon'] ?? '',
            'fournisseur': fournisseur,
          });
        }
      }

      // Traiter les ventes (sorties)
      for (var doc in venteSnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        List<dynamic> produitsList = data['produits'] ?? [];

        // S'assurer que le nom du vendeur est correct
        String vendeurNom = data['nomVendeur'] ?? 'Vendeur inconnu';
        String vendeurId = data['idVendeur'] ?? '';

        // Si le nom du vendeur est vide ou null, essayer de le récupérer par son ID
        if (vendeurNom.isEmpty || vendeurNom == 'null') {
          if (vendeurId.isNotEmpty) {
            try {
              DocumentSnapshot vendeurDoc = await _firestore
                  .collection('appsusers')
                  .doc(vendeurId)
                  .get();

              if (vendeurDoc.exists) {
                Map<String, dynamic> vendeurData =
                    vendeurDoc.data() as Map<String, dynamic>;
                vendeurNom = vendeurData['nom'] ?? 'Vendeur inconnu';
              }
            } catch (e) {
              print('Erreur lors de la récupération du vendeur: $e');
            }
          }
        }

        for (var produit in produitsList) {
          String produitId = produit['idProduit'] ?? '';
          if (produitId.isEmpty) continue;

          if (!mouvementsParProduit.containsKey(produitId)) {
            mouvementsParProduit[produitId] = {
              'entrees': 0,
              'sorties': 0,
              'ajustements': 0,
              'mouvements': [],
            };
          }

          num quantite = (produit['qteProduit'] ?? 0);
          mouvementsParProduit[produitId]?['sorties'] =
              (mouvementsParProduit[produitId]?['sorties'] as num) + quantite;

          // Ajouter aux mouvements détaillés
          mouvementsParProduit[produitId]?['mouvements'].add({
            'id': doc.id,
            'type': 'vente',
            'date': data['date']?.toDate(),
            'quantite': quantite,
            'montant': produit['prixTotalProduit'] ?? 0,
            'vendeur': vendeurNom,
          });
        }
      }

      // Récupérer les ajustements de stock pour chaque produit concerné
      for (var produit in produits) {
        String produitId = produit.idProduit;

        // Récupérer les ajustements pour ce produit sur la période
        List<Map<String, dynamic>> ajustements = [];

        // Parcourir les bons d'entrée pour chercher les ajustements
        QuerySnapshot bonsSnapshot = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('entrees_stock')
            .where('dateCreation',
                isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
            .get();

        for (var bonDoc in bonsSnapshot.docs) {
          String bonId = bonDoc.id;
          // Pour chaque bon, vérifier s'il y a des ajustements pour ce produit
          DocumentSnapshot tracesSnapshot = await _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('entrees_stock')
              .doc(bonId)
              .collection('traces_ajustements')
              .doc('historique')
              .get();

          if (tracesSnapshot.exists) {
            Map<String, dynamic> data =
                tracesSnapshot.data() as Map<String, dynamic>;
            if (data.containsKey('ajustements')) {
              List<dynamic> ajustementsList = data['ajustements'];

              for (var ajustement in ajustementsList) {
                if (ajustement['produitId'] == produitId &&
                    ajustement['dateAjustement'] is Timestamp) {
                  // Vérifier si l'ajustement est dans la période
                  Timestamp dateAjustement = ajustement['dateAjustement'];
                  if (dateAjustement.toDate().isAfter(debutPeriode) &&
                      dateAjustement
                          .toDate()
                          .isBefore(finPeriode.add(Duration(days: 1)))) {
                    // S'assurer que le nom de l'utilisateur est correct
                    String userId = ajustement['userId'] ?? '';
                    String userNom = 'Utilisateur inconnu';

                    if (userId.isNotEmpty) {
                      try {
                        DocumentSnapshot userDoc = await _firestore
                            .collection('appsusers')
                            .doc(userId)
                            .get();

                        if (userDoc.exists) {
                          Map<String, dynamic> userData =
                              userDoc.data() as Map<String, dynamic>;
                          userNom = userData['nom'] ?? 'Utilisateur inconnu';
                        }
                      } catch (e) {
                        print(
                            'Erreur lors de la récupération de l\'utilisateur: $e');
                      }
                    }

                    // Ajouter aux ajustements
                    ajustements.add({
                      'bonId': bonId,
                      'date': dateAjustement.toDate(),
                      'quantiteAvant': ajustement['quantiteAvant'] ?? 0,
                      'quantiteApres': ajustement['quantiteApres'] ?? 0,
                      'difference': ajustement['difference'] ?? 0,
                      'typeAjustement':
                          ajustement['typeAjustement'] ?? 'inconnu',
                      'motif': ajustement['motif'] ?? '',
                      'userId': userId,
                      'userNom': userNom,
                    });

                    // Mettre à jour le compteur d'ajustements
                    if (!mouvementsParProduit.containsKey(produitId)) {
                      mouvementsParProduit[produitId] = {
                        'entrees': 0,
                        'sorties': 0,
                        'ajustements': 0,
                        'mouvements': [],
                      };
                    }

                    num difference = ajustement['difference'] ?? 0;
                    mouvementsParProduit[produitId]?['ajustements'] =
                        (mouvementsParProduit[produitId]?['ajustements']
                                as num) +
                            difference;

                    // Ajouter aux mouvements détaillés
                    mouvementsParProduit[produitId]?['mouvements'].add({
                      'id': bonId,
                      'type': 'ajustement',
                      'date': dateAjustement.toDate(),
                      'quantite': difference,
                      'motif': ajustement['motif'] ?? '',
                      'utilisateur': userNom,
                    });
                  }
                }
              }
            }
          }
        }
      }

      // Maintenant, préparer les données complètes pour chaque produit
      for (var produit in produits) {
        // Récupérer le dernier prix d'achat
        Map<String, dynamic>? dernierPrixAchat =
            _gestionnaireProduits.getDernierPrixAchat(produit);
        num prixAchat = dernierPrixAchat != null
            ? (dernierPrixAchat['prix'] ?? dernierPrixAchat['prixAchat'] ?? 0)
            : 0;

        // Récupérer le dernier prix de vente
        Map<String, dynamic>? dernierPrixVente =
            _gestionnaireProduits.getDernierPrixVente(produit);
        num prixVente =
            dernierPrixVente != null ? (dernierPrixVente['prixVente'] ?? 0) : 0;

        // Calculer la valeur du stock
        num valeurStock = produit.qte * prixAchat;
        valeurTotaleStock += valeurStock;

        // Vérifier si le stock est critique ou nul
        bool estCritique = (produit.qte ?? 0) <= (produit.qteCritique ?? 0);
        bool estNul = produit.qte <= 0;

        if (estCritique) nombreProduitsStockCritique++;
        if (estNul) nombreProduitsStockNul++;

        // Récupérer les mouvements
        Map<String, dynamic> mouvements =
            mouvementsParProduit[produit.idProduit] ??
                {
                  'entrees': 0,
                  'sorties': 0,
                  'ajustements': 0,
                  'mouvements': [],
                };

        // Trier les mouvements par date
        List<dynamic> mouvementsList = mouvements['mouvements'];
        mouvementsList.sort((a, b) {
          DateTime dateA = a['date'] ?? DateTime.now();
          DateTime dateB = b['date'] ?? DateTime.now();
          return dateB.compareTo(dateA); // Du plus récent au plus ancien
        });

        // Calculer le taux de rotation du stock
        num sorties = mouvements['sorties'];
        num tauxRotation = produit.qte > 0 ? sorties / produit.qte : 0;

        // Ajouter aux données des produits
        produitsData.add({
          'id': produit.idProduit,
          'nom': produit.nomProduit,
          'categorie': produit.categorie,
          'unite': produit.unite,
          'stockActuel': produit.qte,
          'stockCritique': produit.qteCritique,
          'estCritique': estCritique,
          'estNul': estNul,
          'prixAchat': prixAchat,
          'prixVente': prixVente,
          'valeurStock': valeurStock,
          'reference': produit.reference,
          'mouvements': {
            'entrees': mouvements['entrees'],
            'sorties': mouvements['sorties'],
            'ajustements': mouvements['ajustements'],
            'tauxRotation': tauxRotation,
            'details': mouvementsList,
          },
        });
      }

      // Trier par stock croissant (les plus critiques d'abord)
      produitsData.sort((a, b) =>
          (a['stockActuel'] as num).compareTo(b['stockActuel'] as num));

      // Calculer la répartition du stock par catégorie
      Map<String, num> stockParCategorie = {};
      for (var produitData in produitsData) {
        String categorie = produitData['categorie'] ?? 'Non catégorisé';
        stockParCategorie[categorie] = (stockParCategorie[categorie] ?? 0) +
            (produitData['valeurStock'] ?? 0);
      }

      // Formater pour graphique
      List<Map<String, dynamic>> stockParCategorieGraph =
          stockParCategorie.entries.map((entry) {
        return {
          'categorie': entry.key,
          'valeur': entry.value,
          'pourcentage': valeurTotaleStock > 0
              ? (entry.value / valeurTotaleStock * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par valeur de stock
      stockParCategorieGraph
          .sort((a, b) => (b['valeur'] as num).compareTo(a['valeur'] as num));

      // Regrouper toutes les données
      Map<String, dynamic> resultat = {
        'success': true,
        'donnees': {
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
          },
          'magasin': {
            'id': magasinId,
            'nom': magasinNom,
          },
          'totaux': {
            'nombreProduits': produits.length,
            'valeurTotaleStock': valeurTotaleStock,
            'nombreProduitsStockCritique': nombreProduitsStockCritique,
            'nombreProduitsStockNul': nombreProduitsStockNul,
            'pourcentageCritique': produits.length > 0
                ? (nombreProduitsStockCritique / produits.length * 100)
                        .toStringAsFixed(1) +
                    '%'
                : '0%',
          },
          'graphiques': {
            'stockParCategorie': stockParCategorieGraph,
          },
          'produits': produitsData,
        }
      };

      return resultat;
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des données de stock: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
        'donnees': _creerDonneesStockVides(dateDebut, dateFin),
      };
    }
  }

  /// Crée une structure de données vide pour les stocks
  Map<String, dynamic> _creerDonneesStockVides(
      DateTime? dateDebut, DateTime? dateFin) {
    final DateTime now = DateTime.now();
    final DateTime fin = dateFin ?? now;
    final DateTime debut = dateDebut ?? fin.subtract(Duration(days: 30));

    return {
      'periode': {
        'debut': debut,
        'fin': fin,
      },
      'magasin': {
        'id': '',
        'nom': 'Magasin inconnu',
      },
      'totaux': {
        'nombreProduits': 0,
        'valeurTotaleStock': 0,
        'nombreProduitsStockCritique': 0,
        'nombreProduitsStockNul': 0,
        'pourcentageCritique': '0%',
      },
      'graphiques': {
        'stockParCategorie': [],
      },
      'produits': [],
    };
  }

  /// Récupère les données pour un tableau de bord global du magasin
  /// Combine les données de ventes et stocks pour une vue d'ensemble
  Future<Map<String, dynamic>> getTableauBordMagasin({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer les informations du magasin
      DocumentSnapshot magasinSnapshot =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinSnapshot.exists) {
        Map<String, dynamic> magasinData =
            magasinSnapshot.data() as Map<String, dynamic>;
        magasinNom = magasinData['nom'] ?? 'Magasin inconnu';
      }

      // Récupérer les données de ventes
      Map<String, dynamic> donneesVentes = await getReportingVentes(
        magasinId: magasinId,
        dateDebut: debutPeriode,
        dateFin: finPeriode,
      );

      // Récupérer les données de stock
      Map<String, dynamic> donneesStock = await getReportingStock(
        magasinId: magasinId,
        dateDebut: debutPeriode,
        dateFin: finPeriode,
      );

      // Récupérer les entrées en stock pour la période
      QuerySnapshot entreeSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .where('dateCreation',
              isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
          .where('dateCreation',
              isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
          .orderBy('dateCreation', descending: true)
          .get();

      // Récupérer tous les utilisateurs du magasin (employés)
      List<Map<String, dynamic>> utilisateurs =
          await getEmployesMagasin(magasinId);
      List<Map<String, dynamic>> vendeurs = utilisateurs
          .where((user) =>
              user['roleFlags'] != null &&
              (user['roleFlags']['canSell'] ?? false))
          .toList();

      // Calculer quelques indicateurs clés de performance (KPI)
      Map<String, dynamic> ventesDonnees = donneesVentes['success']
          ? donneesVentes['donnees']
          : _creerDonneesVentesVides(debutPeriode, finPeriode);
      Map<String, dynamic> stockDonnees = donneesStock['success']
          ? donneesStock['donnees']
          : _creerDonneesStockVides(debutPeriode, finPeriode);

      num totalVentes = ventesDonnees['totaux']['montant'] ?? 0;
      num nombreVentes = ventesDonnees['totaux']['nombreVentes'] ?? 0;
      num totalProduits = ventesDonnees['totaux']['nombreProduits'] ?? 0;
      num valeurStock = stockDonnees['totaux']['valeurTotaleStock'] ?? 0;

      // Indicateurs supplémentaires
      num valorisationStockTotal = valeurStock;
      num moyenneVentesQuotidiennes =
          ventesDonnees['totaux']['moyenneVentesParJour'] ?? 0;
      num tauxRotationGlobal = valeurStock > 0 ? totalVentes / valeurStock : 0;
      int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;

      // Tendances (comparaison avec période précédente de même durée)
      DateTime debutPeriodePrecedente =
          debutPeriode.subtract(Duration(days: nombreJours));
      DateTime finPeriodePrecedente = debutPeriode.subtract(Duration(days: 1));

      // Récupérer les données de ventes de la période précédente
      Map<String, dynamic> donneesVentesPrecedentes = await getReportingVentes(
        magasinId: magasinId,
        dateDebut: debutPeriodePrecedente,
        dateFin: finPeriodePrecedente,
      );

      Map<String, dynamic> ventesPrecedentesDonnees =
          donneesVentesPrecedentes['success']
              ? donneesVentesPrecedentes['donnees']
              : _creerDonneesVentesVides(
                  debutPeriodePrecedente, finPeriodePrecedente);

      num totalVentesPrecedentes =
          ventesPrecedentesDonnees['totaux']['montant'] ?? 0;
      num tendanceVentes = totalVentesPrecedentes > 0
          ? ((totalVentes - totalVentesPrecedentes) /
              totalVentesPrecedentes *
              100)
          : (totalVentes > 0 ? 100 : 0);

      // Préparer les données pour le tableau de bord
      Map<String, dynamic> tableauBord = {
        'success': true,
        'donnees': {
          'magasin': {
            'id': magasinId,
            'nom': magasinNom,
          },
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
            'nombreJours': nombreJours,
          },
          'kpi': {
            'chiffreAffaires': {
              'valeur': totalVentes,
              'tendance': tendanceVentes.toStringAsFixed(1) + '%',
              'tendancePositive': tendanceVentes >= 0,
            },
            'nombreVentes': {
              'valeur': nombreVentes,
              'tendance': totalVentesPrecedentes > 0
                  ? (((nombreVentes -
                                  ventesPrecedentesDonnees['totaux']
                                      ['nombreVentes']) /
                              ventesPrecedentesDonnees['totaux']
                                  ['nombreVentes'] *
                              100))
                          .toStringAsFixed(1) +
                      '%'
                  : '0%',
              'tendancePositive': nombreVentes >=
                  (ventesPrecedentesDonnees['totaux']['nombreVentes'] ?? 0),
            },
            'panierMoyen': {
              'valeur': ventesDonnees['totaux']['moyenneMontantParVente'] ?? 0,
              'tendance': ventesPrecedentesDonnees['totaux']
                          ['moyenneMontantParVente'] >
                      0
                  ? (((ventesDonnees['totaux']['moyenneMontantParVente'] -
                                  ventesPrecedentesDonnees['totaux']
                                      ['moyenneMontantParVente']) /
                              ventesPrecedentesDonnees['totaux']
                                  ['moyenneMontantParVente'] *
                              100))
                          .toStringAsFixed(1) +
                      '%'
                  : '0%',
              'tendancePositive':
                  (ventesDonnees['totaux']['moyenneMontantParVente'] ?? 0) >=
                      (ventesPrecedentesDonnees['totaux']
                              ['moyenneMontantParVente'] ??
                          0),
            },
            'valorisationStock': {
              'valeur': valorisationStockTotal,
              'pourcentageCritique': stockDonnees['totaux']
                  ['pourcentageCritique'],
            },
            'tauxRotation': {
              'valeur': tauxRotationGlobal.toStringAsFixed(2),
            },
          },
          'graphiques': {
            'evolutionVentes': ventesDonnees['graphiques']['venteParJour'],
            'repartitionStock': stockDonnees['graphiques']['stockParCategorie'],
            'performance': ventesDonnees['graphiques']['topVendeurs'],
          },
          'alertes': {
            'stockCritique': stockDonnees['totaux']
                ['nombreProduitsStockCritique'],
            'stockNul': stockDonnees['totaux']['nombreProduitsStockNul'],
            'produitsCritiques': stockDonnees['produits']
                .where((p) => p['estCritique'] == true)
                .take(5)
                .toList(),
          },
          'equipe': {
            'nombreEmployes': utilisateurs.length,
            'nombreVendeurs': vendeurs.length,
            'vendeurs': vendeurs,
          },
        }
      };

      return tableauBord;
    } catch (e, stackTrace) {
      print('Erreur lors de la génération du tableau de bord: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère les utilisateurs assignés à un magasin spécifique
  Future<List<Map<String, dynamic>>> getEmployesMagasin(
      String magasinId) async {
    try {
      // Récupérer tous les utilisateurs qui sont assignés à ce magasin
      final QuerySnapshot snapshot = await _firestore
          .collection('appsusers')
          .where('magasinId', isEqualTo: magasinId)
          .where('active', isEqualTo: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return [];
      }

      // Traiter les données des utilisateurs
      List<Map<String, dynamic>> utilisateurs = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;

        // Traiter les rôles et permissions (similaire à ProfilService::_processRoles)
        Map<String, dynamic> roleInfo = _processRoles(userData['role']);

        utilisateurs.add({
          'id': doc.id,
          'nom': userData['nom'] ?? 'Sans nom',
          'telephone': userData['telephone'] ?? '',
          'ville': userData['ville'] ?? '',
          'photoUrl': userData['photoUrl'],
          'role': roleInfo['mainRole'],
          'permissions': roleInfo['permissions'],
          'roleFlags': roleInfo['roleFlags'],
          'isEmployee': userData['isEmployee'] ?? true,
        });
      }

      // Trier par nom
      utilisateurs.sort((a, b) => a['nom'].compareTo(b['nom']));

      return utilisateurs;
    } catch (e) {
      print('Erreur lors de la récupération des employés du magasin: $e');
      return [];
    }
  }

  /// Récupère les vendeurs d'un magasin spécifique
  Future<List<Map<String, dynamic>>> getVendeursMagasin(
      String magasinId) async {
    try {
      // Réutiliser la fonction getEmployesMagasin et filtrer les vendeurs
      List<Map<String, dynamic>> employes = await getEmployesMagasin(magasinId);

      // Filtrer pour ne garder que les vendeurs (qui ont la permission canSell)
      List<Map<String, dynamic>> vendeurs = employes
          .where((employe) =>
              employe['roleFlags'] != null &&
              (employe['roleFlags']['canSell'] ?? false))
          .toList();

      return vendeurs;
    } catch (e) {
      print('Erreur lors de la récupération des vendeurs du magasin: $e');
      return [];
    }
  }

  /// Récupère les statistiques des transferts de produits pour un magasin
  /// Récupère les statistiques des transferts de produits pour un magasin
  Future<Map<String, dynamic>> getReportingTransferts({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
    bool entrants = true,
    bool sortants = true,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer les informations du magasin
      DocumentSnapshot magasinSnapshot =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinSnapshot.exists) {
        Map<String, dynamic> magasinData =
            magasinSnapshot.data() as Map<String, dynamic>;
        magasinNom = magasinData['nom'] ?? 'Magasin inconnu';
      }

      List<Map<String, dynamic>> transfertsEntrants = [];
      List<Map<String, dynamic>> transfertsSortants = [];

      // Récupérer les transferts entrants si demandé
      if (entrants) {
        QuerySnapshot transfertsEntrantsSnapshot = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('transferts_recus')
            .where('dateTransfert',
                isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
            .where('dateTransfert',
                isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
            .orderBy('dateTransfert', descending: true)
            .get();

        for (var doc in transfertsEntrantsSnapshot.docs) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          transfertsEntrants.add({...data, 'id': doc.id});
        }
      }

      // Récupérer les transferts sortants si demandé
      if (sortants) {
        QuerySnapshot transfertsSortantsSnapshot = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('transferts_realises')
            .where('dateTransfert',
                isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
            .where('dateTransfert',
                isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
            .orderBy('dateTransfert', descending: true)
            .get();

        for (var doc in transfertsSortantsSnapshot.docs) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          transfertsSortants.add({...data, 'id': doc.id});
        }
      }

      // Calculer les statistiques
      int totalTransfertsEntrants = transfertsEntrants.length;
      int totalTransfertsSortants = transfertsSortants.length;

      // Regroupement des produits transférés
      Map<String, Map<String, dynamic>> produitsEntrants = {};
      Map<String, Map<String, dynamic>> produitsSortants = {};

      for (var transfert in transfertsEntrants) {
        List<dynamic> produits = transfert['produits'] ?? [];
        for (var produit in produits) {
          String produitId = produit['produitId'] ?? '';
          String produitNom = produit['produitNom'] ?? 'Inconnu';
          double quantite = produit['quantite'] != null
              ? double.parse(produit['quantite'].toString())
              : 0.0;

          if (!produitsEntrants.containsKey(produitId)) {
            produitsEntrants[produitId] = {
              'id': produitId,
              'nom': produitNom,
              'quantiteTotale': 0.0,
              'unite': produit['unite'] ?? '',
              'transferts': []
            };
          }

          produitsEntrants[produitId]?['quantiteTotale'] =
              ((produitsEntrants[produitId]?['quantiteTotale'] as double?) ??
                      0) +
                  quantite;

          produitsEntrants[produitId]!['transferts'].add({
            'transfertId': transfert['id'],
            'date': transfert['dateTransfert']?.toDate(),
            'quantite': quantite,
            'magasinSource': transfert['magasinSourceNom'],
          });
        }
      }

      for (var transfert in transfertsSortants) {
        List<dynamic> produits = transfert['produits'] ?? [];
        for (var produit in produits) {
          String produitId = produit['produitId'] ?? '';
          String produitNom = produit['produitNom'] ?? 'Inconnu';
          double quantite = produit['quantite'] != null
              ? double.parse(produit['quantite'].toString())
              : 0.0;

          if (!produitsSortants.containsKey(produitId)) {
            produitsSortants[produitId] = {
              'id': produitId,
              'nom': produitNom,
              'quantiteTotale': 0.0,
              'unite': produit['unite'] ?? '',
              'transferts': []
            };
          }

          produitsSortants[produitId]!['quantiteTotale'] =
              (produitsSortants[produitId]!['quantiteTotale'] as double) +
                  quantite;

          produitsSortants[produitId]!['transferts'].add({
            'transfertId': transfert['id'],
            'date': transfert['dateTransfert']?.toDate(),
            'quantite': quantite,
            'magasinDestination': transfert['magasinDestinationNom'],
          });
        }
      }

      // Transformer en listes pour faciliter l'utilisation
      List<Map<String, dynamic>> produitsEntrantsList =
          produitsEntrants.values.toList();
      List<Map<String, dynamic>> produitsSortantsList =
          produitsSortants.values.toList();

      // Trier par quantité totale décroissante
      produitsEntrantsList.sort((a, b) => (b['quantiteTotale'] as double)
          .compareTo(a['quantiteTotale'] as double));
      produitsSortantsList.sort((a, b) => (b['quantiteTotale'] as double)
          .compareTo(a['quantiteTotale'] as double));

      return {
        'success': true,
        'donnees': {
          'magasin': {
            'id': magasinId,
            'nom': magasinNom,
          },
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
          },
          'totaux': {
            'entrants': totalTransfertsEntrants,
            'sortants': totalTransfertsSortants,
          },
          'produits': {
            'entrants': produitsEntrantsList,
            'sortants': produitsSortantsList,
          },
          'transferts': {
            'entrants': transfertsEntrants,
            'sortants': transfertsSortants,
          }
        }
      };
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des données de transferts: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Traiter les rôles pour obtenir le rôle principal, les permissions et les drapeaux de rôle
  /// Repris en partie de ProfilService::_processRoles
  Map<String, dynamic> _processRoles(dynamic roles) {
    // Par défaut, pas de permissions
    Map<String, bool> roleFlags = {
      // Rôles principaux
      'isAdmin': false,
      'isGerant': false,
      'isInterne': false,
      'isInterneSuper': false,
      'isExterne': false,
      'isVendeur': false,
      'isControleur': false,

      // Permissions spécifiques
      'canSell': false,
      'canManageStock': false,
      'canManageTransfers': false,
      'canManagePrices': false,
      'canManageAdjustments': false,
      'canManageProducts': false,
      'canManageStores': false,
      'canManageAccounts': false,
    };

    // Convertir les rôles en liste
    List<String> rolesList = [];
    if (roles is List) {
      rolesList =
          List<String>.from(roles.map((r) => r.toString().toLowerCase()));
    } else if (roles is String) {
      rolesList = [roles.toString().toLowerCase()];
    }

    // Première passe : définir les rôles spécifiques
    for (var role in rolesList) {
      switch (role.toLowerCase()) {
        case 'admin':
          roleFlags['isAdmin'] = true;
          _enableAllPermissions(roleFlags);
          break;

        case 'controleur':
        case 'contrôleur':
        case 'contrôle':
          roleFlags['isControleur'] = true;
          roleFlags['canManageTransfers'] = true;
          roleFlags['canManageAdjustments'] = true;
          break;

        case 'interne_super':
          roleFlags['isInterneSuper'] = true;
          roleFlags['canSell'] = true;
          roleFlags['canManageStock'] = true;
          roleFlags['canManageTransfers'] = true;
          roleFlags['canManagePrices'] = true;
          roleFlags['canManageAdjustments'] = true;
          break;

        case 'interne':
          roleFlags['isInterne'] = true;
          roleFlags['canSell'] = true;
          roleFlags['canManageStock'] = true;
          roleFlags['canManageTransfers'] = true;
          break;

        case 'externe':
          roleFlags['isExterne'] = true;
          roleFlags['canManageProducts'] = true;
          roleFlags['canManageStores'] = true;
          roleFlags['canManageAccounts'] = true;
          break;

        case 'peut vendre':
          roleFlags['canSell'] = true;
          roleFlags['isVendeur'] = true;
          break;

        case 'peut gérer les entrées en stock':
          roleFlags['canManageStock'] = true;
          break;

        case 'peut gérer les transferts de produits':
          roleFlags['canManageTransfers'] = true;
          break;

        case 'peut gérer les prix de ventes':
          roleFlags['canManagePrices'] = true;
          break;

        case 'peut gérer les ajustements de stock':
          roleFlags['canManageAdjustments'] = true;
          break;

        case 'peut gérer les produits':
          roleFlags['canManageProducts'] = true;
          break;

        case 'peut gérer les magasins':
          roleFlags['canManageStores'] = true;
          break;

        case 'peut gérer sous comptes':
          roleFlags['canManageAccounts'] = true;
          break;
      }
    }

    // Identifier le rôle de Gérant
    int internPermissionsCount = 0;
    if (rolesList.contains('peut vendre')) internPermissionsCount++;
    if (rolesList.contains('peut gérer les entrées en stock'))
      internPermissionsCount++;
    if (rolesList.contains('peut gérer les transferts de produits'))
      internPermissionsCount++;

    if (internPermissionsCount >= 2 &&
        !roleFlags['isAdmin']! &&
        !roleFlags['isControleur']!) {
      roleFlags['isGerant'] = true;
      roleFlags['canSell'] = true;
      if (roleFlags['isVendeur']!) {
        roleFlags['isVendeur'] = false;
      }
    }

    // Vendeur simple
    if (rolesList.contains('peut vendre') &&
        internPermissionsCount == 1 &&
        !roleFlags['isAdmin']! &&
        !roleFlags['isControleur']! &&
        !roleFlags['isGerant']!) {
      roleFlags['isVendeur'] = true;
      roleFlags['canSell'] = true;
    }

    // Déterminer le rôle principal
    String mainRole = 'Utilisateur';
    if (roleFlags['isAdmin'] == true) {
      mainRole = 'Administrateur';
    } else if (roleFlags['isControleur'] == true) {
      mainRole = 'Contrôleur';
    } else if (roleFlags['isGerant'] == true) {
      mainRole = 'Gérant';
    } else if (roleFlags['isInterneSuper'] == true) {
      mainRole = 'Super Utilisateur Interne';
    } else if (roleFlags['isExterne'] == true) {
      mainRole = 'Administrateur Externe';
    } else if (roleFlags['isVendeur'] == true) {
      mainRole = 'Vendeur';
    }

    // Déterminer les permissions
    List<String> permissions = [];
    if (roleFlags['canSell'] == true) permissions.add('Peut vendre');
    if (roleFlags['canManageStock'] == true)
      permissions.add('Peut gérer les entrées en stock');
    if (roleFlags['canManageTransfers'] == true)
      permissions.add('Peut gérer les transferts de produits');
    if (roleFlags['canManagePrices'] == true)
      permissions.add('Peut gérer les prix de ventes');
    if (roleFlags['canManageAdjustments'] == true)
      permissions.add('Peut gérer les ajustements de stock');
    if (roleFlags['canManageProducts'] == true)
      permissions.add('Peut gérer les produits');
    if (roleFlags['canManageStores'] == true)
      permissions.add('Peut gérer les magasins');
    if (roleFlags['canManageAccounts'] == true)
      permissions.add('Peut gérer sous comptes');

    if (roleFlags['isAdmin'] == true) {
      permissions = ['Toutes les permissions'];
    }

    return {
      'mainRole': mainRole,
      'permissions': permissions,
      'roleFlags': roleFlags
    };
  }

  // Activer toutes les permissions
  void _enableAllPermissions(Map<String, bool> flags) {
    flags.forEach((key, value) {
      flags[key] = true;
    });
  }

  /// Récupère les performances des vendeurs pour un magasin
  Future<Map<String, dynamic>> getPerformancesVendeurs({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer les informations du magasin
      DocumentSnapshot magasinSnapshot =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinSnapshot.exists) {
        Map<String, dynamic> magasinData =
            magasinSnapshot.data() as Map<String, dynamic>;
        magasinNom = magasinData['nom'] ?? 'Magasin inconnu';
      }

      // Récupérer les ventes de la période
      QuerySnapshot venteSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .where('date',
              isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
          .where('date', isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
          .where('annule', isEqualTo: false)
          .orderBy('date', descending: true)
          .get();

      // Récupérer la liste des vendeurs du magasin
      List<Map<String, dynamic>> vendeurs = await getVendeursMagasin(magasinId);
      Map<String, Map<String, dynamic>> vendeursMap = {};

      // Initialiser les données pour chaque vendeur
      for (var vendeur in vendeurs) {
        vendeursMap[vendeur['id']] = {
          'id': vendeur['id'],
          'nom': vendeur['nom'],
          'role': vendeur['role'],
          'photoUrl': vendeur['photoUrl'],
          'nombreVentes': 0,
          'montantTotal': 0,
          'panierMoyen': 0,
          'ventesParJour': {},
          'nombreClients': 0, // Estimation basée sur les ventes
          'produitsPlusVendus': <String, num>{},
          'detailsVentes': [],
        };

        // Initialiser les ventes par jour
        for (int i = 0;
            i < finPeriode.difference(debutPeriode).inDays + 1;
            i++) {
          DateTime jour = debutPeriode.add(Duration(days: i));
          String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
          vendeursMap[vendeur['id']]!['ventesParJour'][jourFormate] = 0;
        }
      }

      // Traiter les ventes
      for (var doc in venteSnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String vendeurId = data['idVendeur'] ?? '';

        // Ignorer si le vendeur n'est pas dans notre liste (peut-être un ex-employé)
        if (vendeurId.isEmpty || !vendeursMap.containsKey(vendeurId)) continue;

        // S'assurer que le nom du vendeur est correct
        String vendeurNom = data['nomVendeur'] ?? '';
        if (vendeurNom.isEmpty || vendeurNom == 'null') {
          try {
            DocumentSnapshot vendeurDoc =
                await _firestore.collection('appsusers').doc(vendeurId).get();

            if (vendeurDoc.exists) {
              Map<String, dynamic> vendeurData =
                  vendeurDoc.data() as Map<String, dynamic>;
              vendeurNom = vendeurData['nom'] ?? 'Vendeur inconnu';
            } else {
              vendeurNom = 'Vendeur inconnu';
            }
          } catch (e) {
            print('Erreur lors de la récupération du vendeur: $e');
            vendeurNom = 'Vendeur inconnu';
          }
        }

        // Mettre à jour les statistiques du vendeur
        vendeursMap[vendeurId]!['nombreVentes'] =
            (vendeursMap[vendeurId]!['nombreVentes'] as int) + 1;
        vendeursMap[vendeurId]!['montantTotal'] =
            (vendeursMap[vendeurId]!['montantTotal'] as num) +
                (data['totalVente'] ?? 0);

        // Mettre à jour les ventes par jour
        Timestamp dateVente = data['date'];
        String jourVente = DateFormat('yyyy-MM-dd').format(dateVente.toDate());
        vendeursMap[vendeurId]!['ventesParJour'][jourVente] =
            (vendeursMap[vendeurId]!['ventesParJour'][jourVente] ?? 0) +
                (data['totalVente'] ?? 0);

        // Mettre à jour les produits vendus
        List<dynamic> produits = data['produits'] ?? [];
        for (var produit in produits) {
          String produitNom = produit['nomProduit'] ?? 'Inconnu';
          num montant = produit['prixTotalProduit'] ?? 0;
          vendeursMap[vendeurId]!['produitsPlusVendus'][produitNom] =
              (vendeursMap[vendeurId]!['produitsPlusVendus'][produitNom] ?? 0) +
                  montant;
        }

        // Ajouter aux détails des ventes
        vendeursMap[vendeurId]!['detailsVentes'].add({
          'id': doc.id,
          'date': dateVente.toDate(),
          'montant': data['totalVente'] ?? 0,
          'nombreProduits': (data['produits'] ?? []).length,
        });
      }

      // Finaliser les calculs et formater les données
      List<Map<String, dynamic>> performancesVendeurs = [];

      for (var vendeurEntry in vendeursMap.entries) {
        Map<String, dynamic> vendeur = vendeurEntry.value;

        // Calculer le panier moyen
        if (vendeur['nombreVentes'] > 0) {
          vendeur['panierMoyen'] = (vendeur['montantTotal'] as num) /
              (vendeur['nombreVentes'] as int);
        }

        // Formater les ventes par jour pour graphique
        List<Map<String, dynamic>> ventesParJourGraph = [];
        (vendeur['ventesParJour'] as Map<String, dynamic>)
            .forEach((jour, montant) {
          ventesParJourGraph.add({
            'date': jour,
            'montant': montant,
          });
        });

        // Trier par date
        ventesParJourGraph.sort((a, b) => a['date'].compareTo(b['date']));

        // Transformer les produits les plus vendus en liste triée
        List<Map<String, dynamic>> produitsPlusVendus = [];
        (vendeur['produitsPlusVendus'] as Map<String, num>)
            .forEach((produit, montant) {
          produitsPlusVendus.add({
            'produit': produit,
            'montant': montant,
          });
        });

        // Trier par montant décroissant
        produitsPlusVendus.sort(
            (a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

        // Remplacer les données originales par les versions formatées
        vendeur['ventesParJour'] = ventesParJourGraph;
        vendeur['produitsPlusVendus'] =
            produitsPlusVendus.take(5).toList(); // Top 5 seulement

        performancesVendeurs.add(vendeur);
      }

      // Trier les vendeurs par montant total de ventes (décroissant)
      performancesVendeurs.sort((a, b) =>
          (b['montantTotal'] as num).compareTo(a['montantTotal'] as num));

      return {
        'success': true,
        'donnees': {
          'magasin': {
            'id': magasinId,
            'nom': magasinNom,
          },
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
          },
          'vendeurs': performancesVendeurs,
        }
      };
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des performances des vendeurs: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère les ajustements de stock pour un magasin sur une période donnée
  Future<Map<String, dynamic>> getReportingAjustements({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String? produitId,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer les informations du magasin
      DocumentSnapshot magasinSnapshot =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinSnapshot.exists) {
        Map<String, dynamic> magasinData =
            magasinSnapshot.data() as Map<String, dynamic>;
        magasinNom = magasinData['nom'] ?? 'Magasin inconnu';
      }

      // Récupérer tous les bons d'entrée qui peuvent contenir des ajustements
      QuerySnapshot bonsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .where('dateCreation',
              isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
          .get();

      List<Map<String, dynamic>> ajustements = [];
      Map<String, List<Map<String, dynamic>>> ajustementsParProduit = {};
      Map<String, num> totalAjustementParMotif = {};

      // Parcourir tous les bons pour récupérer leurs ajustements
      for (var bonDoc in bonsSnapshot.docs) {
        String bonId = bonDoc.id;
        Map<String, dynamic> bonData = bonDoc.data() as Map<String, dynamic>;

        // Récupérer le nom du fournisseur et s'assurer qu'il est correct
        String fournisseur = bonData['fournisseur'] ?? 'Fournisseur inconnu';

        // Si le fournisseur est vide ou null, essayer de le récupérer par son ID
        if (fournisseur.isEmpty || fournisseur == 'null') {
          String fournisseurId = bonData['fournisseurId'] ?? '';
          if (fournisseurId.isNotEmpty) {
            try {
              DocumentSnapshot fournisseurDoc = await _firestore
                  .collection('fournisseurs')
                  .doc(fournisseurId)
                  .get();

              if (fournisseurDoc.exists) {
                Map<String, dynamic> fournisseurData =
                    fournisseurDoc.data() as Map<String, dynamic>;
                fournisseur = fournisseurData['nom'] ?? 'Fournisseur inconnu';
              }
            } catch (e) {
              print('Erreur lors de la récupération du fournisseur: $e');
            }
          }
        }

        // Récupérer les traces d'ajustements pour ce bon
        DocumentSnapshot tracesSnapshot = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('entrees_stock')
            .doc(bonId)
            .collection('traces_ajustements')
            .doc('historique')
            .get();

        if (tracesSnapshot.exists) {
          Map<String, dynamic> tracesData =
              tracesSnapshot.data() as Map<String, dynamic>;

          if (tracesData.containsKey('ajustements')) {
            List<dynamic> ajustementsList = tracesData['ajustements'];

            for (var ajustement in ajustementsList) {
              // Vérifier si l'ajustement est dans la période
              if (ajustement['dateAjustement'] is Timestamp) {
                Timestamp dateAjustement = ajustement['dateAjustement'];
                DateTime dateAjustementDt = dateAjustement.toDate();

                if (dateAjustementDt.isAfter(debutPeriode) &&
                    dateAjustementDt
                        .isBefore(finPeriode.add(Duration(days: 1)))) {
                  // Si un produitId spécifique est demandé, filtrer
                  String ajustementProduitId = ajustement['produitId'] ?? '';
                  if (produitId != null &&
                      produitId.isNotEmpty &&
                      ajustementProduitId != produitId) {
                    continue;
                  }

                  // S'assurer que le nom de l'utilisateur est correct
                  String userId = ajustement['userId'] ?? '';
                  String userNom = 'Utilisateur inconnu';

                  if (userId.isNotEmpty) {
                    try {
                      DocumentSnapshot userDoc = await _firestore
                          .collection('appsusers')
                          .doc(userId)
                          .get();

                      if (userDoc.exists) {
                        Map<String, dynamic> userData =
                            userDoc.data() as Map<String, dynamic>;
                        userNom = userData['nom'] ?? 'Utilisateur inconnu';
                      }
                    } catch (e) {
                      print(
                          'Erreur lors de la récupération de l\'utilisateur: $e');
                    }
                  }

                  // Ajouter l'ajustement à la liste principale
                  Map<String, dynamic> ajustementData = {
                    'produitId': ajustementProduitId,
                    'nomProduit': ajustement['nomProduit'] ?? 'Inconnu',
                    'unite': ajustement['unite'] ?? '',
                    'quantiteAvant': ajustement['quantiteAvant'] ?? 0,
                    'quantiteApres': ajustement['quantiteApres'] ?? 0,
                    'difference': ajustement['difference'] ?? 0,
                    'typeAjustement': ajustement['typeAjustement'] ?? 'inconnu',
                    'motif': ajustement['motif'] ?? '',
                    'userId': userId,
                    'userNom': userNom,
                    'date': dateAjustementDt,
                    'bonId': bonId,
                    'bonReference': bonData['numBon'] ?? '',
                    'fournisseur': fournisseur,
                  };

                  ajustements.add(ajustementData);

                  // Ajouter aux ajustements par produit
                  if (!ajustementsParProduit.containsKey(ajustementProduitId)) {
                    ajustementsParProduit[ajustementProduitId] = [];
                  }
                  ajustementsParProduit.putIfAbsent(
                      ajustementProduitId, () => []);
                  ajustementsParProduit[ajustementProduitId]!
                      .add(ajustementData);

                  // Compter par motif
                  String motif = ajustement['motif'] ?? 'Non spécifié';
                  totalAjustementParMotif[motif] =
                      (totalAjustementParMotif[motif] ?? 0) + 1;
                }
              }
            }
          }
        }
      }

      // Trier les ajustements par date (du plus récent au plus ancien)
      ajustements.sort(
          (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

      // Préparer des résumés par produit
      List<Map<String, dynamic>> resumeParProduit = [];

      ajustementsParProduit.forEach((produitId, ajustementsList) {
        // Calculer les totaux pour ce produit
        num totalAugmentation = 0;
        num totalDiminution = 0;

        for (var ajustement in ajustementsList) {
          num difference = ajustement['difference'] ?? 0;
          if (difference > 0) {
            totalAugmentation += difference;
          } else {
            totalDiminution += difference.abs();
          }
        }

        // Ajouter au résumé
        if (ajustementsList.isNotEmpty) {
          resumeParProduit.add({
            'produitId': produitId,
            'nomProduit': ajustementsList.first['nomProduit'] ?? 'Inconnu',
            'unite': ajustementsList.first['unite'] ?? '',
            'nombreAjustements': ajustementsList.length,
            'totalAugmentation': totalAugmentation,
            'totalDiminution': totalDiminution,
            'bilan': totalAugmentation - totalDiminution,
          });
        }
      });

      // Trier par nombre d'ajustements décroissant
      resumeParProduit.sort((a, b) => (b['nombreAjustements'] as int)
          .compareTo(a['nombreAjustements'] as int));

      // Formater les motifs pour graphique
      List<Map<String, dynamic>> motifsGraph = [];
      totalAjustementParMotif.forEach((motif, nombre) {
        motifsGraph.add({
          'motif': motif,
          'nombre': nombre,
        });
      });

      // Trier par nombre décroissant
      motifsGraph
          .sort((a, b) => (b['nombre'] as num).compareTo(a['nombre'] as num));

      return {
        'success': true,
        'donnees': {
          'magasin': {
            'id': magasinId,
            'nom': magasinNom,
          },
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
          },
          'totaux': {
            'nombreAjustements': ajustements.length,
          },
          'produits': resumeParProduit,
          'motifs': motifsGraph,
          'ajustements': ajustements,
        }
      };
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des ajustements: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Calcule la quantité en stock d'un produit à une date spécifique,
  /// et retourne aussi tous les mouvements dans une période donnée
  Future<Map<String, dynamic>> getStockProduitADate({
    required String magasinId,
    required String produitId,
    required DateTime dateReference,
    DateTime? dateDebut,
  }) async {
    try {
      // Si dateDebut n'est pas spécifiée, on utilise la date de référence moins 30 jours par défaut
      final DateTime debutPeriode =
          dateDebut ?? dateReference.subtract(const Duration(days: 30));

      // Récupérer les informations du produit (stock actuel)
      ProduitMagasin? produit =
          await _gestionnaireProduits.getProduitMagasin(magasinId, produitId);

      if (produit == null) {
        return {
          'success': false,
          'message': 'Produit non trouvé',
          'stock': 0,
        };
      }

      // Stock actuel
      num stockActuel = produit.qte;
      String nomProduit = produit.nomProduit;
      String uniteProduit = produit.unite;

      // Compteurs pour les mouvements après la date de référence (pour calculer le stock à date)
      num entreesApres = 0;
      num sortiesApres = 0;
      num ajustementsPositifsApres = 0;
      num ajustementsNegatifsApres = 0;
      num transfertsEntrantsApres = 0;
      num transfertsSortantsApres = 0;

      // Compteurs pour les mouvements pendant la période (pour information)
      num entreesPendant = 0;
      num sortiesPendant = 0;
      num ajustementsPositifsPendant = 0;
      num ajustementsNegatifsPendant = 0;
      num transfertsEntrantsPendant = 0;
      num transfertsSortantsPendant = 0;

      // Détails des mouvements pendant la période
      List<Map<String, dynamic>> detailsEntrees = [];
      List<Map<String, dynamic>> detailsSorties = [];
      List<Map<String, dynamic>> detailsAjustements = [];
      List<Map<String, dynamic>> detailsTransfertsEntrants = [];
      List<Map<String, dynamic>> detailsTransfertsSortants = [];

      // Récupérer toutes les entrées en stock
      QuerySnapshot entreeSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .orderBy('dateCreation', descending: true)
          .get();

      // Traiter les entrées en stock
      for (var doc in entreeSnapshot.docs) {
        Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        Timestamp? dateCreation = data['dateCreation'] as Timestamp?;
        if (dateCreation == null) continue;

        DateTime dateEntree = dateCreation.toDate();

        List<dynamic>? produitsList = data['produits'] as List<dynamic>?;
        if (produitsList == null) continue;

        for (var produitItem in produitsList) {
          if (produitItem is! Map) continue;

          String? itemId = produitItem['id'] as String?;
          if (itemId == null || itemId != produitId) continue;

          num quantite = (produitItem['qte'] as num?) ?? 0;

          // Vérifier si l'entrée est après la date de référence (pour calcul du stock)
          if (dateEntree.isAfter(dateReference)) {
            entreesApres += quantite;
          }

          // Vérifier si l'entrée est pendant la période (pour information)
          if (dateEntree.isAfter(debutPeriode) &&
              dateEntree.isBefore(dateReference.add(const Duration(days: 1)))) {
            entreesPendant += quantite;

            // Ajouter aux détails
            detailsEntrees.add({
              'id': doc.id,
              'date': dateEntree,
              'quantite': quantite,
              'numBon': data['numBon'] as String? ?? '',
              'fournisseur':
                  data['fournisseur'] as String? ?? 'Fournisseur inconnu',
              'prixUnitaire': produitItem['prixUnitaire'] as num? ??
                  produitItem['prix'] as num? ??
                  0,
            });
          }
        }
      }

      // Récupérer toutes les ventes
      QuerySnapshot venteSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .where('annule', isEqualTo: false)
          .orderBy('date', descending: true)
          .get();

      // Traiter les ventes (sorties)
      for (var doc in venteSnapshot.docs) {
        Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        Timestamp? dateVente = data['date'] as Timestamp?;
        if (dateVente == null) continue;

        DateTime dateVenteDateTime = dateVente.toDate();

        List<dynamic>? produitsList = data['produits'] as List<dynamic>?;
        if (produitsList == null) continue;

        for (var produitItem in produitsList) {
          if (produitItem is! Map) continue;

          String? itemId = produitItem['idProduit'] as String?;
          if (itemId == null || itemId != produitId) continue;

          num quantite = (produitItem['qteProduit'] as num?) ?? 0;

          // Vérifier si la vente est après la date de référence (pour calcul du stock)
          if (dateVenteDateTime.isAfter(dateReference)) {
            sortiesApres += quantite;
          }

          // Vérifier si la vente est pendant la période (pour information)
          if (dateVenteDateTime.isAfter(debutPeriode) &&
              dateVenteDateTime
                  .isBefore(dateReference.add(const Duration(days: 1)))) {
            sortiesPendant += quantite;

            // Ajouter aux détails
            detailsSorties.add({
              'id': doc.id,
              'date': dateVenteDateTime,
              'quantite': quantite,
              'prixUnitaire': produitItem['prixUnitaire'] as num? ?? 0,
              'prixTotal': produitItem['prixTotalProduit'] as num? ?? 0,
              'vendeur': data['nomVendeur'] as String? ?? 'Vendeur inconnu',
            });
          }
        }
      }

      // Récupérer tous les ajustements
      // Parcourir les bons d'entrée pour chercher les ajustements
      QuerySnapshot bonsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .get();

      for (var bonDoc in bonsSnapshot.docs) {
        String bonId = bonDoc.id;
        Map<String, dynamic>? bonData = bonDoc.data() as Map<String, dynamic>?;
        if (bonData == null) continue;

        // Pour chaque bon, vérifier s'il y a des ajustements pour ce produit
        DocumentSnapshot tracesSnapshot = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('entrees_stock')
            .doc(bonId)
            .collection('traces_ajustements')
            .doc('historique')
            .get();

        if (tracesSnapshot.exists) {
          Map<String, dynamic>? data =
              tracesSnapshot.data() as Map<String, dynamic>?;
          if (data == null) continue;

          List<dynamic>? ajustementsList =
              data['ajustements'] as List<dynamic>?;
          if (ajustementsList == null) continue;

          for (var ajustement in ajustementsList) {
            if (ajustement is! Map) continue;

            String? ajustProduitId = ajustement['produitId'] as String?;
            if (ajustProduitId == null || ajustProduitId != produitId) continue;

            Timestamp? dateAjustement =
                ajustement['dateAjustement'] as Timestamp?;
            if (dateAjustement == null) continue;

            DateTime dateAjustementDt = dateAjustement.toDate();
            num difference = (ajustement['difference'] as num?) ?? 0;

            // Vérifier si l'ajustement est après la date de référence (pour calcul du stock)
            if (dateAjustementDt.isAfter(dateReference)) {
              if (difference > 0) {
                ajustementsPositifsApres += difference;
              } else {
                ajustementsNegatifsApres += difference.abs();
              }
            }

            // Vérifier si l'ajustement est pendant la période (pour information)
            if (dateAjustementDt.isAfter(debutPeriode) &&
                dateAjustementDt
                    .isBefore(dateReference.add(const Duration(days: 1)))) {
              if (difference > 0) {
                ajustementsPositifsPendant += difference;
              } else {
                ajustementsNegatifsPendant += difference.abs();
              }

              // Ajouter aux détails
              detailsAjustements.add({
                'bonId': bonId,
                'date': dateAjustementDt,
                'quantiteAvant': ajustement['quantiteAvant'] as num? ?? 0,
                'quantiteApres': ajustement['quantiteApres'] as num? ?? 0,
                'difference': difference,
                'typeAjustement':
                    ajustement['typeAjustement'] as String? ?? 'inconnu',
                'motif': ajustement['motif'] as String? ?? '',
                'userId': ajustement['userId'] as String? ?? '',
                'userNom':
                    ajustement['userNom'] as String? ?? 'Utilisateur inconnu',
                'bonReference': bonData['numBon'] as String? ?? '',
              });
            }
          }
        }
      }

      // Récupérer les transferts entrants
      QuerySnapshot transfertsEntrantsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('transferts_recus')
          .orderBy('dateTransfert', descending: true)
          .get();

      // Traiter les transferts entrants
      for (var doc in transfertsEntrantsSnapshot.docs) {
        Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        Timestamp? dateTransfert = data['dateTransfert'] as Timestamp?;
        if (dateTransfert == null) continue;

        DateTime dateTransfertDt = dateTransfert.toDate();

        List<dynamic>? produitsList = data['produits'] as List<dynamic>?;
        if (produitsList == null) continue;

        for (var produitItem in produitsList) {
          if (produitItem is! Map) continue;

          String? itemId = produitItem['produitId'] as String?;
          if (itemId == null || itemId != produitId) continue;

          // Gérer la quantité de manière sécurisée
          num quantite = 0;
          dynamic rawQuantite = produitItem['quantite'];
          if (rawQuantite is num) {
            quantite = rawQuantite;
          } else if (rawQuantite is String) {
            try {
              quantite = double.parse(rawQuantite);
            } catch (e) {
              // Ignorer les valeurs non-numériques
            }
          }

          // Vérifier si le transfert est après la date de référence (pour calcul du stock)
          if (dateTransfertDt.isAfter(dateReference)) {
            transfertsEntrantsApres += quantite;
          }

          // Vérifier si le transfert est pendant la période (pour information)
          if (dateTransfertDt.isAfter(debutPeriode) &&
              dateTransfertDt
                  .isBefore(dateReference.add(const Duration(days: 1)))) {
            transfertsEntrantsPendant += quantite;

            // Ajouter aux détails
            detailsTransfertsEntrants.add({
              'id': doc.id,
              'date': dateTransfertDt,
              'quantite': quantite,
              'magasinSource':
                  data['magasinSourceNom'] as String? ?? 'Magasin inconnu',
              'statut': data['statut'] as String? ?? 'inconnu',
              'utilisateur':
                  data['utilisateurNom'] as String? ?? 'Utilisateur inconnu',
            });
          }
        }
      }

      // Récupérer les transferts sortants
      QuerySnapshot transfertsSortantsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('transferts_realises')
          .orderBy('dateTransfert', descending: true)
          .get();

      // Traiter les transferts sortants
      for (var doc in transfertsSortantsSnapshot.docs) {
        Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        Timestamp? dateTransfert = data['dateTransfert'] as Timestamp?;
        if (dateTransfert == null) continue;

        DateTime dateTransfertDt = dateTransfert.toDate();

        List<dynamic>? produitsList = data['produits'] as List<dynamic>?;
        if (produitsList == null) continue;

        for (var produitItem in produitsList) {
          if (produitItem is! Map) continue;

          String? itemId = produitItem['produitId'] as String?;
          if (itemId == null || itemId != produitId) continue;

          // Gérer la quantité de manière sécurisée
          num quantite = 0;
          dynamic rawQuantite = produitItem['quantite'];
          if (rawQuantite is num) {
            quantite = rawQuantite;
          } else if (rawQuantite is String) {
            try {
              quantite = double.parse(rawQuantite);
            } catch (e) {
              // Ignorer les valeurs non-numériques
            }
          }

          // Vérifier si le transfert est après la date de référence (pour calcul du stock)
          if (dateTransfertDt.isAfter(dateReference)) {
            transfertsSortantsApres += quantite;
          }

          // Vérifier si le transfert est pendant la période (pour information)
          if (dateTransfertDt.isAfter(debutPeriode) &&
              dateTransfertDt
                  .isBefore(dateReference.add(const Duration(days: 1)))) {
            transfertsSortantsPendant += quantite;

            // Ajouter aux détails
            detailsTransfertsSortants.add({
              'id': doc.id,
              'date': dateTransfertDt,
              'quantite': quantite,
              'magasinDestination':
                  data['magasinDestinationNom'] as String? ?? 'Magasin inconnu',
              'statut': data['statut'] as String? ?? 'inconnu',
              'utilisateur':
                  data['utilisateurNom'] as String? ?? 'Utilisateur inconnu',
            });
          }
        }
      }

      // Calculer le stock à la date de référence
      // Formule: Stock à date X = Stock actuel - Entrées après + Sorties après - Ajustements positifs après + Ajustements négatifs après - Transferts entrants après + Transferts sortants après
      num stockADate = stockActuel -
          entreesApres +
          sortiesApres -
          ajustementsPositifsApres +
          ajustementsNegatifsApres -
          transfertsEntrantsApres +
          transfertsSortantsApres;

      // Récupérer le prix d'achat et le prix de vente à cette date
      Map<String, dynamic>? dernierPrixAchat =
          _gestionnaireProduits.getDernierPrixAchat(produit);
      Map<String, dynamic>? dernierPrixVente =
          _gestionnaireProduits.getDernierPrixVente(produit);

      num prixAchat = 0;
      if (dernierPrixAchat != null) {
        prixAchat = (dernierPrixAchat['prix'] as num?) ??
            (dernierPrixAchat['prixAchat'] as num?) ??
            0;
      }

      num prixVente = 0;
      if (dernierPrixVente != null) {
        prixVente = (dernierPrixVente['prixVente'] as num?) ?? 0;
      }

      // Trier tous les détails par date (du plus récent au plus ancien)
      detailsEntrees.sort(
          (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
      detailsSorties.sort(
          (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
      detailsAjustements.sort(
          (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
      detailsTransfertsEntrants.sort(
          (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
      detailsTransfertsSortants.sort(
          (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

      return {
        'success': true,
        'message': 'Stock calculé avec succès',
        'produit': {
          'id': produitId,
          'nom': nomProduit,
          'unite': uniteProduit,
        },
        'stockActuel': stockActuel,
        'stockADate': stockADate,
        'date': dateReference,
        'periode': {
          'debut': debutPeriode,
          'fin': dateReference,
        },
        'mouvementsApresDate': {
          'entrees': entreesApres,
          'sorties': sortiesApres,
          'ajustementsPositifs': ajustementsPositifsApres,
          'ajustementsNegatifs': ajustementsNegatifsApres,
          'transfertsEntrants': transfertsEntrantsApres,
          'transfertsSortants': transfertsSortantsApres,
        },
        'mouvementsPendant': {
          'entrees': entreesPendant,
          'sorties': sortiesPendant,
          'ajustementsPositifs': ajustementsPositifsPendant,
          'ajustementsNegatifs': ajustementsNegatifsPendant,
          'transfertsEntrants': transfertsEntrantsPendant,
          'transfertsSortants': transfertsSortantsPendant,
          'total': entreesPendant +
              transfertsEntrantsPendant +
              ajustementsPositifsPendant -
              sortiesPendant -
              transfertsSortantsPendant -
              ajustementsNegatifsPendant,
        },
        'details': {
          'entrees': detailsEntrees,
          'sorties': detailsSorties,
          'ajustements': detailsAjustements,
          'transfertsEntrants': detailsTransfertsEntrants,
          'transfertsSortants': detailsTransfertsSortants,
        },
        'valeurs': {
          'prixAchat': prixAchat,
          'prixVente': prixVente,
          'valeurStock': stockADate * prixAchat,
        }
      };
    } catch (e, stackTrace) {
      print('Erreur lors du calcul du stock à date: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
        'stock': 0,
      };
    }
  }

  /// Récupère la quantité en stock pour plusieurs produits à une date spécifique
  /// et inclut tous les mouvements de stock pendant une période donnée
  Future<Map<String, dynamic>> getStockMagasinADate({
    required String magasinId,
    required DateTime dateReference,
    DateTime? dateDebut,
    List<String>? produitIds,
  }) async {
    try {
      // Si dateDebut n'est pas spécifiée, on utilise la date de référence moins 30 jours par défaut
      final DateTime debutPeriode =
          dateDebut ?? dateReference.subtract(const Duration(days: 30));

      // Récupérer la liste des produits
      List<ProduitMagasin> produits = [];

      if (produitIds != null && produitIds.isNotEmpty) {
        // Récupérer uniquement les produits spécifiés
        for (String id in produitIds) {
          ProduitMagasin? produit =
              await _gestionnaireProduits.getProduitMagasin(magasinId, id);
          if (produit != null) {
            produits.add(produit);
          }
        }
      } else {
        // Récupérer tous les produits
        produits = await _gestionnaireProduits.getProduitsMagasin(magasinId);
      }

      if (produits.isEmpty) {
        return {
          'success': true,
          'message': 'Aucun produit trouvé dans ce magasin',
          'produits': [],
          'totaux': {
            'nombreProduits': 0,
            'valeurTotaleStock': 0,
          }
        };
      }

      // Récupérer les informations du magasin
      DocumentSnapshot magasinSnapshot =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinSnapshot.exists) {
        Map<String, dynamic>? magasinData =
            magasinSnapshot.data() as Map<String, dynamic>?;
        if (magasinData != null) {
          magasinNom = magasinData['nom'] as String? ?? 'Magasin inconnu';
        }
      }

      // Calculer le stock pour chaque produit
      List<Map<String, dynamic>> produitsStock = [];
      num valeurTotaleStock = 0;

      // Compteurs pour les totaux des mouvements
      num totalEntreesPendant = 0;
      num totalSortiesPendant = 0;
      num totalAjustementsPositifsPendant = 0;
      num totalAjustementsNegatifsPendant = 0;
      num totalTransfertsEntrantsPendant = 0;
      num totalTransfertsSortantsPendant = 0;

      for (var produit in produits) {
        Map<String, dynamic> stockResult = await getStockProduitADate(
          magasinId: magasinId,
          produitId: produit.idProduit,
          dateReference: dateReference,
          dateDebut: debutPeriode,
        );

        if (stockResult['success'] == true) {
          // Ajouter aux compteurs totaux des mouvements
          Map<String, dynamic>? mvts =
              stockResult['mouvementsPendant'] as Map<String, dynamic>?;
          if (mvts != null) {
            totalEntreesPendant += (mvts['entrees'] as num?) ?? 0;
            totalSortiesPendant += (mvts['sorties'] as num?) ?? 0;
            totalAjustementsPositifsPendant +=
                (mvts['ajustementsPositifs'] as num?) ?? 0;
            totalAjustementsNegatifsPendant +=
                (mvts['ajustementsNegatifs'] as num?) ?? 0;
            totalTransfertsEntrantsPendant +=
                (mvts['transfertsEntrants'] as num?) ?? 0;
            totalTransfertsSortantsPendant +=
                (mvts['transfertsSortants'] as num?) ?? 0;
          }

          // Définir les valeurs par défaut pour éviter les erreurs de nullabilité
          num stockActuel = (stockResult['stockActuel'] as num?) ?? 0;
          num stockADate = (stockResult['stockADate'] as num?) ?? 0;
          num prixAchat = 0;
          num prixVente = 0;
          num valeurStock = 0;

          Map<String, dynamic>? valeurs =
              stockResult['valeurs'] as Map<String, dynamic>?;
          if (valeurs != null) {
            prixAchat = (valeurs['prixAchat'] as num?) ?? 0;
            prixVente = (valeurs['prixVente'] as num?) ?? 0;
            valeurStock = (valeurs['valeurStock'] as num?) ?? 0;
          }

          // Ajouter aux produits
          produitsStock.add({
            'id': produit.idProduit,
            'nom': produit.nomProduit,
            'categorie': produit.categorie,
            'unite': produit.unite,
            'stockActuel': stockActuel,
            'stockADate': stockADate,
            'stockCritique': produit.qteCritique,
            'estCritique': stockADate <= (produit.qteCritique ?? 0),
            'estNul': stockADate <= 0,
            'prixAchat': prixAchat,
            'prixVente': prixVente,
            'valeurStock': valeurStock,
            'reference': produit.reference,
            'mouvementsPendant': mvts ?? {},
            'details': stockResult['details'] as Map<String, dynamic>? ?? {},
          });

          valeurTotaleStock += valeurStock;
        }
      }

      // Calculer les statistiques
      int nombreProduitsStockCritique =
          produitsStock.where((p) => p['estCritique'] == true).length;
      int nombreProduitsStockNul =
          produitsStock.where((p) => p['estNul'] == true).length;

      // Trier par stock croissant (les plus critiques d'abord)
      produitsStock.sort(
          (a, b) => (a['stockADate'] as num).compareTo(b['stockADate'] as num));

      // Calculer la répartition du stock par catégorie
      Map<String, num> stockParCategorie = {};
      for (var produitData in produitsStock) {
        String categorie =
            (produitData['categorie'] as String?) ?? 'Non catégorisé';
        stockParCategorie[categorie] = (stockParCategorie[categorie] ?? 0) +
            (produitData['valeurStock'] as num);
      }

      // Formater pour graphique
      List<Map<String, dynamic>> stockParCategorieGraph =
          stockParCategorie.entries.map((entry) {
        return {
          'categorie': entry.key,
          'valeur': entry.value,
          'pourcentage': valeurTotaleStock > 0
              ? (entry.value / valeurTotaleStock * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par valeur de stock
      stockParCategorieGraph
          .sort((a, b) => (b['valeur'] as num).compareTo(a['valeur'] as num));

      // Calculer le total des mouvements
      num totalMouvements = totalEntreesPendant +
          totalTransfertsEntrantsPendant +
          totalAjustementsPositifsPendant -
          totalSortiesPendant -
          totalTransfertsSortantsPendant -
          totalAjustementsNegatifsPendant;

      // Résultat final
      return {
        'success': true,
        'donnees': {
          'date': dateReference,
          'periode': {
            'debut': debutPeriode,
            'fin': dateReference,
          },
          'magasin': {
            'id': magasinId,
            'nom': magasinNom,
          },
          'totaux': {
            'nombreProduits': produits.length,
            'valeurTotaleStock': valeurTotaleStock,
            'nombreProduitsStockCritique': nombreProduitsStockCritique,
            'nombreProduitsStockNul': nombreProduitsStockNul,
            'pourcentageCritique': produits.length > 0
                ? (nombreProduitsStockCritique / produits.length * 100)
                        .toStringAsFixed(1) +
                    '%'
                : '0%',
          },
          'mouvementsPendant': {
            'entrees': totalEntreesPendant,
            'sorties': totalSortiesPendant,
            'ajustementsPositifs': totalAjustementsPositifsPendant,
            'ajustementsNegatifs': totalAjustementsNegatifsPendant,
            'transfertsEntrants': totalTransfertsEntrantsPendant,
            'transfertsSortants': totalTransfertsSortantsPendant,
            'total': totalMouvements,
          },
          'graphiques': {
            'stockParCategorie': stockParCategorieGraph,
          },
          'produits': produitsStock,
        }
      };
    } catch (e, stackTrace) {
      print('Erreur lors du calcul du stock du magasin à date: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère des indicateurs de performance clés (KPI) pour un magasin
  Future<Map<String, dynamic>> getKPI({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer les informations du magasin
      DocumentSnapshot magasinSnapshot =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinSnapshot.exists) {
        Map<String, dynamic> magasinData =
            magasinSnapshot.data() as Map<String, dynamic>;
        magasinNom = magasinData['nom'] ?? 'Magasin inconnu';
      }

      // Période précédente de même durée pour les comparaisons
      int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;
      DateTime debutPeriodePrecedente =
          debutPeriode.subtract(Duration(days: nombreJours));
      DateTime finPeriodePrecedente = debutPeriode.subtract(Duration(days: 1));

      // Récupérer les données de ventes de la période actuelle
      Map<String, dynamic> donneesVentes = await getReportingVentes(
        magasinId: magasinId,
        dateDebut: debutPeriode,
        dateFin: finPeriode,
      );

      // Récupérer les données de stock
      Map<String, dynamic> donneesStock = await getReportingStock(
        magasinId: magasinId,
        dateDebut: debutPeriode,
        dateFin: finPeriode,
      );

      // Récupérer les données de ventes de la période précédente pour comparaison
      Map<String, dynamic> donneesVentesPrecedentes = await getReportingVentes(
        magasinId: magasinId,
        dateDebut: debutPeriodePrecedente,
        dateFin: finPeriodePrecedente,
      );

      // Extraire les indicateurs de base
      Map<String, dynamic> ventesDonnees = donneesVentes['success']
          ? donneesVentes['donnees']
          : _creerDonneesVentesVides(debutPeriode, finPeriode);

      Map<String, dynamic> stockDonnees = donneesStock['success']
          ? donneesStock['donnees']
          : _creerDonneesStockVides(debutPeriode, finPeriode);

      Map<String, dynamic> ventesPrecedentesDonnees =
          donneesVentesPrecedentes['success']
              ? donneesVentesPrecedentes['donnees']
              : _creerDonneesVentesVides(
                  debutPeriodePrecedente, finPeriodePrecedente);

      // Extraire les valeurs clés
      num totalVentes = ventesDonnees['totaux']['montant'] ?? 0;
      num nombreVentes = ventesDonnees['totaux']['nombreVentes'] ?? 0;
      num panierMoyen = ventesDonnees['totaux']['moyenneMontantParVente'] ?? 0;
      num ventesQuotidiennes =
          ventesDonnees['totaux']['moyenneVentesParJour'] ?? 0;

      num totalVentesPrecedentes =
          ventesPrecedentesDonnees['totaux']['montant'] ?? 0;
      num nombreVentesPrecedentes =
          ventesPrecedentesDonnees['totaux']['nombreVentes'] ?? 0;
      num panierMoyenPrecedent =
          ventesPrecedentesDonnees['totaux']['moyenneMontantParVente'] ?? 0;

      num valeurStock = stockDonnees['totaux']['valeurTotaleStock'] ?? 0;
      num stockCritiquePourcentage =
          stockDonnees['totaux']['nombreProduitsStockCritique'] > 0 &&
                  stockDonnees['totaux']['nombreProduits'] > 0
              ? (stockDonnees['totaux']['nombreProduitsStockCritique'] /
                  stockDonnees['totaux']['nombreProduits'] *
                  100)
              : 0;

      // Calculer les tendances
      num tendanceCA = totalVentesPrecedentes > 0
          ? ((totalVentes - totalVentesPrecedentes) /
              totalVentesPrecedentes *
              100)
          : (totalVentes > 0 ? 100 : 0);

      num tendanceVentes = nombreVentesPrecedentes > 0
          ? ((nombreVentes - nombreVentesPrecedentes) /
              nombreVentesPrecedentes *
              100)
          : (nombreVentes > 0 ? 100 : 0);

      num tendancePanier = panierMoyenPrecedent > 0
          ? ((panierMoyen - panierMoyenPrecedent) / panierMoyenPrecedent * 100)
          : (panierMoyen > 0 ? 100 : 0);

      // Calculer d'autres KPI
      num tauxRotation = valeurStock > 0 ? totalVentes / valeurStock : 0;

      num stockMoyen = 0;
      if (stockDonnees['produits'] != null &&
          (stockDonnees['produits'] as List).isNotEmpty) {
        num totalStock = 0;
        for (var produit in stockDonnees['produits']) {
          totalStock += (produit['stockActuel'] ?? 0);
        }
        stockMoyen = totalStock / (stockDonnees['produits'] as List).length;
      }

      return {
        'success': true,
        'donnees': {
          'magasin': {
            'id': magasinId,
            'nom': magasinNom,
          },
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
            'nombreJours': nombreJours,
          },
          'ventes': {
            'chiffreAffaires': {
              'valeur': totalVentes,
              'tendance': tendanceCA.toStringAsFixed(1) + '%',
              'tendancePositive': tendanceCA >= 0,
            },
            'nombreVentes': {
              'valeur': nombreVentes,
              'tendance': tendanceVentes.toStringAsFixed(1) + '%',
              'tendancePositive': tendanceVentes >= 0,
            },
            'panierMoyen': {
              'valeur': panierMoyen,
              'tendance': tendancePanier.toStringAsFixed(1) + '%',
              'tendancePositive': tendancePanier >= 0,
            },
            'ventesQuotidiennes': {
              'valeur': ventesQuotidiennes,
              'tendance': '0%', // Calculer si nécessaire
              'tendancePositive': true,
            },
          },
          'stock': {
            'valeurTotale': {
              'valeur': valeurStock,
            },
            'stockMoyen': {
              'valeur': stockMoyen,
            },
            'tauxRotation': {
              'valeur': tauxRotation.toStringAsFixed(2),
            },
            'stockCritique': {
              'pourcentage': stockCritiquePourcentage.toStringAsFixed(1) + '%',
              'nombreProduits':
                  stockDonnees['totaux']['nombreProduitsStockCritique'] ?? 0,
            },
            'stockNul': {
              'nombreProduits':
                  stockDonnees['totaux']['nombreProduitsStockNul'] ?? 0,
            },
          },
        }
      };
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des KPI: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }
}

// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:gestion_apps/data/class_et_parametre.dart';
// import 'package:gestion_apps/firebasedata/service_ajustement.dart';
// import 'package:gestion_apps/firebasedata/gestionnaire_produit_magasin.dart';
// import 'package:intl/intl.dart';

// /// Service pour gérer les données des rapports pour les gérants de magasin
// class ServiceReporting {
//   // Singleton pattern
//   static final ServiceReporting _instance = ServiceReporting._internal();
//   factory ServiceReporting() => _instance;
//   ServiceReporting._internal();

//   // Instance de FirebaseFirestore
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;

//   // Gestionnaires associés
//   final GestionnaireProduitsMagasin _gestionnaireProduits =
//       GestionnaireProduitsMagasin();
//   final GestionnaireAjustementBon _gestionnaireAjustement =
//       GestionnaireAjustementBon();

//   /// Récupère les données des ventes pour une période spécifique
//   /// Retourne les données formatées pour l'affichage et les graphiques
//   Future<Map<String, dynamic>> getReportingVentes({
//     required String magasinId,
//     DateTime? dateDebut,
//     DateTime? dateFin,
//     String? vendeurId,
//     bool inclureVentesAnnulees = false,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       // Par défaut, on prend les 30 derniers jours
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Construire la requête
//       Query query = _firestore
//           .collection('magasins')
//           .doc(magasinId)
//           .collection('ventes')
//           .orderBy('date', descending: true);

//       // Filtrer par dates
//       query = query
//           .where('date',
//               isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
//           .where('date', isLessThanOrEqualTo: Timestamp.fromDate(finPeriode));

//       // Filtrer par vendeur si spécifié
//       if (vendeurId != null && vendeurId.isNotEmpty) {
//         query = query.where('idVendeur', isEqualTo: vendeurId);
//       }

//       // Exclure les ventes annulées par défaut
//       if (!inclureVentesAnnulees) {
//         query = query.where('annule', isEqualTo: false);
//       }

//       // Exécuter la requête
//       QuerySnapshot snapshot = await query.get();

//       if (snapshot.docs.isEmpty) {
//         return {
//           'success': true,
//           'message': 'Aucune vente trouvée pour cette période',
//           'donnees': _creerDonneesVentesVides(debutPeriode, finPeriode),
//         };
//       }

//       // Structures pour stocker les données agrégées
//       Map<String, num> venteParJour = {};
//       Map<String, num> ventesParProduit = {};
//       Map<String, num> ventesParVendeur = {};
//       List<Map<String, dynamic>> ventesData = [];

//       // Variables pour calculer les totaux
//       num totalVentes = 0;
//       num totalProduits = 0;
//       num montantMaxJour = 0;
//       num montantMinJour = double.infinity;
//       int nombreVentes = 0;

//       // Calculer le nombre de jours dans la période
//       int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;

//       // Initialiser les données par jour avec des 0 pour tous les jours de la période
//       for (int i = 0; i < nombreJours; i++) {
//         DateTime jour = debutPeriode.add(Duration(days: i));
//         String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
//         venteParJour[jourFormate] = 0;
//       }

//       // Parcourir les résultats
//       for (var doc in snapshot.docs) {
//         Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

//         // Extraire la date de vente
//         Timestamp dateVente = data['date'];
//         DateTime dateVenteDateTime = dateVente.toDate();
//         String jourVente = DateFormat('yyyy-MM-dd').format(dateVenteDateTime);

//         // Ajouter au montant total du jour
//         num montantVente = data['totalVente'] ?? 0;
//         venteParJour[jourVente] = (venteParJour[jourVente] ?? 0) + montantVente;

//         // Compter les ventes par vendeur
//         String vendeurId = data['idVendeur'] ?? 'inconnu';
//         String vendeurNom = data['nomVendeur'] ?? 'Inconnu';
//         String vendeurKey = '$vendeurId:$vendeurNom';
//         ventesParVendeur[vendeurKey] =
//             (ventesParVendeur[vendeurKey] ?? 0) + montantVente;

//         // Compter les ventes par produit
//         List<dynamic> produits = data['produits'] ?? [];
//         for (var produit in produits) {
//           String produitId = produit['idProduit'] ?? '';
//           String produitNom = produit['nomProduit'] ?? 'Inconnu';
//           String produitKey = '$produitId:$produitNom';
//           num prixTotal = produit['prixTotalProduit'] ?? 0;

//           ventesParProduit[produitKey] =
//               (ventesParProduit[produitKey] ?? 0) + prixTotal;
//           totalProduits += (produit['qteProduit'] ?? 0);
//         }

//         // Mettre à jour les totaux
//         totalVentes += montantVente;
//         nombreVentes++;

//         // Ajouter aux données détaillées
//         ventesData.add({
//           'id': doc.id,
//           'date': dateVenteDateTime,
//           'montant': montantVente,
//           'vendeur': vendeurNom,
//           'vendeurId': vendeurId,
//           'nombreProduits': produits.length,
//           'annule': data['annule'] ?? false,
//         });
//       }

//       // Trouver le min et max par jour
//       for (var montant in venteParJour.values) {
//         if (montant > montantMaxJour) montantMaxJour = montant;
//         if (montant < montantMinJour && montant > 0) montantMinJour = montant;
//       }
//       if (montantMinJour == double.infinity) montantMinJour = 0;

//       // Formater les données pour les graphiques
//       List<Map<String, dynamic>> venteParJourGraph =
//           venteParJour.entries.map((entry) {
//         return {
//           'date': entry.key,
//           'montant': entry.value,
//         };
//       }).toList();

//       // Trier par date
//       venteParJourGraph.sort((a, b) => a['date'].compareTo(b['date']));

//       // Préparer les données des tops produits
//       List<Map<String, dynamic>> topProduits =
//           ventesParProduit.entries.map((entry) {
//         List<String> keyParts = entry.key.split(':');
//         return {
//           'id': keyParts[0],
//           'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
//           'montant': entry.value,
//           'pourcentage': totalVentes > 0
//               ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
//               : '0%',
//         };
//       }).toList();

//       // Trier par montant décroissant
//       topProduits
//           .sort((a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

//       // Préparer les données des tops vendeurs
//       List<Map<String, dynamic>> topVendeurs =
//           ventesParVendeur.entries.map((entry) {
//         List<String> keyParts = entry.key.split(':');
//         return {
//           'id': keyParts[0],
//           'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
//           'montant': entry.value,
//           'pourcentage': totalVentes > 0
//               ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
//               : '0%',
//         };
//       }).toList();

//       // Trier par montant décroissant
//       topVendeurs
//           .sort((a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

//       // Calculer quelques statistiques
//       num moyenneVentesParJour =
//           nombreJours > 0 ? totalVentes / nombreJours : 0;
//       num moyenneMontantParVente =
//           nombreVentes > 0 ? totalVentes / nombreVentes : 0;
//       num moyenneProduitParVente =
//           nombreVentes > 0 ? totalProduits / nombreVentes : 0;

//       // Regrouper toutes les données
//       Map<String, dynamic> resultat = {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//             'nombreJours': nombreJours,
//           },
//           'totaux': {
//             'montant': totalVentes,
//             'nombreVentes': nombreVentes,
//             'nombreProduits': totalProduits,
//             'moyenneVentesParJour': moyenneVentesParJour,
//             'moyenneMontantParVente': moyenneMontantParVente,
//             'moyenneProduitParVente': moyenneProduitParVente,
//             'montantMaxJour': montantMaxJour,
//             'montantMinJour': montantMinJour,
//           },
//           'graphiques': {
//             'venteParJour': venteParJourGraph,
//             'topProduits': topProduits.take(10).toList(), // Top 10 seulement
//             'topVendeurs': topVendeurs,
//           },
//           'detailsVentes': ventesData,
//         }
//       };

//       return resultat;
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération des données de ventes: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//         'donnees': _creerDonneesVentesVides(dateDebut, dateFin),
//       };
//     }
//   }

//   /// Crée une structure de données vide pour les ventes
//   Map<String, dynamic> _creerDonneesVentesVides(
//       DateTime? dateDebut, DateTime? dateFin) {
//     final DateTime now = DateTime.now();
//     final DateTime fin = dateFin ?? now;
//     final DateTime debut = dateDebut ?? fin.subtract(Duration(days: 30));
//     int nombreJours = fin.difference(debut).inDays + 1;

//     // Créer une structure de données vide mais complète
//     List<Map<String, dynamic>> venteParJourVide = [];
//     for (int i = 0; i < nombreJours; i++) {
//       DateTime jour = debut.add(Duration(days: i));
//       String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
//       venteParJourVide.add({
//         'date': jourFormate,
//         'montant': 0,
//       });
//     }

//     return {
//       'periode': {
//         'debut': debut,
//         'fin': fin,
//         'nombreJours': nombreJours,
//       },
//       'totaux': {
//         'montant': 0,
//         'nombreVentes': 0,
//         'nombreProduits': 0,
//         'moyenneVentesParJour': 0,
//         'moyenneMontantParVente': 0,
//         'moyenneProduitParVente': 0,
//         'montantMaxJour': 0,
//         'montantMinJour': 0,
//       },
//       'graphiques': {
//         'venteParJour': venteParJourVide,
//         'topProduits': [],
//         'topVendeurs': [],
//       },
//       'detailsVentes': [],
//     };
//   }

//   /// Récupère les données des stocks et mouvements pour une période spécifique
//   Future<Map<String, dynamic>> getReportingStock({
//     required String magasinId,
//     DateTime? dateDebut,
//     DateTime? dateFin,
//     String? produitId,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer tous les produits actifs du magasin
//       List<ProduitMagasin> produits;
//       if (produitId != null && produitId.isNotEmpty) {
//         // Récupérer un produit spécifique
//         ProduitMagasin? produitSpecifique =
//             await _gestionnaireProduits.getProduitMagasin(magasinId, produitId);
//         produits = produitSpecifique != null ? [produitSpecifique] : [];
//       } else {
//         // Récupérer tous les produits
//         produits = await _gestionnaireProduits.getProduitsMagasin(magasinId);
//       }

//       if (produits.isEmpty) {
//         return {
//           'success': true,
//           'message': 'Aucun produit trouvé dans ce magasin',
//           'donnees': _creerDonneesStockVides(debutPeriode, finPeriode),
//         };
//       }

//       // Structures pour stocker les données
//       List<Map<String, dynamic>> produitsData = [];
//       num valeurTotaleStock = 0;
//       int nombreProduitsStockCritique = 0;
//       int nombreProduitsStockNul = 0;

//       // Récupérer les entrées en stock pour la période
//       QuerySnapshot entreeSnapshot = await _firestore
//           .collection('magasins')
//           .doc(magasinId)
//           .collection('entrees_stock')
//           .where('dateCreation',
//               isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
//           .where('dateCreation',
//               isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//           .orderBy('dateCreation', descending: true)
//           .get();

//       // Récupérer les ventes (sorties de stock) pour la période
//       QuerySnapshot venteSnapshot = await _firestore
//           .collection('magasins')
//           .doc(magasinId)
//           .collection('ventes')
//           .where('date',
//               isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
//           .where('date', isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//           .where('annule', isEqualTo: false)
//           .orderBy('date', descending: true)
//           .get();

//       // Comptabiliser les mouvements de stock par produit
//       Map<String, Map<String, dynamic>> mouvementsParProduit = {};

//       // Traiter les entrées en stock
//       for (var doc in entreeSnapshot.docs) {
//         Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
//         List<dynamic> produitsList = data['produits'] ?? [];

//         for (var produit in produitsList) {
//           String produitId = produit['id'] ?? '';
//           if (produitId.isEmpty) continue;

//           if (!mouvementsParProduit.containsKey(produitId)) {
//             mouvementsParProduit[produitId] = {
//               'entrees': 0,
//               'sorties': 0,
//               'ajustements': 0,
//               'mouvements': [],
//             };
//           }

//           num quantite = (produit['qte'] ?? 0);
//           mouvementsParProduit[produitId]?['entrees'] =
//               (mouvementsParProduit[produitId]?['entrees'] as num) + quantite;

//           // Ajouter aux mouvements détaillés
//           mouvementsParProduit[produitId]?['mouvements'].add({
//             'id': doc.id,
//             'type': 'entree',
//             'date': data['dateCreation']?.toDate(),
//             'quantite': quantite,
//             'reference': data['numBon'] ?? '',
//             'fournisseur': data['fournisseur'] ?? '',
//           });
//         }
//       }

//       // Traiter les ventes (sorties)
//       for (var doc in venteSnapshot.docs) {
//         Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
//         List<dynamic> produitsList = data['produits'] ?? [];

//         for (var produit in produitsList) {
//           String produitId = produit['idProduit'] ?? '';
//           if (produitId.isEmpty) continue;

//           if (!mouvementsParProduit.containsKey(produitId)) {
//             mouvementsParProduit[produitId] = {
//               'entrees': 0,
//               'sorties': 0,
//               'ajustements': 0,
//               'mouvements': [],
//             };
//           }

//           num quantite = (produit['qteProduit'] ?? 0);
//           mouvementsParProduit[produitId]?['sorties'] =
//               (mouvementsParProduit[produitId]?['sorties'] as num) + quantite;

//           // Ajouter aux mouvements détaillés
//           mouvementsParProduit[produitId]?['mouvements'].add({
//             'id': doc.id,
//             'type': 'vente',
//             'date': data['date']?.toDate(),
//             'quantite': quantite,
//             'montant': produit['prixTotalProduit'] ?? 0,
//             'vendeur': data['nomVendeur'] ?? '',
//           });
//         }
//       }

//       // Récupérer les ajustements de stock pour chaque produit concerné
//       for (var produit in produits) {
//         String produitId = produit.idProduit;

//         // Récupérer les ajustements pour ce produit sur la période
//         List<Map<String, dynamic>> ajustements = [];

//         // Parcourir les bons d'entrée pour chercher les ajustements
//         QuerySnapshot bonsSnapshot = await _firestore
//             .collection('magasins')
//             .doc(magasinId)
//             .collection('entrees_stock')
//             .where('dateCreation',
//                 isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//             .get();

//         for (var bonDoc in bonsSnapshot.docs) {
//           String bonId = bonDoc.id;
//           // Pour chaque bon, vérifier s'il y a des ajustements pour ce produit
//           DocumentSnapshot tracesSnapshot = await _firestore
//               .collection('magasins')
//               .doc(magasinId)
//               .collection('entrees_stock')
//               .doc(bonId)
//               .collection('traces_ajustements')
//               .doc('historique')
//               .get();

//           if (tracesSnapshot.exists) {
//             Map<String, dynamic> data =
//                 tracesSnapshot.data() as Map<String, dynamic>;
//             if (data.containsKey('ajustements')) {
//               List<dynamic> ajustementsList = data['ajustements'];

//               for (var ajustement in ajustementsList) {
//                 if (ajustement['produitId'] == produitId &&
//                     ajustement['dateAjustement'] is Timestamp) {
//                   // Vérifier si l'ajustement est dans la période
//                   Timestamp dateAjustement = ajustement['dateAjustement'];
//                   if (dateAjustement.toDate().isAfter(debutPeriode) &&
//                       dateAjustement
//                           .toDate()
//                           .isBefore(finPeriode.add(Duration(days: 1)))) {
//                     // Ajouter aux ajustements
//                     ajustements.add({
//                       'bonId': bonId,
//                       'date': dateAjustement.toDate(),
//                       'quantiteAvant': ajustement['quantiteAvant'] ?? 0,
//                       'quantiteApres': ajustement['quantiteApres'] ?? 0,
//                       'difference': ajustement['difference'] ?? 0,
//                       'typeAjustement':
//                           ajustement['typeAjustement'] ?? 'inconnu',
//                       'motif': ajustement['motif'] ?? '',
//                     });

//                     // Mettre à jour le compteur d'ajustements
//                     if (!mouvementsParProduit.containsKey(produitId)) {
//                       mouvementsParProduit[produitId] = {
//                         'entrees': 0,
//                         'sorties': 0,
//                         'ajustements': 0,
//                         'mouvements': [],
//                       };
//                     }

//                     num difference = ajustement['difference'] ?? 0;
//                     mouvementsParProduit[produitId]?['ajustements'] =
//                         (mouvementsParProduit[produitId]?['ajustements']
//                                 as num) +
//                             difference;

//                     // Ajouter aux mouvements détaillés
//                     mouvementsParProduit[produitId]?['mouvements'].add({
//                       'id': bonId,
//                       'type': 'ajustement',
//                       'date': dateAjustement.toDate(),
//                       'quantite': difference,
//                       'motif': ajustement['motif'] ?? '',
//                     });
//                   }
//                 }
//               }
//             }
//           }
//         }
//       }

//       // Maintenant, préparer les données complètes pour chaque produit
//       for (var produit in produits) {
//         // Récupérer le dernier prix d'achat
//         Map<String, dynamic>? dernierPrixAchat =
//             _gestionnaireProduits.getDernierPrixAchat(produit);
//         num prixAchat = dernierPrixAchat != null
//             ? (dernierPrixAchat['prix'] ?? dernierPrixAchat['prixAchat'] ?? 0)
//             : 0;

//         // Récupérer le dernier prix de vente
//         Map<String, dynamic>? dernierPrixVente =
//             _gestionnaireProduits.getDernierPrixVente(produit);
//         num prixVente =
//             dernierPrixVente != null ? (dernierPrixVente['prixVente'] ?? 0) : 0;

//         // Calculer la valeur du stock
//         num valeurStock = produit.qte * prixAchat;
//         valeurTotaleStock += valeurStock;

//         // Vérifier si le stock est critique ou nul
//         bool estCritique = (produit.qte ?? 0) <= (produit.qteCritique ?? 0);
//         bool estNul = produit.qte <= 0;

//         if (estCritique) nombreProduitsStockCritique++;
//         if (estNul) nombreProduitsStockNul++;

//         // Récupérer les mouvements
//         Map<String, dynamic> mouvements =
//             mouvementsParProduit[produit.idProduit] ??
//                 {
//                   'entrees': 0,
//                   'sorties': 0,
//                   'ajustements': 0,
//                   'mouvements': [],
//                 };

//         // Trier les mouvements par date
//         List<dynamic> mouvementsList = mouvements['mouvements'];
//         mouvementsList.sort((a, b) {
//           DateTime dateA = a['date'] ?? DateTime.now();
//           DateTime dateB = b['date'] ?? DateTime.now();
//           return dateB.compareTo(dateA); // Du plus récent au plus ancien
//         });

//         // Calculer le taux de rotation du stock
//         num sorties = mouvements['sorties'];
//         num tauxRotation = produit.qte > 0 ? sorties / produit.qte : 0;

//         // Ajouter aux données des produits
//         produitsData.add({
//           'id': produit.idProduit,
//           'nom': produit.nomProduit,
//           'categorie': produit.categorie,
//           'unite': produit.unite,
//           'stockActuel': produit.qte,
//           'stockCritique': produit.qteCritique,
//           'estCritique': estCritique,
//           'estNul': estNul,
//           'prixAchat': prixAchat,
//           'prixVente': prixVente,
//           'valeurStock': valeurStock,
//           'reference': produit.reference,
//           'mouvements': {
//             'entrees': mouvements['entrees'],
//             'sorties': mouvements['sorties'],
//             'ajustements': mouvements['ajustements'],
//             'tauxRotation': tauxRotation,
//             'details': mouvementsList,
//           },
//         });
//       }

//       // Trier par stock croissant (les plus critiques d'abord)
//       produitsData.sort((a, b) =>
//           (a['stockActuel'] as num).compareTo(b['stockActuel'] as num));

//       // Calculer la répartition du stock par catégorie
//       Map<String, num> stockParCategorie = {};
//       for (var produitData in produitsData) {
//         String categorie = produitData['categorie'] ?? 'Non catégorisé';
//         stockParCategorie[categorie] = (stockParCategorie[categorie] ?? 0) +
//             (produitData['valeurStock'] ?? 0);
//       }

//       // Formater pour graphique
//       List<Map<String, dynamic>> stockParCategorieGraph =
//           stockParCategorie.entries.map((entry) {
//         return {
//           'categorie': entry.key,
//           'valeur': entry.value,
//           'pourcentage': valeurTotaleStock > 0
//               ? (entry.value / valeurTotaleStock * 100).toStringAsFixed(1) + '%'
//               : '0%',
//         };
//       }).toList();

//       // Trier par valeur de stock
//       stockParCategorieGraph
//           .sort((a, b) => (b['valeur'] as num).compareTo(a['valeur'] as num));

//       // Regrouper toutes les données
//       Map<String, dynamic> resultat = {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//           },
//           'totaux': {
//             'nombreProduits': produits.length,
//             'valeurTotaleStock': valeurTotaleStock,
//             'nombreProduitsStockCritique': nombreProduitsStockCritique,
//             'nombreProduitsStockNul': nombreProduitsStockNul,
//             'pourcentageCritique': produits.length > 0
//                 ? (nombreProduitsStockCritique / produits.length * 100)
//                         .toStringAsFixed(1) +
//                     '%'
//                 : '0%',
//           },
//           'graphiques': {
//             'stockParCategorie': stockParCategorieGraph,
//           },
//           'produits': produitsData,
//         }
//       };

//       return resultat;
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération des données de stock: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//         'donnees': _creerDonneesStockVides(dateDebut, dateFin),
//       };
//     }
//   }

//   /// Crée une structure de données vide pour les stocks
//   Map<String, dynamic> _creerDonneesStockVides(
//       DateTime? dateDebut, DateTime? dateFin) {
//     final DateTime now = DateTime.now();
//     final DateTime fin = dateFin ?? now;
//     final DateTime debut = dateDebut ?? fin.subtract(Duration(days: 30));

//     return {
//       'periode': {
//         'debut': debut,
//         'fin': fin,
//       },
//       'totaux': {
//         'nombreProduits': 0,
//         'valeurTotaleStock': 0,
//         'nombreProduitsStockCritique': 0,
//         'nombreProduitsStockNul': 0,
//         'pourcentageCritique': '0%',
//       },
//       'graphiques': {
//         'stockParCategorie': [],
//       },
//       'produits': [],
//     };
//   }

//   /// Récupère les données pour un tableau de bord global du magasin
//   /// Combine les données de ventes et stocks pour une vue d'ensemble
//   Future<Map<String, dynamic>> getTableauBordMagasin({
//     required String magasinId,
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer les données de ventes
//       Map<String, dynamic> donneesVentes = await getReportingVentes(
//         magasinId: magasinId,
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       // Récupérer les données de stock
//       Map<String, dynamic> donneesStock = await getReportingStock(
//         magasinId: magasinId,
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       // Récupérer les entrées en stock pour la période
//       QuerySnapshot entreeSnapshot = await _firestore
//           .collection('magasins')
//           .doc(magasinId)
//           .collection('entrees_stock')
//           .where('dateCreation',
//               isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
//           .where('dateCreation',
//               isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//           .orderBy('dateCreation', descending: true)
//           .get();

//       // Récupérer tous les utilisateurs du magasin (employés)
//       List<Map<String, dynamic>> utilisateurs =
//           await getEmployesMagasin(magasinId);
//       List<Map<String, dynamic>> vendeurs = utilisateurs
//           .where((user) =>
//               user['roleFlags'] != null &&
//               (user['roleFlags']['canSell'] ?? false))
//           .toList();

//       // Calculer quelques indicateurs clés de performance (KPI)
//       Map<String, dynamic> ventesDonnees = donneesVentes['success']
//           ? donneesVentes['donnees']
//           : _creerDonneesVentesVides(debutPeriode, finPeriode);
//       Map<String, dynamic> stockDonnees = donneesStock['success']
//           ? donneesStock['donnees']
//           : _creerDonneesStockVides(debutPeriode, finPeriode);

//       num totalVentes = ventesDonnees['totaux']['montant'] ?? 0;
//       num nombreVentes = ventesDonnees['totaux']['nombreVentes'] ?? 0;
//       num totalProduits = ventesDonnees['totaux']['nombreProduits'] ?? 0;
//       num valeurStock = stockDonnees['totaux']['valeurTotaleStock'] ?? 0;

//       // Indicateurs supplémentaires
//       num valorisationStockTotal = valeurStock;
//       num moyenneVentesQuotidiennes =
//           ventesDonnees['totaux']['moyenneVentesParJour'] ?? 0;
//       num tauxRotationGlobal = valeurStock > 0 ? totalVentes / valeurStock : 0;
//       int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;

//       // Tendances (comparaison avec période précédente de même durée)
//       DateTime debutPeriodePrecedente =
//           debutPeriode.subtract(Duration(days: nombreJours));
//       DateTime finPeriodePrecedente = debutPeriode.subtract(Duration(days: 1));

//       // Récupérer les données de ventes de la période précédente
//       Map<String, dynamic> donneesVentesPrecedentes = await getReportingVentes(
//         magasinId: magasinId,
//         dateDebut: debutPeriodePrecedente,
//         dateFin: finPeriodePrecedente,
//       );

//       Map<String, dynamic> ventesPrecedentesDonnees =
//           donneesVentesPrecedentes['success']
//               ? donneesVentesPrecedentes['donnees']
//               : _creerDonneesVentesVides(
//                   debutPeriodePrecedente, finPeriodePrecedente);

//       num totalVentesPrecedentes =
//           ventesPrecedentesDonnees['totaux']['montant'] ?? 0;
//       num tendanceVentes = totalVentesPrecedentes > 0
//           ? ((totalVentes - totalVentesPrecedentes) /
//               totalVentesPrecedentes *
//               100)
//           : (totalVentes > 0 ? 100 : 0);

//       // Préparer les données pour le tableau de bord
//       Map<String, dynamic> tableauBord = {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//             'nombreJours': nombreJours,
//           },
//           'kpi': {
//             'chiffreAffaires': {
//               'valeur': totalVentes,
//               'tendance': tendanceVentes.toStringAsFixed(1) + '%',
//               'tendancePositive': tendanceVentes >= 0,
//             },
//             'nombreVentes': {
//               'valeur': nombreVentes,
//               'tendance': totalVentesPrecedentes > 0
//                   ? (((nombreVentes -
//                                   ventesPrecedentesDonnees['totaux']
//                                       ['nombreVentes']) /
//                               ventesPrecedentesDonnees['totaux']
//                                   ['nombreVentes'] *
//                               100))
//                           .toStringAsFixed(1) +
//                       '%'
//                   : '0%',
//               'tendancePositive': nombreVentes >=
//                   (ventesPrecedentesDonnees['totaux']['nombreVentes'] ?? 0),
//             },
//             'panierMoyen': {
//               'valeur': ventesDonnees['totaux']['moyenneMontantParVente'] ?? 0,
//               'tendance': ventesPrecedentesDonnees['totaux']
//                           ['moyenneMontantParVente'] >
//                       0
//                   ? (((ventesDonnees['totaux']['moyenneMontantParVente'] -
//                                   ventesPrecedentesDonnees['totaux']
//                                       ['moyenneMontantParVente']) /
//                               ventesPrecedentesDonnees['totaux']
//                                   ['moyenneMontantParVente'] *
//                               100))
//                           .toStringAsFixed(1) +
//                       '%'
//                   : '0%',
//               'tendancePositive':
//                   (ventesDonnees['totaux']['moyenneMontantParVente'] ?? 0) >=
//                       (ventesPrecedentesDonnees['totaux']
//                               ['moyenneMontantParVente'] ??
//                           0),
//             },
//             'valorisationStock': {
//               'valeur': valorisationStockTotal,
//               'pourcentageCritique': stockDonnees['totaux']
//                   ['pourcentageCritique'],
//             },
//             'tauxRotation': {
//               'valeur': tauxRotationGlobal.toStringAsFixed(2),
//             },
//           },
//           'graphiques': {
//             'evolutionVentes': ventesDonnees['graphiques']['venteParJour'],
//             'repartitionStock': stockDonnees['graphiques']['stockParCategorie'],
//             'performance': ventesDonnees['graphiques']['topVendeurs'],
//           },
//           'alertes': {
//             'stockCritique': stockDonnees['totaux']
//                 ['nombreProduitsStockCritique'],
//             'stockNul': stockDonnees['totaux']['nombreProduitsStockNul'],
//             'produitsCritiques': stockDonnees['produits']
//                 .where((p) => p['estCritique'] == true)
//                 .take(5)
//                 .toList(),
//           },
//           'equipe': {
//             'nombreEmployes': utilisateurs.length,
//             'nombreVendeurs': vendeurs.length,
//             'vendeurs': vendeurs,
//           },
//         }
//       };

//       return tableauBord;
//     } catch (e, stackTrace) {
//       print('Erreur lors de la génération du tableau de bord: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Récupère les utilisateurs assignés à un magasin spécifique
//   Future<List<Map<String, dynamic>>> getEmployesMagasin(
//       String magasinId) async {
//     try {
//       // Récupérer tous les utilisateurs qui sont assignés à ce magasin
//       final QuerySnapshot snapshot = await _firestore
//           .collection('appsusers')
//           .where('magasinId', isEqualTo: magasinId)
//           .where('active', isEqualTo: true)
//           .get();

//       if (snapshot.docs.isEmpty) {
//         return [];
//       }

//       // Traiter les données des utilisateurs
//       List<Map<String, dynamic>> utilisateurs = [];

//       for (var doc in snapshot.docs) {
//         Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;

//         // Traiter les rôles et permissions (similaire à ProfilService::_processRoles)
//         Map<String, dynamic> roleInfo = _processRoles(userData['role']);

//         utilisateurs.add({
//           'id': doc.id,
//           'nom': userData['nom'] ?? 'Sans nom',
//           'telephone': userData['telephone'] ?? '',
//           'ville': userData['ville'] ?? '',
//           'photoUrl': userData['photoUrl'],
//           'role': roleInfo['mainRole'],
//           'permissions': roleInfo['permissions'],
//           'roleFlags': roleInfo['roleFlags'],
//           'isEmployee': userData['isEmployee'] ?? true,
//         });
//       }

//       // Trier par nom
//       utilisateurs.sort((a, b) => a['nom'].compareTo(b['nom']));

//       return utilisateurs;
//     } catch (e) {
//       print('Erreur lors de la récupération des employés du magasin: $e');
//       return [];
//     }
//   }

//   /// Récupère les vendeurs d'un magasin spécifique
//   Future<List<Map<String, dynamic>>> getVendeursMagasin(
//       String magasinId) async {
//     try {
//       // Réutiliser la fonction getEmployesMagasin et filtrer les vendeurs
//       List<Map<String, dynamic>> employes = await getEmployesMagasin(magasinId);

//       // Filtrer pour ne garder que les vendeurs (qui ont la permission canSell)
//       List<Map<String, dynamic>> vendeurs = employes
//           .where((employe) =>
//               employe['roleFlags'] != null &&
//               (employe['roleFlags']['canSell'] ?? false))
//           .toList();

//       return vendeurs;
//     } catch (e) {
//       print('Erreur lors de la récupération des vendeurs du magasin: $e');
//       return [];
//     }
//   }

//   /// Récupère les statistiques des transferts de produits pour un magasin
//   Future<Map<String, dynamic>> getReportingTransferts({
//     required String magasinId,
//     DateTime? dateDebut,
//     DateTime? dateFin,
//     bool entrants = true,
//     bool sortants = true,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       List<Map<String, dynamic>> transfertsEntrants = [];
//       List<Map<String, dynamic>> transfertsSortants = [];

//       // Récupérer les transferts entrants si demandé
//       if (entrants) {
//         QuerySnapshot transfertsEntrantsSnapshot = await _firestore
//             .collection('magasins')
//             .doc(magasinId)
//             .collection(
//                 'transferts_recus') // Utilisez la même collection que dans ServiceTransfert
//             .where('dateTransfert',
//                 isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
//             .where('dateTransfert',
//                 isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//             .orderBy('dateTransfert', descending: true)
//             .get();

//         for (var doc in transfertsEntrantsSnapshot.docs) {
//           Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
//           // Vérifiez si le transfert est annulé
//           if (data['annule'] != true) {
//             transfertsEntrants.add({...data, 'id': doc.id});
//           }
//         }
//       }

//       // Récupérer les transferts sortants si demandé
//       if (sortants) {
//         QuerySnapshot transfertsSortantsSnapshot = await _firestore
//             .collection('magasins')
//             .doc(magasinId)
//             .collection(
//                 'transferts_realises') // Utilisez la même collection que dans ServiceTransfert
//             .where('dateTransfert',
//                 isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
//             .where('dateTransfert',
//                 isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//             .orderBy('dateTransfert', descending: true)
//             .get();

//         for (var doc in transfertsSortantsSnapshot.docs) {
//           Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
//           // Vérifiez si le transfert est annulé
//           if (data['annule'] != true) {
//             transfertsSortants.add({...data, 'id': doc.id});
//           }
//         }
//       }
//       // Calculer les statistiques
//       int totalTransfertsEntrants = transfertsEntrants.length;
//       int totalTransfertsSortants = transfertsSortants.length;

//       // Compter par statut
//       Map<String, int> statutsEntrants = {};
//       Map<String, int> statutsSortants = {};

//       for (var transfert in transfertsEntrants) {
//         String statut = transfert['statut'] ?? 'inconnu';
//         statutsEntrants[statut] = (statutsEntrants[statut] ?? 0) + 1;
//       }

//       for (var transfert in transfertsSortants) {
//         String statut = transfert['statut'] ?? 'inconnu';
//         statutsSortants[statut] = (statutsSortants[statut] ?? 0) + 1;
//       }

//       // Regroupement des produits transférés
//       Map<String, Map<String, dynamic>> produitsEntrants = {};
//       Map<String, Map<String, dynamic>> produitsSortants = {};

//       for (var transfert in transfertsEntrants) {
//         List<dynamic> produits = transfert['produits'] ?? [];
//         for (var produit in produits) {
//           String produitId = produit['idProduit'] ?? '';
//           String produitNom = produit['nomProduit'] ?? 'Inconnu';
//           double quantite = produit['quantite'] != null
//               ? double.parse(produit['quantite'].toString())
//               : 0.0;

//           if (!produitsEntrants.containsKey(produitId)) {
//             produitsEntrants[produitId] = {
//               'id': produitId,
//               'nom': produitNom,
//               'quantiteTotale': 0.0,
//               'unite': produit['unite'] ?? '',
//               'transferts': []
//             };
//           }

//           produitsEntrants[produitId]?['quantiteTotale'] =
//               ((produitsEntrants[produitId]?['quantiteTotale'] as double?) ??
//                       0) +
//                   quantite;

//           produitsEntrants[produitId] ??= {
//             'id': produitId,
//             'nom': produitNom,
//             'quantiteTotale': 0.0,
//             'unite': produit['unite'] ?? '',
//             'transferts': []
//           };
//           produitsEntrants[produitId]!['transferts'].add({
//             'transfertId': transfert['id'],
//             'date': transfert['date'],
//             'quantite': quantite,
//             'magasinSource': transfert['magasinSource'],
//             'statut': transfert['statut'],
//           });
//         }
//       }

//       for (var transfert in transfertsSortants) {
//         List<dynamic> produits = transfert['produits'] ?? [];
//         for (var produit in produits) {
//           String produitId = produit['idProduit'] ?? '';
//           String produitNom = produit['nomProduit'] ?? 'Inconnu';
//           double quantite = produit['quantite'] != null
//               ? double.parse(produit['quantite'].toString())
//               : 0.0;

//           if (!produitsSortants.containsKey(produitId)) {
//             produitsSortants[produitId] = {
//               'id': produitId,
//               'nom': produitNom,
//               'quantiteTotale': 0.0,
//               'unite': produit['unite'] ?? '',
//               'transferts': []
//             };
//           }

//           produitsSortants[produitId]!['quantiteTotale'] =
//               (produitsSortants[produitId]!['quantiteTotale'] as double) +
//                   quantite;

//           produitsSortants[produitId]!['transferts'].add({
//             'transfertId': transfert['id'],
//             'date': transfert['date'],
//             'quantite': quantite,
//             'magasinDestinataire': transfert['magasinDestinataire'],
//             'statut': transfert['statut'],
//           });
//         }
//       }

//       // Transformer en listes pour faciliter l'utilisation
//       List<Map<String, dynamic>> produitsEntrantsList =
//           produitsEntrants.values.toList();
//       List<Map<String, dynamic>> produitsSortantsList =
//           produitsSortants.values.toList();

//       // Trier par quantité totale décroissante
//       produitsEntrantsList.sort((a, b) => (b['quantiteTotale'] as double)
//           .compareTo(a['quantiteTotale'] as double));
//       produitsSortantsList.sort((a, b) => (b['quantiteTotale'] as double)
//           .compareTo(a['quantiteTotale'] as double));

//       return {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//           },
//           'totaux': {
//             'entrants': totalTransfertsEntrants,
//             'sortants': totalTransfertsSortants,
//           },
//           'statuts': {
//             'entrants': statutsEntrants,
//             'sortants': statutsSortants,
//           },
//           'produits': {
//             'entrants': produitsEntrantsList,
//             'sortants': produitsSortantsList,
//           },
//           'transferts': {
//             'entrants': transfertsEntrants,
//             'sortants': transfertsSortants,
//           }
//         }
//       };
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération des données de transferts: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Traiter les rôles pour obtenir le rôle principal, les permissions et les drapeaux de rôle
//   /// Repris en partie de ProfilService::_processRoles
//   Map<String, dynamic> _processRoles(dynamic roles) {
//     // Par défaut, pas de permissions
//     Map<String, bool> roleFlags = {
//       // Rôles principaux
//       'isAdmin': false,
//       'isGerant': false,
//       'isInterne': false,
//       'isInterneSuper': false,
//       'isExterne': false,
//       'isVendeur': false,
//       'isControleur': false,

//       // Permissions spécifiques
//       'canSell': false,
//       'canManageStock': false,
//       'canManageTransfers': false,
//       'canManagePrices': false,
//       'canManageAdjustments': false,
//       'canManageProducts': false,
//       'canManageStores': false,
//       'canManageAccounts': false,
//     };

//     // Convertir les rôles en liste
//     List<String> rolesList = [];
//     if (roles is List) {
//       rolesList =
//           List<String>.from(roles.map((r) => r.toString().toLowerCase()));
//     } else if (roles is String) {
//       rolesList = [roles.toString().toLowerCase()];
//     }

//     // Première passe : définir les rôles spécifiques
//     for (var role in rolesList) {
//       switch (role.toLowerCase()) {
//         case 'admin':
//           roleFlags['isAdmin'] = true;
//           _enableAllPermissions(roleFlags);
//           break;

//         case 'controleur':
//         case 'contrôleur':
//         case 'contrôle':
//           roleFlags['isControleur'] = true;
//           roleFlags['canManageTransfers'] = true;
//           roleFlags['canManageAdjustments'] = true;
//           break;

//         case 'interne_super':
//           roleFlags['isInterneSuper'] = true;
//           roleFlags['canSell'] = true;
//           roleFlags['canManageStock'] = true;
//           roleFlags['canManageTransfers'] = true;
//           roleFlags['canManagePrices'] = true;
//           roleFlags['canManageAdjustments'] = true;
//           break;

//         case 'interne':
//           roleFlags['isInterne'] = true;
//           roleFlags['canSell'] = true;
//           roleFlags['canManageStock'] = true;
//           roleFlags['canManageTransfers'] = true;
//           break;

//         case 'externe':
//           roleFlags['isExterne'] = true;
//           roleFlags['canManageProducts'] = true;
//           roleFlags['canManageStores'] = true;
//           roleFlags['canManageAccounts'] = true;
//           break;

//         case 'peut vendre':
//           roleFlags['canSell'] = true;
//           roleFlags['isVendeur'] = true;
//           break;

//         case 'peut gérer les entrées en stock':
//           roleFlags['canManageStock'] = true;
//           break;

//         case 'peut gérer les transferts de produits':
//           roleFlags['canManageTransfers'] = true;
//           break;

//         case 'peut gérer les prix de ventes':
//           roleFlags['canManagePrices'] = true;
//           break;

//         case 'peut gérer les ajustements de stock':
//           roleFlags['canManageAdjustments'] = true;
//           break;

//         case 'peut gérer les produits':
//           roleFlags['canManageProducts'] = true;
//           break;

//         case 'peut gérer les magasins':
//           roleFlags['canManageStores'] = true;
//           break;

//         case 'peut gérer sous comptes':
//           roleFlags['canManageAccounts'] = true;
//           break;
//       }
//     }

//     // Identifier le rôle de Gérant
//     int internPermissionsCount = 0;
//     if (rolesList.contains('peut vendre')) internPermissionsCount++;
//     if (rolesList.contains('peut gérer les entrées en stock'))
//       internPermissionsCount++;
//     if (rolesList.contains('peut gérer les transferts de produits'))
//       internPermissionsCount++;

//     if (internPermissionsCount >= 2 &&
//         !roleFlags['isAdmin']! &&
//         !roleFlags['isControleur']!) {
//       roleFlags['isGerant'] = true;
//       roleFlags['canSell'] = true;
//       if (roleFlags['isVendeur']!) {
//         roleFlags['isVendeur'] = false;
//       }
//     }

//     // Vendeur simple
//     if (rolesList.contains('peut vendre') &&
//         internPermissionsCount == 1 &&
//         !roleFlags['isAdmin']! &&
//         !roleFlags['isControleur']! &&
//         !roleFlags['isGerant']!) {
//       roleFlags['isVendeur'] = true;
//       roleFlags['canSell'] = true;
//     }

//     // Déterminer le rôle principal
//     String mainRole = 'Utilisateur';
//     if (roleFlags['isAdmin'] == true) {
//       mainRole = 'Administrateur';
//     } else if (roleFlags['isControleur'] == true) {
//       mainRole = 'Contrôleur';
//     } else if (roleFlags['isGerant'] == true) {
//       mainRole = 'Gérant';
//     } else if (roleFlags['isInterneSuper'] == true) {
//       mainRole = 'Super Utilisateur Interne';
//     } else if (roleFlags['isExterne'] == true) {
//       mainRole = 'Administrateur Externe';
//     } else if (roleFlags['isVendeur'] == true) {
//       mainRole = 'Vendeur';
//     }

//     // Déterminer les permissions
//     List<String> permissions = [];
//     if (roleFlags['canSell'] == true) permissions.add('Peut vendre');
//     if (roleFlags['canManageStock'] == true)
//       permissions.add('Peut gérer les entrées en stock');
//     if (roleFlags['canManageTransfers'] == true)
//       permissions.add('Peut gérer les transferts de produits');
//     if (roleFlags['canManagePrices'] == true)
//       permissions.add('Peut gérer les prix de ventes');
//     if (roleFlags['canManageAdjustments'] == true)
//       permissions.add('Peut gérer les ajustements de stock');
//     if (roleFlags['canManageProducts'] == true)
//       permissions.add('Peut gérer les produits');
//     if (roleFlags['canManageStores'] == true)
//       permissions.add('Peut gérer les magasins');
//     if (roleFlags['canManageAccounts'] == true)
//       permissions.add('Peut gérer sous comptes');

//     if (roleFlags['isAdmin'] == true) {
//       permissions = ['Toutes les permissions'];
//     }

//     return {
//       'mainRole': mainRole,
//       'permissions': permissions,
//       'roleFlags': roleFlags
//     };
//   }

//   // Activer toutes les permissions
//   void _enableAllPermissions(Map<String, bool> flags) {
//     flags.forEach((key, value) {
//       flags[key] = true;
//     });
//   }

//   /// Récupère les performances des vendeurs pour un magasin
//   Future<Map<String, dynamic>> getPerformancesVendeurs({
//     required String magasinId,
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer les ventes de la période
//       QuerySnapshot venteSnapshot = await _firestore
//           .collection('magasins')
//           .doc(magasinId)
//           .collection('ventes')
//           .where('date',
//               isGreaterThanOrEqualTo: Timestamp.fromDate(debutPeriode))
//           .where('date', isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//           .where('annule', isEqualTo: false)
//           .orderBy('date', descending: true)
//           .get();

//       // Récupérer la liste des vendeurs du magasin
//       List<Map<String, dynamic>> vendeurs = await getVendeursMagasin(magasinId);
//       Map<String, Map<String, dynamic>> vendeursMap = {};

//       // Initialiser les données pour chaque vendeur
//       for (var vendeur in vendeurs) {
//         vendeursMap[vendeur['id']] = {
//           'id': vendeur['id'],
//           'nom': vendeur['nom'],
//           'role': vendeur['role'],
//           'photoUrl': vendeur['photoUrl'],
//           'nombreVentes': 0,
//           'montantTotal': 0,
//           'panierMoyen': 0,
//           'ventesParJour': {},
//           'nombreClients': 0, // Estimation basée sur les ventes
//           'produitsPlusVendus': <String, num>{},
//           'detailsVentes': [],
//         };

//         // Initialiser les ventes par jour
//         for (int i = 0;
//             i < finPeriode.difference(debutPeriode).inDays + 1;
//             i++) {
//           DateTime jour = debutPeriode.add(Duration(days: i));
//           String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
//           vendeursMap[vendeur['id']]!['ventesParJour'][jourFormate] = 0;
//         }
//       }

//       // Traiter les ventes
//       for (var doc in venteSnapshot.docs) {
//         Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
//         String vendeurId = data['idVendeur'] ?? '';

//         // Ignorer si le vendeur n'est pas dans notre liste (peut-être un ex-employé)
//         if (vendeurId.isEmpty || !vendeursMap.containsKey(vendeurId)) continue;

//         // Mettre à jour les statistiques du vendeur
//         vendeursMap[vendeurId]!['nombreVentes'] =
//             (vendeursMap[vendeurId]!['nombreVentes'] as int) + 1;
//         vendeursMap[vendeurId]!['montantTotal'] =
//             (vendeursMap[vendeurId]!['montantTotal'] as num) +
//                 (data['totalVente'] ?? 0);

//         // Mettre à jour les ventes par jour
//         Timestamp dateVente = data['date'];
//         String jourVente = DateFormat('yyyy-MM-dd').format(dateVente.toDate());
//         vendeursMap[vendeurId]!['ventesParJour'][jourVente] =
//             (vendeursMap[vendeurId]!['ventesParJour'][jourVente] ?? 0) +
//                 (data['totalVente'] ?? 0);

//         // Mettre à jour les produits vendus
//         List<dynamic> produits = data['produits'] ?? [];
//         for (var produit in produits) {
//           String produitNom = produit['nomProduit'] ?? 'Inconnu';
//           num montant = produit['prixTotalProduit'] ?? 0;
//           vendeursMap[vendeurId]!['produitsPlusVendus'][produitNom] =
//               (vendeursMap[vendeurId]!['produitsPlusVendus'][produitNom] ?? 0) +
//                   montant;
//         }

//         // Ajouter aux détails des ventes
//         vendeursMap[vendeurId]!['detailsVentes'].add({
//           'id': doc.id,
//           'date': dateVente.toDate(),
//           'montant': data['totalVente'] ?? 0,
//           'nombreProduits': (data['produits'] ?? []).length,
//         });
//       }

//       // Finaliser les calculs et formater les données
//       List<Map<String, dynamic>> performancesVendeurs = [];

//       for (var vendeurEntry in vendeursMap.entries) {
//         Map<String, dynamic> vendeur = vendeurEntry.value;

//         // Calculer le panier moyen
//         if (vendeur['nombreVentes'] > 0) {
//           vendeur['panierMoyen'] = (vendeur['montantTotal'] as num) /
//               (vendeur['nombreVentes'] as int);
//         }

//         // Formater les ventes par jour pour graphique
//         List<Map<String, dynamic>> ventesParJourGraph = [];
//         (vendeur['ventesParJour'] as Map<String, dynamic>)
//             .forEach((jour, montant) {
//           ventesParJourGraph.add({
//             'date': jour,
//             'montant': montant,
//           });
//         });

//         // Trier par date
//         ventesParJourGraph.sort((a, b) => a['date'].compareTo(b['date']));

//         // Transformer les produits les plus vendus en liste triée
//         List<Map<String, dynamic>> produitsPlusVendus = [];
//         (vendeur['produitsPlusVendus'] as Map<String, num>)
//             .forEach((produit, montant) {
//           produitsPlusVendus.add({
//             'produit': produit,
//             'montant': montant,
//           });
//         });

//         // Trier par montant décroissant
//         produitsPlusVendus.sort(
//             (a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

//         // Remplacer les données originales par les versions formatées
//         vendeur['ventesParJour'] = ventesParJourGraph;
//         vendeur['produitsPlusVendus'] =
//             produitsPlusVendus.take(5).toList(); // Top 5 seulement

//         performancesVendeurs.add(vendeur);
//       }

//       // Trier les vendeurs par montant total de ventes (décroissant)
//       performancesVendeurs.sort((a, b) =>
//           (b['montantTotal'] as num).compareTo(a['montantTotal'] as num));

//       return {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//           },
//           'vendeurs': performancesVendeurs,
//         }
//       };
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération des performances des vendeurs: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Récupère les ajustements de stock pour un magasin sur une période donnée
//   Future<Map<String, dynamic>> getReportingAjustements({
//     required String magasinId,
//     DateTime? dateDebut,
//     DateTime? dateFin,
//     String? produitId,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer tous les bons d'entrée qui peuvent contenir des ajustements
//       QuerySnapshot bonsSnapshot = await _firestore
//           .collection('magasins')
//           .doc(magasinId)
//           .collection('entrees_stock')
//           .where('dateCreation',
//               isLessThanOrEqualTo: Timestamp.fromDate(finPeriode))
//           .get();

//       List<Map<String, dynamic>> ajustements = [];
//       Map<String, List<Map<String, dynamic>>> ajustementsParProduit = {};
//       Map<String, num> totalAjustementParMotif = {};

//       // Parcourir tous les bons pour récupérer leurs ajustements
//       for (var bonDoc in bonsSnapshot.docs) {
//         String bonId = bonDoc.id;
//         Map<String, dynamic> bonData = bonDoc.data() as Map<String, dynamic>;

//         // Récupérer les traces d'ajustements pour ce bon
//         DocumentSnapshot tracesSnapshot = await _firestore
//             .collection('magasins')
//             .doc(magasinId)
//             .collection('entrees_stock')
//             .doc(bonId)
//             .collection('traces_ajustements')
//             .doc('historique')
//             .get();

//         if (tracesSnapshot.exists) {
//           Map<String, dynamic> tracesData =
//               tracesSnapshot.data() as Map<String, dynamic>;

//           if (tracesData.containsKey('ajustements')) {
//             List<dynamic> ajustementsList = tracesData['ajustements'];

//             for (var ajustement in ajustementsList) {
//               // Vérifier si l'ajustement est dans la période
//               if (ajustement['dateAjustement'] is Timestamp) {
//                 Timestamp dateAjustement = ajustement['dateAjustement'];
//                 DateTime dateAjustementDt = dateAjustement.toDate();

//                 if (dateAjustementDt.isAfter(debutPeriode) &&
//                     dateAjustementDt
//                         .isBefore(finPeriode.add(Duration(days: 1)))) {
//                   // Si un produitId spécifique est demandé, filtrer
//                   String ajustementProduitId = ajustement['produitId'] ?? '';
//                   if (produitId != null &&
//                       produitId.isNotEmpty &&
//                       ajustementProduitId != produitId) {
//                     continue;
//                   }

//                   // Ajouter l'ajustement à la liste principale
//                   Map<String, dynamic> ajustementData = {
//                     'produitId': ajustementProduitId,
//                     'nomProduit': ajustement['nomProduit'] ?? 'Inconnu',
//                     'unite': ajustement['unite'] ?? '',
//                     'quantiteAvant': ajustement['quantiteAvant'] ?? 0,
//                     'quantiteApres': ajustement['quantiteApres'] ?? 0,
//                     'difference': ajustement['difference'] ?? 0,
//                     'typeAjustement': ajustement['typeAjustement'] ?? 'inconnu',
//                     'motif': ajustement['motif'] ?? '',
//                     'userId': ajustement['userId'] ?? '',
//                     'date': dateAjustementDt,
//                     'bonId': bonId,
//                     'bonReference': bonData['numBon'] ?? '',
//                   };

//                   ajustements.add(ajustementData);

//                   // Ajouter aux ajustements par produit
//                   if (!ajustementsParProduit.containsKey(ajustementProduitId)) {
//                     ajustementsParProduit[ajustementProduitId] = [];
//                   }
//                   ajustementsParProduit.putIfAbsent(
//                       ajustementProduitId, () => []);
//                   ajustementsParProduit[ajustementProduitId]!
//                       .add(ajustementData);

//                   // Compter par motif
//                   String motif = ajustement['motif'] ?? 'Non spécifié';
//                   totalAjustementParMotif[motif] =
//                       (totalAjustementParMotif[motif] ?? 0) + 1;
//                 }
//               }
//             }
//           }
//         }
//       }

//       // Trier les ajustements par date (du plus récent au plus ancien)
//       ajustements.sort(
//           (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

//       // Préparer des résumés par produit
//       List<Map<String, dynamic>> resumeParProduit = [];

//       ajustementsParProduit.forEach((produitId, ajustementsList) {
//         // Calculer les totaux pour ce produit
//         num totalAugmentation = 0;
//         num totalDiminution = 0;

//         for (var ajustement in ajustementsList) {
//           num difference = ajustement['difference'] ?? 0;
//           if (difference > 0) {
//             totalAugmentation += difference;
//           } else {
//             totalDiminution += difference.abs();
//           }
//         }

//         // Ajouter au résumé
//         if (ajustementsList.isNotEmpty) {
//           resumeParProduit.add({
//             'produitId': produitId,
//             'nomProduit': ajustementsList.first['nomProduit'] ?? 'Inconnu',
//             'unite': ajustementsList.first['unite'] ?? '',
//             'nombreAjustements': ajustementsList.length,
//             'totalAugmentation': totalAugmentation,
//             'totalDiminution': totalDiminution,
//             'bilan': totalAugmentation - totalDiminution,
//           });
//         }
//       });

//       // Trier par nombre d'ajustements décroissant
//       resumeParProduit.sort((a, b) => (b['nombreAjustements'] as int)
//           .compareTo(a['nombreAjustements'] as int));

//       // Formater les motifs pour graphique
//       List<Map<String, dynamic>> motifsGraph = [];
//       totalAjustementParMotif.forEach((motif, nombre) {
//         motifsGraph.add({
//           'motif': motif,
//           'nombre': nombre,
//         });
//       });

//       // Trier par nombre décroissant
//       motifsGraph
//           .sort((a, b) => (b['nombre'] as num).compareTo(a['nombre'] as num));

//       return {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//           },
//           'totaux': {
//             'nombreAjustements': ajustements.length,
//           },
//           'produits': resumeParProduit,
//           'motifs': motifsGraph,
//           'ajustements': ajustements,
//         }
//       };
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération des ajustements: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Récupère des indicateurs de performance clés (KPI) pour un magasin
//   Future<Map<String, dynamic>> getKPI({
//     required String magasinId,
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Période précédente de même durée pour les comparaisons
//       int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;
//       DateTime debutPeriodePrecedente =
//           debutPeriode.subtract(Duration(days: nombreJours));
//       DateTime finPeriodePrecedente = debutPeriode.subtract(Duration(days: 1));

//       // Récupérer les données de ventes de la période actuelle
//       Map<String, dynamic> donneesVentes = await getReportingVentes(
//         magasinId: magasinId,
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       // Récupérer les données de stock
//       Map<String, dynamic> donneesStock = await getReportingStock(
//         magasinId: magasinId,
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       // Récupérer les données de ventes de la période précédente pour comparaison
//       Map<String, dynamic> donneesVentesPrecedentes = await getReportingVentes(
//         magasinId: magasinId,
//         dateDebut: debutPeriodePrecedente,
//         dateFin: finPeriodePrecedente,
//       );

//       // Extraire les indicateurs de base
//       Map<String, dynamic> ventesDonnees = donneesVentes['success']
//           ? donneesVentes['donnees']
//           : _creerDonneesVentesVides(debutPeriode, finPeriode);

//       Map<String, dynamic> stockDonnees = donneesStock['success']
//           ? donneesStock['donnees']
//           : _creerDonneesStockVides(debutPeriode, finPeriode);

//       Map<String, dynamic> ventesPrecedentesDonnees =
//           donneesVentesPrecedentes['success']
//               ? donneesVentesPrecedentes['donnees']
//               : _creerDonneesVentesVides(
//                   debutPeriodePrecedente, finPeriodePrecedente);

//       // Extraire les valeurs clés
//       num totalVentes = ventesDonnees['totaux']['montant'] ?? 0;
//       num nombreVentes = ventesDonnees['totaux']['nombreVentes'] ?? 0;
//       num panierMoyen = ventesDonnees['totaux']['moyenneMontantParVente'] ?? 0;
//       num ventesQuotidiennes =
//           ventesDonnees['totaux']['moyenneVentesParJour'] ?? 0;

//       num totalVentesPrecedentes =
//           ventesPrecedentesDonnees['totaux']['montant'] ?? 0;
//       num nombreVentesPrecedentes =
//           ventesPrecedentesDonnees['totaux']['nombreVentes'] ?? 0;
//       num panierMoyenPrecedent =
//           ventesPrecedentesDonnees['totaux']['moyenneMontantParVente'] ?? 0;

//       num valeurStock = stockDonnees['totaux']['valeurTotaleStock'] ?? 0;
//       num stockCritiquePourcentage =
//           stockDonnees['totaux']['nombreProduitsStockCritique'] > 0 &&
//                   stockDonnees['totaux']['nombreProduits'] > 0
//               ? (stockDonnees['totaux']['nombreProduitsStockCritique'] /
//                   stockDonnees['totaux']['nombreProduits'] *
//                   100)
//               : 0;

//       // Calculer les tendances
//       num tendanceCA = totalVentesPrecedentes > 0
//           ? ((totalVentes - totalVentesPrecedentes) /
//               totalVentesPrecedentes *
//               100)
//           : (totalVentes > 0 ? 100 : 0);

//       num tendanceVentes = nombreVentesPrecedentes > 0
//           ? ((nombreVentes - nombreVentesPrecedentes) /
//               nombreVentesPrecedentes *
//               100)
//           : (nombreVentes > 0 ? 100 : 0);

//       num tendancePanier = panierMoyenPrecedent > 0
//           ? ((panierMoyen - panierMoyenPrecedent) / panierMoyenPrecedent * 100)
//           : (panierMoyen > 0 ? 100 : 0);

//       // Calculer d'autres KPI
//       num tauxRotation = valeurStock > 0 ? totalVentes / valeurStock : 0;

//       num stockMoyen = 0;
//       if (stockDonnees['produits'] != null &&
//           (stockDonnees['produits'] as List).isNotEmpty) {
//         num totalStock = 0;
//         for (var produit in stockDonnees['produits']) {
//           totalStock += (produit['stockActuel'] ?? 0);
//         }
//         stockMoyen = totalStock / (stockDonnees['produits'] as List).length;
//       }

//       return {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//             'nombreJours': nombreJours,
//           },
//           'ventes': {
//             'chiffreAffaires': {
//               'valeur': totalVentes,
//               'tendance': tendanceCA.toStringAsFixed(1) + '%',
//               'tendancePositive': tendanceCA >= 0,
//             },
//             'nombreVentes': {
//               'valeur': nombreVentes,
//               'tendance': tendanceVentes.toStringAsFixed(1) + '%',
//               'tendancePositive': tendanceVentes >= 0,
//             },
//             'panierMoyen': {
//               'valeur': panierMoyen,
//               'tendance': tendancePanier.toStringAsFixed(1) + '%',
//               'tendancePositive': tendancePanier >= 0,
//             },
//             'ventesQuotidiennes': {
//               'valeur': ventesQuotidiennes,
//               'tendance': '0%', // Calculer si nécessaire
//               'tendancePositive': true,
//             },
//           },
//           'stock': {
//             'valeurTotale': {
//               'valeur': valeurStock,
//             },
//             'stockMoyen': {
//               'valeur': stockMoyen,
//             },
//             'tauxRotation': {
//               'valeur': tauxRotation.toStringAsFixed(2),
//             },
//             'stockCritique': {
//               'pourcentage': stockCritiquePourcentage.toStringAsFixed(1) + '%',
//               'nombreProduits':
//                   stockDonnees['totaux']['nombreProduitsStockCritique'] ?? 0,
//             },
//             'stockNul': {
//               'nombreProduits':
//                   stockDonnees['totaux']['nombreProduitsStockNul'] ?? 0,
//             },
//           },
//         }
//       };
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération des KPI: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }
// }
