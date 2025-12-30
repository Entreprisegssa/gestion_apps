import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_produit_magasin.dart';
import 'package:intl/intl.dart';

/// Service simplifié pour gérer les données des rapports pour les gérants de magasin
class ServiceReportingSimplifie {
  // Singleton pattern
  static final ServiceReportingSimplifie _instance =
      ServiceReportingSimplifie._internal();
  factory ServiceReportingSimplifie() => _instance;
  ServiceReportingSimplifie._internal();

  // Instance de FirebaseFirestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Gestionnaires associés
  final GestionnaireProduitsMagasin _gestionnaireProduits =
      GestionnaireProduitsMagasin();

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
    } catch (e) {
      print('Erreur lors de la récupération des données de ventes: $e');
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
      },
      'graphiques': {
        'venteParJour': venteParJourVide,
        'topProduits': [],
        'topVendeurs': [],
      },
      'detailsVentes': [],
    };
  }

  /// Récupère les données des stocks pour une période spécifique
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

      // Structures pour stocker les données
      List<Map<String, dynamic>> produitsData = [];
      num valeurTotaleStock = 0;
      int nombreProduitsStockCritique = 0;
      int nombreProduitsStockNul = 0;

      // Maintenant, préparer les données pour chaque produit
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
    } catch (e) {
      print('Erreur lors de la récupération des données de stock: $e');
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

      // Période précédente de même durée pour les comparaisons
      int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;
      DateTime debutPeriodePrecedente =
          debutPeriode.subtract(Duration(days: nombreJours));
      DateTime finPeriodePrecedente = debutPeriode.subtract(Duration(days: 1));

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

      // Récupérer les données de ventes de la période précédente
      Map<String, dynamic> donneesVentesPrecedentes = await getReportingVentes(
        magasinId: magasinId,
        dateDebut: debutPeriodePrecedente,
        dateFin: finPeriodePrecedente,
      );

      // Extraire les données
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
      num valeurStock = stockDonnees['totaux']['valeurTotaleStock'] ?? 0;
      num totalVentesPrecedentes =
          ventesPrecedentesDonnees['totaux']['montant'] ?? 0;

      // Calculer les tendances
      num tendanceVentes = totalVentesPrecedentes > 0
          ? ((totalVentes - totalVentesPrecedentes) /
              totalVentesPrecedentes *
              100)
          : (totalVentes > 0 ? 100 : 0);

      // Calculer d'autres KPI
      num moyenneVentesParJour =
          ventesDonnees['totaux']['moyenneVentesParJour'] ?? 0;
      num moyenneMontantParVente =
          ventesDonnees['totaux']['moyenneMontantParVente'] ?? 0;
      num tauxRotationGlobal = valeurStock > 0 ? totalVentes / valeurStock : 0;

      // Préparer les données pour le tableau de bord
      Map<String, dynamic> tableauBord = {
        'success': true,
        'donnees': {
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
              'valeur': moyenneMontantParVente,
              'tendance': ventesPrecedentesDonnees['totaux']
                          ['moyenneMontantParVente'] >
                      0
                  ? (((moyenneMontantParVente -
                                  ventesPrecedentesDonnees['totaux']
                                      ['moyenneMontantParVente']) /
                              ventesPrecedentesDonnees['totaux']
                                  ['moyenneMontantParVente'] *
                              100))
                          .toStringAsFixed(1) +
                      '%'
                  : '0%',
              'tendancePositive': moyenneMontantParVente >=
                  (ventesPrecedentesDonnees['totaux']
                          ['moyenneMontantParVente'] ??
                      0),
            },
            'valorisationStock': {
              'valeur': valeurStock,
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
        }
      };

      return tableauBord;
    } catch (e) {
      print('Erreur lors de la génération du tableau de bord: $e');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère les vendeurs d'un magasin spécifique
  Future<List<Map<String, dynamic>>> getVendeursMagasin(
      String magasinId) async {
    try {
      // Récupérer tous les utilisateurs qui sont vendeurs dans ce magasin
      final QuerySnapshot snapshot = await _firestore
          .collection('appsusers')
          .where('magasinId', isEqualTo: magasinId)
          .where('active', isEqualTo: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return [];
      }

      // Traiter les données des utilisateurs
      List<Map<String, dynamic>> vendeurs = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;

        // Vérifier si l'utilisateur est un vendeur
        List<dynamic> roles =
            userData['role'] is List ? userData['role'] : [userData['role']];
        bool isVendeur = roles.contains('peut vendre');

        if (isVendeur) {
          vendeurs.add({
            'id': doc.id,
            'nom': userData['nom'] ?? 'Sans nom',
            'telephone': userData['telephone'] ?? '',
            'photoUrl': userData['photoUrl'],
            'role': 'Vendeur',
          });
        }
      }

      // Trier par nom
      vendeurs.sort((a, b) => a['nom'].compareTo(b['nom']));

      return vendeurs;
    } catch (e) {
      print('Erreur lors de la récupération des vendeurs du magasin: $e');
      return [];
    }
  }
}
