import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/reporting_magasin_data/service_rapport_magasin.dart';
import 'package:intl/intl.dart';

/// Service optimisé pour générer une synthèse globale des activités de l'entreprise à travers tous les magasins
class ServiceSyntheseEntreprise {
  // Singleton pattern
  static final ServiceSyntheseEntreprise _instance =
      ServiceSyntheseEntreprise._internal();
  factory ServiceSyntheseEntreprise() => _instance;
  ServiceSyntheseEntreprise._internal();

  // Instance de FirebaseFirestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Service de reporting pour chaque magasin individuel
    final ServiceReporting _serviceReporting = ServiceReporting();

  // Cache pour les magasins actifs
  List<Map<String, dynamic>>? _cachedMagasins;
  DateTime? _cachedMagasinsTimestamp;
  static const Duration _cacheDuration =
      Duration(minutes: 15); // Durée de validité du cache

  /// Récupère tous les magasins actifs de l'entreprise avec mise en cache
  Future<List<Map<String, dynamic>>> getAllMagasins() async {
    // Vérifier si le cache est valide
    if (_cachedMagasins != null && _cachedMagasinsTimestamp != null) {
      final cacheDifference =
          DateTime.now().difference(_cachedMagasinsTimestamp!);
      if (cacheDifference < _cacheDuration) {
        return _cachedMagasins!;
      }
    }

    try {
      QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .where('actif', isEqualTo: true)
          .get();

      _cachedMagasins = snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'nom': data['nom'] ?? 'Magasin sans nom',
        };
      }).toList();

      _cachedMagasinsTimestamp = DateTime.now();
      return _cachedMagasins!;
    } catch (e) {
      print('Erreur lors de la récupération des magasins: $e');
      // Si on a un cache, on le retourne malgré l'erreur
      if (_cachedMagasins != null) {
        return _cachedMagasins!;
      }
      return [];
    }
  }

  /// Récupère les performances des magasins et les compare
  Future<Map<String, dynamic>> getPerformancesMagasins({
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer tous les magasins actifs
      List<Map<String, dynamic>> magasins = await getAllMagasins();

      if (magasins.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun magasin actif trouvé',
        };
      }

      // OPTIMISATION: Lancer les requêtes en parallèle
      final futures = await Future.wait([
      getSyntheseVentesGlobale(dateDebut: debutPeriode, dateFin: finPeriode),
      getSyntheseStockGlobale(dateDebut: debutPeriode, dateFin: finPeriode)
    ]);
    
    final syntheseVentes = futures[0] as Map<String, dynamic>;
    final syntheseStock = futures[1] as Map<String, dynamic>;

      // Vérifier si les synthèses ont été récupérées avec succès
      if (syntheseVentes['success'] != true ||
          syntheseStock['success'] != true) {
        return {
          'success': false,
          'message': 'Erreur lors de la récupération des données de base',
        };
      }

      // Extraire les données
      Map<String, dynamic> ventesDonnees = syntheseVentes['donnees'];
      Map<String, dynamic> stockDonnees = syntheseStock['donnees'];

      // Calcul des totaux pour référence
      num totalVentesGlobal = ventesDonnees['totaux']['montant'] ?? 0;
      num valeurStockGlobal = stockDonnees['totaux']['valeurTotaleStock'] ?? 0;

      // Structures pour stocker les données agrégées
      List<Map<String, dynamic>> performancesMagasins = [];
      List<Map<String, dynamic>> evolutionVentesParMagasin = [];

      // OPTIMISATION: Lancer les requêtes pour tous les magasins en parallèle
       List<Future<Map<String, dynamic>>> kpiFutures = 
        magasins.map((magasin) => _serviceReporting.getKPI(
          magasinId: magasin['id'],
          dateDebut: debutPeriode,
          dateFin: finPeriode,
        )).toList();
    
    List<Map<String, dynamic>> kpiResultats = await Future.wait(kpiFutures);

      // Lancer les requêtes pour l'évolution des ventes en parallèle
       List<Future<Map<String, dynamic>>> ventesEvolutionFutures = 
        magasins.map((magasin) => _serviceReporting.getReportingVentes(
          magasinId: magasin['id'],
          dateDebut: debutPeriode,
          dateFin: finPeriode,
        )).toList();
    
    List<Map<String, dynamic>> ventesEvolutionResultats = 
        await Future.wait(ventesEvolutionFutures);

      // Calculer les performances pour chaque magasin
      for (int i = 0; i < magasins.length; i++) {
        var magasin = magasins[i];
        String magasinId = magasin['id'];
        String magasinNom = magasin['nom'];

        // KPI pour ce magasin
        var kpiMagasin = kpiResultats[i];

        // Données d'évolution des ventes
        var reportingVentes = ventesEvolutionResultats[i];

        // Données de ventes pour ce magasin
        Map<String, dynamic>? detailsVentes = ventesDonnees['detailsParMagasin']
            ?.firstWhere((details) => details['magasinId'] == magasinId,
                orElse: () => {'montantTotal': 0, 'nombreVentes': 0});

        // Données de stock pour ce magasin
        Map<String, dynamic>? detailsStock = stockDonnees['detailsParMagasin']
            ?.firstWhere((details) => details['magasinId'] == magasinId,
                orElse: () => {'valeurStock': 0, 'nombreProduits': 0});

        // Si les KPI ont été récupérés avec succès
        if (kpiMagasin['success'] == true && kpiMagasin['donnees'] != null) {
          Map<String, dynamic> donnees = kpiMagasin['donnees'];

          // Calcul du pourcentage de contribution aux ventes globales
          num montantVentes = detailsVentes?['montantTotal'] ?? 0;
          num pourcentageVentes = totalVentesGlobal > 0
              ? (montantVentes / totalVentesGlobal * 100)
              : 0;

          // Calcul du pourcentage de contribution au stock global
          num valeurStock = detailsStock?['valeurStock'] ?? 0;
          num pourcentageStock = valeurStockGlobal > 0
              ? (valeurStock / valeurStockGlobal * 100)
              : 0;

          // Récupérer les données de performance du magasin
          performancesMagasins.add({
            'magasinId': magasinId,
            'magasinNom': magasinNom,
            'ville': magasin['ville'] ?? '',
            'ventes': {
              'montantTotal': montantVentes,
              'pourcentage': pourcentageVentes.toStringAsFixed(1) + '%',
              'nombreVentes': detailsVentes?['nombreVentes'] ?? 0,
              'ventesQuotidiennes':
                  donnees['ventes']?['ventesQuotidiennes']?['valeur'] ?? 0,
              'panierMoyen': donnees['ventes']?['panierMoyen']?['valeur'] ?? 0,
              'tendance':
                  donnees['ventes']?['chiffreAffaires']?['tendance'] ?? '0%',
              'tendancePositive': donnees['ventes']?['chiffreAffaires']
                      ?['tendancePositive'] ??
                  false,
            },
            'stock': {
              'valeur': valeurStock,
              'pourcentage': pourcentageStock.toStringAsFixed(1) + '%',
              'tauxRotation':
                  donnees['stock']?['tauxRotation']?['valeur'] ?? '0',
              'pourcentageCritique':
                  donnees['stock']?['stockCritique']?['pourcentage'] ?? '0%',
              'nombreProduits': detailsStock?['nombreProduits'] ?? 0,
            },
          });

          // Ajouter l'évolution des ventes
          if (reportingVentes['success'] == true &&
              reportingVentes['donnees']?['graphiques']?['venteParJour'] !=
                  null) {
            List<dynamic> ventesJournalieres =
                reportingVentes['donnees']['graphiques']['venteParJour'];

            // Ajouter le nom du magasin à chaque point de données
            List<Map<String, dynamic>> ventesMagasin =
                ventesJournalieres.map((vente) {
              return {
                'magasinId': magasinId,
                'magasinNom': magasinNom,
                'date': vente['date'],
                'montant': vente['montant'],
              };
            }).toList();

            evolutionVentesParMagasin.addAll(ventesMagasin);
          }
        }
      }

      // Trier les magasins par ventes décroissantes
      performancesMagasins.sort((a, b) => (b['ventes']['montantTotal'] as num)
          .compareTo(a['ventes']['montantTotal'] as num));

      return {
        'success': true,
        'donnees': {
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
          },
          'performances': performancesMagasins,
          'evolutionVentes': evolutionVentesParMagasin,
        }
      };
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des performances des magasins: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère une synthèse globale des ventes pour tous les magasins
  Future<Map<String, dynamic>> getSyntheseVentesGlobale({
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer tous les magasins actifs
      List<Map<String, dynamic>> magasins = await getAllMagasins();

      if (magasins.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun magasin actif trouvé',
        };
      }

      // Structures pour stocker les données agrégées
      Map<String, num> venteParJour = {};
      Map<String, num> ventesParProduit = {};
      Map<String, num> ventesParMagasin = {};
      Map<String, num> ventesParVendeur = {};
      List<Map<String, dynamic>> detailsVentesParMagasin = [];

      // Variables pour calculer les totaux
      num totalVentes = 0;
      num totalProduits = 0;
      int nombreVentes = 0;
      num montantMaxJour = 0;
      num montantMinJour = double.infinity;

      // Calculer le nombre de jours dans la période
      int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;

      // Initialiser les données par jour avec des 0 pour tous les jours de la période
      for (int i = 0; i < nombreJours; i++) {
        DateTime jour = debutPeriode.add(Duration(days: i));
        String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
        venteParJour[jourFormate] = 0;
      }

      // OPTIMISATION: Lancer les requêtes pour tous les magasins en parallèle
      List<Future<Map<String, dynamic>>> futures = magasins
          .map((magasin) => _serviceReporting.getReportingVentes(
                magasinId: magasin['id'],
                dateDebut: debutPeriode,
                dateFin: finPeriode,
              ))
          .toList();

      List<Map<String, dynamic>> resultats = await Future.wait(futures);

      // Traiter les résultats pour chaque magasin
      for (int i = 0; i < magasins.length; i++) {
        var magasin = magasins[i];
        var donneesVentes = resultats[i];

        if (donneesVentes['success'] == true &&
            donneesVentes['donnees'] != null) {
          Map<String, dynamic> donnees = donneesVentes['donnees'];

          // Ajouter aux totaux
          totalVentes += donnees['totaux']['montant'] ?? 0;
          totalProduits += donnees['totaux']['nombreProduits'] ?? 0;
          nombreVentes += (donnees['totaux']['nombreVentes'] ?? 0) as int;

          // Ajouter aux ventes par magasin
          ventesParMagasin[magasin['nom']] = donnees['totaux']['montant'] ?? 0;

          // Ajouter aux détails par magasin
          detailsVentesParMagasin.add({
            'magasinId': magasin['id'],
            'magasinNom': magasin['nom'],
            'montantTotal': donnees['totaux']['montant'] ?? 0,
            'nombreVentes': donnees['totaux']['nombreVentes'] ?? 0,
            'nombreProduits': donnees['totaux']['nombreProduits'] ?? 0,
            'moyenneVentesQuotidienne':
                donnees['totaux']['moyenneVentesParJour'] ?? 0,
            'panierMoyen': donnees['totaux']['moyenneMontantParVente'] ?? 0,
          });

          // Agréger les ventes par jour
          if (donnees['graphiques'] != null &&
              donnees['graphiques']['venteParJour'] != null) {
            List<dynamic> ventesJournalieres =
                donnees['graphiques']['venteParJour'];
            for (var vente in ventesJournalieres) {
              String date = vente['date'] ?? '';
              num montant = vente['montant'] ?? 0;
              if (date.isNotEmpty && venteParJour.containsKey(date)) {
                venteParJour[date] = (venteParJour[date] ?? 0) + montant;
              }
            }
          }

          // Agréger les ventes par produit
          if (donnees['graphiques'] != null &&
              donnees['graphiques']['topProduits'] != null) {
            List<dynamic> produits = donnees['graphiques']['topProduits'];
            for (var produit in produits) {
              String nom = produit['nom'] ?? 'Inconnu';
              String id = produit['id'] ?? '';
              String produitKey = '$id:$nom';
              num montant = produit['montant'] ?? 0;
              ventesParProduit[produitKey] =
                  (ventesParProduit[produitKey] ?? 0) + montant;
            }
          }

          // Agréger les ventes par vendeur
          if (donnees['graphiques'] != null &&
              donnees['graphiques']['topVendeurs'] != null) {
            List<dynamic> vendeurs = donnees['graphiques']['topVendeurs'];
            for (var vendeur in vendeurs) {
              String nom = vendeur['nom'] ?? 'Inconnu';
              String id = vendeur['id'] ?? '';
              String magasinPrefix = '${magasin['nom']}: ';
              String vendeurKey = '$id:$magasinPrefix$nom';
              num montant = vendeur['montant'] ?? 0;
              ventesParVendeur[vendeurKey] =
                  (ventesParVendeur[vendeurKey] ?? 0) + montant;
            }
          }
        }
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
        String id = keyParts[0];
        String nom = keyParts.length > 1
            ? entry.key.substring(id.length + 1)
            : 'Inconnu';
        return {
          'id': id,
          'nom': nom,
          'montant': entry.value,
          'pourcentage': totalVentes > 0
              ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par montant décroissant
      topVendeurs
          .sort((a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

      // Préparer les données des ventes par magasin pour graphique
      List<Map<String, dynamic>> ventesParMagasinGraph =
          ventesParMagasin.entries.map((entry) {
        return {
          'magasin': entry.key,
          'montant': entry.value,
          'pourcentage': totalVentes > 0
              ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par montant décroissant
      ventesParMagasinGraph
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
            'topVendeurs': topVendeurs.take(10).toList(), // Top 10 seulement
            'ventesParMagasin': ventesParMagasinGraph,
          },
          'detailsParMagasin': detailsVentesParMagasin,
        }
      };

      return resultat;
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération de la synthèse des ventes: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère une synthèse globale des stocks pour tous les magasins
  Future<Map<String, dynamic>> getSyntheseStockGlobale({
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer tous les magasins actifs
      List<Map<String, dynamic>> magasins = await getAllMagasins();

      if (magasins.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun magasin actif trouvé',
        };
      }

      // Structures pour stocker les données agrégées
      Map<String, Map<String, dynamic>> produitsGlobaux = {};
      Map<String, num> stockParCategorie = {};
      List<Map<String, dynamic>> detailsStockParMagasin = [];

      // Variables pour calculer les totaux
      num valeurTotaleStock = 0;
      int nombreProduitsTotal = 0;
      int nombreProduitsStockCritique = 0;
      int nombreProduitsStockNul = 0;

      // OPTIMISATION: Lancer les requêtes pour tous les magasins en parallèle
      List<Future<Map<String, dynamic>>> futures = magasins
          .map((magasin) => _serviceReporting.getReportingStock(
                magasinId: magasin['id'],
                dateDebut: debutPeriode,
                dateFin: finPeriode,
              ))
          .toList();

      List<Map<String, dynamic>> resultats = await Future.wait(futures);

      // Traiter les résultats pour chaque magasin
      for (int i = 0; i < magasins.length; i++) {
        var magasin = magasins[i];
        var donneesStock = resultats[i];

        if (donneesStock['success'] == true &&
            donneesStock['donnees'] != null) {
          Map<String, dynamic> donnees = donneesStock['donnees'];

          // Ajouter aux totaux
          valeurTotaleStock += donnees['totaux']['valeurTotaleStock'] ?? 0;
          nombreProduitsStockCritique +=
              (donnees['totaux']['nombreProduitsStockCritique'] ?? 0) as int;
          nombreProduitsStockNul +=
              (donnees['totaux']['nombreProduitsStockNul'] ?? 0) as int;
          // Ajouter aux détails par magasin
          detailsStockParMagasin.add({
            'magasinId': magasin['id'],
            'magasinNom': magasin['nom'],
            'valeurStock': donnees['totaux']['valeurTotaleStock'] ?? 0,
            'nombreProduits': donnees['totaux']['nombreProduits'] ?? 0,
            'nombreProduitsStockCritique':
                donnees['totaux']['nombreProduitsStockCritique'] ?? 0,
            'nombreProduitsStockNul':
                donnees['totaux']['nombreProduitsStockNul'] ?? 0,
            'pourcentageCritique':
                donnees['totaux']['pourcentageCritique'] ?? '0%',
          });

          // Agréger le stock par catégorie
          if (donnees['graphiques'] != null &&
              donnees['graphiques']['stockParCategorie'] != null) {
            List<dynamic> categories =
                donnees['graphiques']['stockParCategorie'];
            for (var categorie in categories) {
              String nom = categorie['categorie'] ?? 'Non catégorisé';
              num valeur = categorie['valeur'] ?? 0;
              stockParCategorie[nom] = (stockParCategorie[nom] ?? 0) + valeur;
            }
          }

          // Agréger les produits
          if (donnees['produits'] != null) {
            List<dynamic> produits = donnees['produits'];
            nombreProduitsTotal += produits.length;

            for (var produit in produits) {
              String produitId = produit['id'] ?? '';
              String produitNom = produit['nom'] ?? 'Inconnu';

              if (produitId.isNotEmpty) {
                if (!produitsGlobaux.containsKey(produitId)) {
                  produitsGlobaux[produitId] = {
                    'id': produitId,
                    'nom': produitNom,
                    'categorie': produit['categorie'] ?? 'Non catégorisé',
                    'unite': produit['unite'] ?? '',
                    'stockTotal': 0,
                    'valeurTotale': 0,
                    'detailsParMagasin': [],
                  };
                }

                // Mettre à jour les stocks totaux
                produitsGlobaux[produitId]!['stockTotal'] =
                    (produitsGlobaux[produitId]!['stockTotal'] as num) +
                        (produit['stockActuel'] ?? 0);
                produitsGlobaux[produitId]!['valeurTotale'] =
                    (produitsGlobaux[produitId]!['valeurTotale'] as num) +
                        (produit['valeurStock'] ?? 0);

                // Ajouter les détails par magasin
                (produitsGlobaux[produitId]!['detailsParMagasin'] as List).add({
                  'magasinId': magasin['id'],
                  'magasinNom': magasin['nom'],
                  'stock': produit['stockActuel'] ?? 0,
                  'valeur': produit['valeurStock'] ?? 0,
                  'prixAchat': produit['prixAchat'] ?? 0,
                  'prixVente': produit['prixVente'] ?? 0,
                  'estCritique': produit['estCritique'] ?? false,
                  'estNul': produit['estNul'] ?? false,
                });
              }
            }
          }
        }
      }

      // Transformer les produits en liste et trier
      List<Map<String, dynamic>> produitsListe =
          produitsGlobaux.values.toList();
      produitsListe.sort((a, b) =>
          (b['valeurTotale'] as num).compareTo(a['valeurTotale'] as num));

      // Formater le stock par catégorie pour graphique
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

      // Trier par valeur décroissante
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
            'valeurTotaleStock': valeurTotaleStock,
            'nombreProduitsUniques': produitsGlobaux.length,
            'nombreProduitsTotal':
                nombreProduitsTotal, // Inclut les doublons entre magasins
            'nombreProduitsStockCritique': nombreProduitsStockCritique,
            'nombreProduitsStockNul': nombreProduitsStockNul,
          },
          'graphiques': {
            'stockParCategorie': stockParCategorieGraph,
          },
          'produits': produitsListe,
          'detailsParMagasin': detailsStockParMagasin,
        }
      };

      return resultat;
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération de la synthèse des stocks: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère une synthèse globale des transferts entre magasins
  Future<Map<String, dynamic>> getSyntheseTransfertsGlobale({
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer tous les magasins actifs
      List<Map<String, dynamic>> magasins = await getAllMagasins();

      if (magasins.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun magasin actif trouvé',
        };
      }

      // Structures pour stocker les données agrégées
      Map<String, Map<String, int>> matriceTransferts = {};
      Map<String, int> totalTransfertsParMagasin = {};
      Map<String, int> totalTransfertsEntrantsParMagasin = {};
      Map<String, int> totalTransfertsSortantsParMagasin = {};
      Map<String, Map<String, dynamic>> produitsTransferes = {};

      // Variables pour calculer les totaux
      int totalTransferts = 0;
      Map<String, int> statutsGlobaux = {};

      // Initialiser la matrice de transferts pour tous les magasins
      for (var magasin in magasins) {
        matriceTransferts[magasin['id']] = {};
        for (var autreMagasin in magasins) {
          if (autreMagasin['id'] != magasin['id']) {
            matriceTransferts[magasin['id']]![autreMagasin['id']] = 0;
          }
        }
        totalTransfertsParMagasin[magasin['id']] = 0;
        totalTransfertsEntrantsParMagasin[magasin['id']] = 0;
        totalTransfertsSortantsParMagasin[magasin['id']] = 0;
      }

      // OPTIMISATION: Lancer les requêtes pour tous les magasins en parallèle
      List<Future<Map<String, dynamic>>> futures = magasins
          .map((magasin) => _serviceReporting.getReportingTransferts(
                magasinId: magasin['id'],
                dateDebut: debutPeriode,
                dateFin: finPeriode,
                entrants: true,
                sortants: true,
              ))
          .toList();

      List<Map<String, dynamic>> resultats = await Future.wait(futures);

      // Traiter les résultats pour chaque magasin
      for (int i = 0; i < magasins.length; i++) {
        var magasin = magasins[i];
        var donneesTransferts = resultats[i];

        if (donneesTransferts['success'] == true &&
            donneesTransferts['donnees'] != null) {
          Map<String, dynamic> donnees = donneesTransferts['donnees'];

          // Ajouter les transferts sortants à la matrice
          if (donnees['transferts'] != null &&
              donnees['transferts']['sortants'] != null) {
            List<dynamic> transfertsSortants =
                donnees['transferts']['sortants'];

            for (var transfert in transfertsSortants) {
              String destinationId = transfert['magasinDestinationId'] ?? '';

              if (destinationId.isNotEmpty &&
                  matriceTransferts[magasin['id']]!
                      .containsKey(destinationId)) {
                matriceTransferts[magasin['id']]![destinationId] =
                    (matriceTransferts[magasin['id']]![destinationId] ?? 0) + 1;
                totalTransferts++;
                totalTransfertsParMagasin[magasin['id']] =
                    (totalTransfertsParMagasin[magasin['id']] ?? 0) + 1;
                totalTransfertsSortantsParMagasin[magasin['id']] =
                    (totalTransfertsSortantsParMagasin[magasin['id']] ?? 0) + 1;
              }

              // Compter par statut
              String statut = transfert['statut'] ?? 'inconnu';
              statutsGlobaux[statut] = (statutsGlobaux[statut] ?? 0) + 1;

              // Agréger les produits transférés
              if (transfert['produits'] != null) {
                List<dynamic> produits = transfert['produits'];
                for (var produit in produits) {
                  String produitId = produit['produitId'] ?? '';
                  String produitNom = produit['produitNom'] ?? 'Inconnu';
                  num quantite =
                      double.tryParse(produit['quantite'].toString()) ?? 0;

                  if (produitId.isNotEmpty) {
                    if (!produitsTransferes.containsKey(produitId)) {
                      produitsTransferes[produitId] = {
                        'id': produitId,
                        'nom': produitNom,
                        'unite': produit['unite'] ?? '',
                        'quantiteTotale': 0,
                        'nombreTransferts': 0,
                      };
                    }

                    produitsTransferes[produitId]!['quantiteTotale'] =
                        (produitsTransferes[produitId]!['quantiteTotale']
                                as num) +
                            quantite;
                    produitsTransferes[produitId]!['nombreTransferts'] =
                        (produitsTransferes[produitId]!['nombreTransferts']
                                as int) +
                            1;
                  }
                }
              }
            }
          }

          // Compter les transferts entrants
          if (donnees['transferts'] != null &&
              donnees['transferts']['entrants'] != null) {
            List<dynamic> transfertsEntrants =
                donnees['transferts']['entrants'];
            totalTransfertsEntrantsParMagasin[magasin['id']] =
                (totalTransfertsEntrantsParMagasin[magasin['id']] ?? 0) +
                    transfertsEntrants.length;
          }
        }
      }

      // Transformer les produits en liste et trier
      List<Map<String, dynamic>> produitsListe =
          produitsTransferes.values.toList();
      produitsListe.sort((a, b) =>
          (b['quantiteTotale'] as num).compareTo(a['quantiteTotale'] as num));

      // Préparer les données de la matrice de transferts pour visualisation
      List<Map<String, dynamic>> matriceTransfertsData = [];
      Map<String, String> magasinIdsToNames = {};

      // Créer un mapping des IDs vers les noms
      for (var magasin in magasins) {
        magasinIdsToNames[magasin['id']] = magasin['nom'];
      }

      // Générer les données de la matrice
      matriceTransferts.forEach((sourceId, destinations) {
        destinations.forEach((destinationId, nombre) {
          if (nombre > 0) {
            matriceTransfertsData.add({
              'source': magasinIdsToNames[sourceId] ?? 'Inconnu',
              'destination': magasinIdsToNames[destinationId] ?? 'Inconnu',
              'nombre': nombre,
            });
          }
        });
      });

      // Trier par nombre décroissant
      matriceTransfertsData
          .sort((a, b) => (b['nombre'] as int).compareTo(a['nombre'] as int));

      // Préparer les données des transferts par magasin
      List<Map<String, dynamic>> transfertsParMagasin = magasins.map((magasin) {
        return {
          'magasinId': magasin['id'],
          'magasinNom': magasin['nom'],
          'totalTransferts': totalTransfertsParMagasin[magasin['id']] ?? 0,
          'transfertsEntrants':
              totalTransfertsEntrantsParMagasin[magasin['id']] ?? 0,
          'transfertsSortants':
              totalTransfertsSortantsParMagasin[magasin['id']] ?? 0,
        };
      }).toList();

      // Trier par nombre total de transferts décroissant
      transfertsParMagasin.sort((a, b) =>
          (b['totalTransferts'] as int).compareTo(a['totalTransferts'] as int));

      // Formater les statuts pour graphique
      List<Map<String, dynamic>> statutsGraph =
          statutsGlobaux.entries.map((entry) {
        return {
          'statut': entry.key,
          'nombre': entry.value,
          'pourcentage': totalTransferts > 0
              ? (entry.value / totalTransferts * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par nombre décroissant
      statutsGraph
          .sort((a, b) => (b['nombre'] as int).compareTo(a['nombre'] as int));

      // Regrouper toutes les données
      Map<String, dynamic> resultat = {
        'success': true,
        'donnees': {
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
          },
          'totaux': {
            'nombreTransferts': totalTransferts,
            'nombreMagasins': magasins.length,
          },
          'matriceTransferts': matriceTransfertsData,
          'statuts': statutsGraph,
          'transfertsParMagasin': transfertsParMagasin,
          'produitsTransferes':
              produitsListe.take(20).toList(), // Top 20 seulement
        }
      };

      return resultat;
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération de la synthèse des transferts: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère une synthèse globale des ajustements de stock pour tous les magasins
  Future<Map<String, dynamic>> getSyntheseAjustementsGlobale({
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Définir les dates par défaut si non spécifiées
      final DateTime now = DateTime.now();
      final DateTime finPeriode = dateFin ?? now;
      final DateTime debutPeriode =
          dateDebut ?? finPeriode.subtract(Duration(days: 30));

      // Récupérer tous les magasins actifs
      List<Map<String, dynamic>> magasins = await getAllMagasins();

      if (magasins.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun magasin actif trouvé',
        };
      }

      // Structures pour stocker les données agrégées
      Map<String, int> totalAjustementsParMagasin = {};
      Map<String, Map<String, dynamic>> ajustementsParProduit = {};
      Map<String, int> totalAjustementParMotif = {};
      List<Map<String, dynamic>> tousAjustements = [];

      // Variables pour calculer les totaux
      int totalAjustements = 0;
      num totalAugmentations = 0;
      num totalDiminutions = 0;

      List<Future<Map<String, dynamic>>> futures = [];
      for (var magasin in magasins) {
        futures.add(_serviceReporting.getReportingAjustements(
          magasinId: magasin['id'],
          dateDebut: debutPeriode,
          dateFin: finPeriode,
        ));
      }

      List<Map<String, dynamic>> resultats = await Future.wait(futures);

// Traiter les résultats pour chaque magasin
      for (int i = 0; i < magasins.length; i++) {
        var magasin = magasins[i];
        var donneesAjustements = resultats[i];

        if (donneesAjustements['success'] == true &&
            donneesAjustements['donnees'] != null) {
          Map<String, dynamic> donnees = donneesAjustements['donnees'];

          // Ajouter aux totaux
          int nombreAjustements = donnees['totaux']['nombreAjustements'] ?? 0;
          totalAjustements += nombreAjustements;
          totalAjustementsParMagasin[magasin['id']] = nombreAjustements;

          // Agréger les motifs
          if (donnees['motifs'] != null) {
            List<dynamic> motifs = donnees['motifs'];
            for (var motif in motifs) {
              String motifTexte = motif['motif'] ?? 'Non spécifié';
              int nombre = motif['nombre'] ?? 0;
              totalAjustementParMotif[motifTexte] =
                  (totalAjustementParMotif[motifTexte] ?? 0) + nombre;
            }
          }

          // Agréger les ajustements par produit
          if (donnees['produits'] != null) {
            List<dynamic> produits = donnees['produits'];
            for (var produit in produits) {
              String produitId = produit['produitId'] ?? '';
              String nomProduit = produit['nomProduit'] ?? 'Inconnu';

              if (produitId.isNotEmpty) {
                if (!ajustementsParProduit.containsKey(produitId)) {
                  ajustementsParProduit[produitId] = {
                    'id': produitId,
                    'nom': nomProduit,
                    'unite': produit['unite'] ?? '',
                    'nombreAjustements': 0,
                    'totalAugmentation': 0,
                    'totalDiminution': 0,
                    'bilan': 0,
                    'parMagasin': {},
                  };
                }

                // Mettre à jour les totaux pour ce produit
                ajustementsParProduit[produitId]!['nombreAjustements'] =
                    (ajustementsParProduit[produitId]!['nombreAjustements']
                            as int) +
                        (produit['nombreAjustements'] ?? 0);
                ajustementsParProduit[produitId]!['totalAugmentation'] =
                    (ajustementsParProduit[produitId]!['totalAugmentation']
                            as num) +
                        (produit['totalAugmentation'] ?? 0);
                ajustementsParProduit[produitId]!['totalDiminution'] =
                    (ajustementsParProduit[produitId]!['totalDiminution']
                            as num) +
                        (produit['totalDiminution'] ?? 0);
                ajustementsParProduit[produitId]!['bilan'] =
                    (ajustementsParProduit[produitId]!['totalAugmentation']
                            as num) -
                        (ajustementsParProduit[produitId]!['totalDiminution']
                            as num);

                // Ajouter les détails par magasin
                Map<String, dynamic> parMagasin =
                    ajustementsParProduit[produitId]!['parMagasin']
                        as Map<String, dynamic>;
                parMagasin[magasin['id']] = {
                  'magasinId': magasin['id'],
                  'magasinNom': magasin['nom'],
                  'nombreAjustements': produit['nombreAjustements'] ?? 0,
                  'totalAugmentation': produit['totalAugmentation'] ?? 0,
                  'totalDiminution': produit['totalDiminution'] ?? 0,
                  'bilan': (produit['totalAugmentation'] ?? 0) -
                      (produit['totalDiminution'] ?? 0),
                };

                // Mettre à jour les totaux globaux
                totalAugmentations += (produit['totalAugmentation'] ?? 0);
                totalDiminutions += (produit['totalDiminution'] ?? 0);
              }
            }
          }

          // Ajouter tous les ajustements individuels avec référence au magasin
          if (donnees['ajustements'] != null) {
            List<dynamic> ajustements = donnees['ajustements'];
            for (var ajustement in ajustements) {
              // Ajouter le nom du magasin
              Map<String, dynamic> ajustementComplet =
                  Map<String, dynamic>.from(ajustement);
              ajustementComplet['magasinId'] = magasin['id'];
              ajustementComplet['magasinNom'] = magasin['nom'];
              tousAjustements.add(ajustementComplet);
            }
          }
        }
      }

      // Transformer les produits en liste et trier
      List<Map<String, dynamic>> produitsListe =
          ajustementsParProduit.values.toList();
      produitsListe.sort((a, b) => (b['nombreAjustements'] as int)
          .compareTo(a['nombreAjustements'] as int));

      // Préparer les données des ajustements par magasin
      List<Map<String, dynamic>> ajustementsParMagasin =
          magasins.map((magasin) {
        return {
          'magasinId': magasin['id'],
          'magasinNom': magasin['nom'],
          'nombreAjustements': totalAjustementsParMagasin[magasin['id']] ?? 0,
        };
      }).toList();

      // Trier par nombre d'ajustements décroissant
      ajustementsParMagasin.sort((a, b) => (b['nombreAjustements'] as int)
          .compareTo(a['nombreAjustements'] as int));

      // Formater les motifs pour graphique
      List<Map<String, dynamic>> motifsGraph =
          totalAjustementParMotif.entries.map((entry) {
        return {
          'motif': entry.key,
          'nombre': entry.value,
          'pourcentage': totalAjustements > 0
              ? (entry.value / totalAjustements * 100).toStringAsFixed(1) + '%'
              : '0%',
        };
      }).toList();

      // Trier par nombre décroissant
      motifsGraph
          .sort((a, b) => (b['nombre'] as int).compareTo(a['nombre'] as int));

      // Trier tous les ajustements par date (du plus récent au plus ancien)
      tousAjustements.sort(
          (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

      // Regrouper toutes les données
      Map<String, dynamic> resultat = {
        'success': true,
        'donnees': {
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
          },
          'totaux': {
            'nombreAjustements': totalAjustements,
            'totalAugmentations': totalAugmentations,
            'totalDiminutions': totalDiminutions,
            'bilanNet': totalAugmentations - totalDiminutions,
          },
          'parMotif': motifsGraph,
          'parMagasin': ajustementsParMagasin,
          'produits': produitsListe.take(20).toList(), // Top 20 seulement
          'ajustements': tousAjustements
              .take(100)
              .toList(), // Limiter pour éviter les données trop volumineuses
        }
      };

      return resultat;
    } catch (e, stackTrace) {
      print(
          'Erreur lors de la récupération de la synthèse des ajustements: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Génère un tableau de bord complet pour l'entreprise
 Future<Map<String, dynamic>> getTableauBordEntreprise({
  DateTime? dateDebut,
  DateTime? dateFin,
}) async {
  try {
    // Dates par défaut
    final DateTime now = DateTime.now();
    final DateTime finPeriode = dateFin ?? now;
    final DateTime debutPeriode = dateDebut ?? finPeriode.subtract(Duration(days: 30));
    
    // Période précédente pour comparaisons
    int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;
    DateTime debutPeriodePrecedente = debutPeriode.subtract(Duration(days: nombreJours));
    DateTime finPeriodePrecedente = debutPeriode.subtract(Duration(days: 1));
    
    // OPTIMISATION: Lancer TOUTES les requêtes en parallèle
    final futures = await Future.wait([
      getSyntheseVentesGlobale(dateDebut: debutPeriode, dateFin: finPeriode),
      getSyntheseStockGlobale(dateDebut: debutPeriode, dateFin: finPeriode),
      getSyntheseVentesGlobale(dateDebut: debutPeriodePrecedente, dateFin: finPeriodePrecedente),
      getAllMagasins(),
      // On peut ajouter d'autres requêtes ici si nécessaire
    ]);
    
    // Extraire les résultats
    final syntheseVentes = futures[0] as Map<String, dynamic>;
    final syntheseStock = futures[1] as Map<String, dynamic>;
    final syntheseVentesPrecedentes = futures[2] as Map<String, dynamic>;
    final magasins = futures[3] as List<Map<String, dynamic>>;

      // Extraire les indicateurs de base
      Map<String, dynamic> ventesDonnees = syntheseVentes['success']
          ? syntheseVentes['donnees']
          : {'totaux': {}, 'graphiques': {}};

      Map<String, dynamic> stockDonnees = syntheseStock['success']
          ? syntheseStock['donnees']
          : {'totaux': {}, 'graphiques': {}};

      Map<String, dynamic> ventesPrecedentesDonnees =
          syntheseVentesPrecedentes['success']
              ? syntheseVentesPrecedentes['donnees']
              : {'totaux': {}};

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
      int nombreProduitsUniques =
          stockDonnees['totaux']['nombreProduitsUniques'] ?? 0;
      int nombreProduitsStockCritique =
          stockDonnees['totaux']['nombreProduitsStockCritique'] ?? 0;
      int nombreProduitsStockNul =
          stockDonnees['totaux']['nombreProduitsStockNul'] ?? 0;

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
      num pourcentageStockCritique = nombreProduitsUniques > 0
          ? (nombreProduitsStockCritique / nombreProduitsUniques * 100)
          : 0;

      // Regrouper toutes les données pour le tableau de bord
      Map<String, dynamic> tableauBord = {
        'success': true,
        'donnees': {
          'periode': {
            'debut': debutPeriode,
            'fin': finPeriode,
            'nombreJours': nombreJours,
          },
          'entreprise': {
            'nombreMagasins': magasins.length,
            'magasins': magasins,
          },
          'kpi': {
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
            },
            'valorisationStock': {
              'valeur': valeurStock,
              'pourcentageCritique':
                  pourcentageStockCritique.toStringAsFixed(1) + '%',
            },
            'tauxRotation': {
              'valeur': tauxRotation.toStringAsFixed(2),
            },
          },
          'graphiques': {
            'evolutionVentes':
                ventesDonnees['graphiques']['venteParJour'] ?? [],
            'repartitionStock':
                stockDonnees['graphiques']['stockParCategorie'] ?? [],
            'ventesParMagasin':
                ventesDonnees['graphiques']['ventesParMagasin'] ?? [],
            'topProduits': ventesDonnees['graphiques']['topProduits'] ?? [],
            'topVendeurs': ventesDonnees['graphiques']['topVendeurs'] ?? [],
          },
          'alertes': {
            'stockCritique': nombreProduitsStockCritique,
            'stockNul': nombreProduitsStockNul,
            'produitsCritiques': stockDonnees['produits'] != null
                ? (stockDonnees['produits'] as List<dynamic>)
                    .where((p) => (p['stockTotal'] as num) <= 0)
                    .take(5)
                    .toList()
                : [],
          },
          'detailsParMagasin': ventesDonnees['detailsParMagasin'] ?? [],
        }
      };

      return tableauBord;
    } catch (e, stackTrace) {
      print(
          'Erreur lors de la génération du tableau de bord de l\'entreprise: $e');
      print('Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur: ${e.toString()}',
      };
    }
  }

  /// Récupère une synthèse globale des stocks à une date spécifique pour tous les magasins
  Future<Map<String, dynamic>> getSyntheseStockGlobaleADate({
    required DateTime dateReference,
    DateTime? dateDebut,
  }) async {
    try {
      // Si dateDebut n'est pas spécifiée, on utilise la date de référence moins 30 jours par défaut
      final DateTime debutPeriode =
          dateDebut ?? dateReference.subtract(const Duration(days: 30));

      // Récupérer tous les magasins actifs
      List<Map<String, dynamic>> magasins = await getAllMagasins();

      if (magasins.isEmpty) {
        return {
          'success': false,
          'message': 'Aucun magasin actif trouvé',
        };
      }

      // OPTIMISATION: Lancer les requêtes en parallèle pour tous les magasins
      List<Future<Map<String, dynamic>>> futures = magasins
          .map((magasin) => _serviceReporting.getStockMagasinADate(
                magasinId: magasin['id'],
                dateReference: dateReference,
                dateDebut: debutPeriode,
              ))
          .toList();

      List<Map<String, dynamic>> resultats = await Future.wait(futures);

      // Structures pour stocker les données agrégées
      Map<String, Map<String, dynamic>> produitsGlobaux = {};
      Map<String, num> stockParCategorie = {};
      List<Map<String, dynamic>> detailsStockParMagasin = [];

      // Variables pour calculer les totaux
      num valeurTotaleStock = 0;
      int nombreProduitsTotal = 0;
      int nombreProduitsStockCritique = 0;
      int nombreProduitsStockNul = 0;

      // Totaux des mouvements
      num totalEntreesPendant = 0;
      num totalSortiesPendant = 0;
      num totalAjustementsPositifsPendant = 0;
      num totalAjustementsNegatifsPendant = 0;
      num totalTransfertsEntrantsPendant = 0;
      num totalTransfertsSortantsPendant = 0;

      // Agréger les résultats de tous les magasins
      for (int i = 0; i < magasins.length; i++) {
        var magasin = magasins[i];
        var resultat = resultats[i];

        if (resultat['success'] == true && resultat['donnees'] != null) {
          var donnees = resultat['donnees'];

          // Ajouter aux totaux
          valeurTotaleStock += donnees['totaux']['valeurTotaleStock'] ?? 0;
          nombreProduitsStockCritique +=
              (donnees['totaux']['nombreProduitsStockCritique'] ?? 0) as int;
          nombreProduitsStockNul +=
              (donnees['totaux']['nombreProduitsStockNul'] ?? 0) as int;

          // Agréger les mouvements
          var mouvementsPendant = donnees['mouvementsPendant'];
          if (mouvementsPendant != null) {
            totalEntreesPendant += mouvementsPendant['entrees'] ?? 0;
            totalSortiesPendant += mouvementsPendant['sorties'] ?? 0;
            totalAjustementsPositifsPendant +=
                mouvementsPendant['ajustementsPositifs'] ?? 0;
            totalAjustementsNegatifsPendant +=
                mouvementsPendant['ajustementsNegatifs'] ?? 0;
            totalTransfertsEntrantsPendant +=
                mouvementsPendant['transfertsEntrants'] ?? 0;
            totalTransfertsSortantsPendant +=
                mouvementsPendant['transfertsSortants'] ?? 0;
          }

          // Ajouter aux détails par magasin
          detailsStockParMagasin.add({
            'magasinId': magasin['id'],
            'magasinNom': magasin['nom'],
            'valeurStock': donnees['totaux']['valeurTotaleStock'] ?? 0,
            'nombreProduits': donnees['totaux']['nombreProduits'] ?? 0,
            'nombreProduitsStockCritique':
                donnees['totaux']['nombreProduitsStockCritique'] ?? 0,
            'nombreProduitsStockNul':
                donnees['totaux']['nombreProduitsStockNul'] ?? 0,
            'pourcentageCritique':
                donnees['totaux']['pourcentageCritique'] ?? '0%',
          });

          // Agréger les produits
          List<dynamic> produits = donnees['produits'] ?? [];
          nombreProduitsTotal += produits.length;

          for (var produit in produits) {
            String produitId = produit['id'] ?? '';
            if (produitId.isEmpty) continue;

            if (!produitsGlobaux.containsKey(produitId)) {
              produitsGlobaux[produitId] = {
                'id': produitId,
                'nom': produit['nom'] ?? 'Inconnu',
                'categorie': produit['categorie'] ?? 'Non catégorisé',
                'unite': produit['unite'] ?? '',
                'stockTotal': 0,
                'valeurTotale': 0,
                'detailsParMagasin': [],
                'mouvementsPendant': {
                  'entrees': 0,
                  'sorties': 0,
                  'ajustementsPositifs': 0,
                  'ajustementsNegatifs': 0,
                  'transfertsEntrants': 0,
                  'transfertsSortants': 0,
                  'total': 0,
                },
              };
            }

            // Mettre à jour les stocks totaux
            produitsGlobaux[produitId]!['stockTotal'] =
                (produitsGlobaux[produitId]!['stockTotal'] as num) +
                    (produit['stockADate'] ?? 0);

            produitsGlobaux[produitId]!['valeurTotale'] =
                (produitsGlobaux[produitId]!['valeurTotale'] as num) +
                    (produit['valeurStock'] ?? 0);

            // Agréger les mouvements du produit
            var produitMouvements = produit['mouvementsPendant'];
            if (produitMouvements != null) {
              var mouvementsGlobaux =
                  produitsGlobaux[produitId]!['mouvementsPendant']
                      as Map<String, dynamic>;
              mouvementsGlobaux['entrees'] =
                  (mouvementsGlobaux['entrees'] as num) +
                      (produitMouvements['entrees'] ?? 0);
              mouvementsGlobaux['sorties'] =
                  (mouvementsGlobaux['sorties'] as num) +
                      (produitMouvements['sorties'] ?? 0);
              mouvementsGlobaux['ajustementsPositifs'] =
                  ((mouvementsGlobaux['ajustementsPositifs'] as num) +
                      (produitMouvements['ajustementsPositifs'] ?? 0));
              mouvementsGlobaux['ajustementsNegatifs'] =
                  (mouvementsGlobaux['ajustementsNegatifs'] as num) +
                      (produitMouvements['ajustementsNegatifs'] ?? 0);
              mouvementsGlobaux['transfertsEntrants'] =
                  (mouvementsGlobaux['transfertsEntrants'] as num) +
                      (produitMouvements['transfertsEntrants'] ?? 0);
              mouvementsGlobaux['transfertsSortants'] =
                  (mouvementsGlobaux['transfertsSortants'] as num) +
                      (produitMouvements['transfertsSortants'] ?? 0);
              mouvementsGlobaux['total'] =
                  (mouvementsGlobaux['entrees'] as num) +
                      (mouvementsGlobaux['transfertsEntrants'] as num) +
                      (mouvementsGlobaux['ajustementsPositifs'] as num) -
                      (mouvementsGlobaux['sorties'] as num) -
                      (mouvementsGlobaux['transfertsSortants'] as num) -
                      (mouvementsGlobaux['ajustementsNegatifs'] as num);
            }

            // Ajouter les détails par magasin
            (produitsGlobaux[produitId]!['detailsParMagasin'] as List).add({
              'magasinId': magasin['id'],
              'magasinNom': magasin['nom'],
              'stock': produit['stockADate'] ?? 0,
              'valeur': produit['valeurStock'] ?? 0,
              'prixAchat': produit['prixAchat'] ?? 0,
              'prixVente': produit['prixVente'] ?? 0,
              'estCritique': produit['estCritique'] ?? false,
              'estNul': produit['estNul'] ?? false,
            });
          }

          // Agréger le stock par catégorie
          var graphiques = donnees['graphiques'];
          if (graphiques != null && graphiques['stockParCategorie'] != null) {
            List<dynamic> categories = graphiques['stockParCategorie'];
            for (var categorie in categories) {
              String nom = categorie['categorie'] ?? 'Non catégorisé';
              num valeur = categorie['valeur'] ?? 0;
              stockParCategorie[nom] = (stockParCategorie[nom] ?? 0) + valeur;
            }
          }
        }
      }

      // Transformer les produits en liste et trier
      List<Map<String, dynamic>> produitsListe =
          produitsGlobaux.values.toList();
      produitsListe.sort((a, b) =>
          (b['valeurTotale'] as num).compareTo(a['valeurTotale'] as num));

      // Formater le stock par catégorie pour graphique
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

      // Trier par valeur décroissante
      stockParCategorieGraph
          .sort((a, b) => (b['valeur'] as num).compareTo(a['valeur'] as num));

      // Résultat final
      return {
        'success': true,
        'donnees': {
          'date': dateReference,
          'periode': {
            'debut': debutPeriode,
            'fin': dateReference,
          },
          'totaux': {
            'valeurTotaleStock': valeurTotaleStock,
            'nombreProduitsUniques': produitsGlobaux.length,
            'nombreProduitsTotal': nombreProduitsTotal,
            'nombreProduitsStockCritique': nombreProduitsStockCritique,
            'nombreProduitsStockNul': nombreProduitsStockNul,
          },
          'mouvementsPendant': {
            'entrees': totalEntreesPendant,
            'sorties': totalSortiesPendant,
            'ajustementsPositifs': totalAjustementsPositifsPendant,
            'ajustementsNegatifs': totalAjustementsNegatifsPendant,
            'transfertsEntrants': totalTransfertsEntrantsPendant,
            'transfertsSortants': totalTransfertsSortantsPendant,
            'total': totalEntreesPendant +
                totalTransfertsEntrantsPendant +
                totalAjustementsPositifsPendant -
                totalSortiesPendant -
                totalTransfertsSortantsPendant -
                totalAjustementsNegatifsPendant,
          },
          'graphiques': {
            'stockParCategorie': stockParCategorieGraph,
          },
          'produits': produitsListe,
          'detailsParMagasin': detailsStockParMagasin,
        }
      };
    } catch (e, stackTrace) {
      print(
          'Erreur lors de la récupération de la synthèse des stocks à date: $e');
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
// import 'package:gestion_apps/firebasedata/reporting_magasin_data/service_rapport_magasin.dart';
// import 'package:intl/intl.dart';

// /// Service pour générer une synthèse globale des activités de l'entreprise à travers tous les magasins
// class ServiceSyntheseEntreprise {
//   // Singleton pattern
//   static final ServiceSyntheseEntreprise _instance =
//       ServiceSyntheseEntreprise._internal();
//   factory ServiceSyntheseEntreprise() => _instance;
//   ServiceSyntheseEntreprise._internal();

//   // Instance de FirebaseFirestore
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;

//   // Service de reporting pour chaque magasin individuel
//   final ServiceReporting _serviceReporting = ServiceReporting();

//   /// Récupère tous les magasins actifs de l'entreprise
//   Future<List<Map<String, dynamic>>> getAllMagasins() async {
//     try {
//       QuerySnapshot snapshot = await _firestore
//           .collection('magasins')
//           .where('actif', isEqualTo: true)
//           .get();

//       return snapshot.docs.map((doc) {
//         Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
//         return {
//           'id': doc.id,
//           'nom': data['nom'] ?? 'Magasin sans nom',
//         };
//       }).toList();
//     } catch (e) {
//       print('Erreur lors de la récupération des magasins: $e');
//       return [];
//     }
//   }

//   /// Récupère une synthèse globale des ventes pour tous les magasins
//   Future<Map<String, dynamic>> getSyntheseVentesGlobale({
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer tous les magasins actifs
//       List<Map<String, dynamic>> magasins = await getAllMagasins();

//       if (magasins.isEmpty) {
//         return {
//           'success': false,
//           'message': 'Aucun magasin actif trouvé',
//         };
//       }

//       // Structures pour stocker les données agrégées
//       Map<String, num> venteParJour = {};
//       Map<String, num> ventesParProduit = {};
//       Map<String, num> ventesParMagasin = {};
//       Map<String, num> ventesParVendeur = {};
//       List<Map<String, dynamic>> detailsVentesParMagasin = [];

//       // Variables pour calculer les totaux
//       num totalVentes = 0;
//       num totalProduits = 0;
//       int nombreVentes = 0;
//       num montantMaxJour = 0;
//       num montantMinJour = double.infinity;

//       // Calculer le nombre de jours dans la période
//       int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;

//       // Initialiser les données par jour avec des 0 pour tous les jours de la période
//       for (int i = 0; i < nombreJours; i++) {
//         DateTime jour = debutPeriode.add(Duration(days: i));
//         String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
//         venteParJour[jourFormate] = 0;
//       }

//       // Pour chaque magasin, récupérer les données de ventes
//       for (var magasin in magasins) {
//         Map<String, dynamic> donneesVentes =
//             await _serviceReporting.getReportingVentes(
//           magasinId: magasin['id'],
//           dateDebut: debutPeriode,
//           dateFin: finPeriode,
//         );

//         if (donneesVentes['success'] == true &&
//             donneesVentes['donnees'] != null) {
//           Map<String, dynamic> donnees = donneesVentes['donnees'];

//           // Ajouter aux totaux
//           totalVentes += donnees['totaux']['montant'] ?? 0;
//           totalProduits += donnees['totaux']['nombreProduits'] ?? 0;
//           nombreVentes += (donnees['totaux']['nombreVentes'] ?? 0) as int;

//           // Ajouter aux ventes par magasin
//           ventesParMagasin[magasin['nom']] = donnees['totaux']['montant'] ?? 0;

//           // Ajouter aux détails par magasin
//           detailsVentesParMagasin.add({
//             'magasinId': magasin['id'],
//             'magasinNom': magasin['nom'],
//             'montantTotal': donnees['totaux']['montant'] ?? 0,
//             'nombreVentes': donnees['totaux']['nombreVentes'] ?? 0,
//             'nombreProduits': donnees['totaux']['nombreProduits'] ?? 0,
//             'moyenneVentesQuotidienne':
//                 donnees['totaux']['moyenneVentesParJour'] ?? 0,
//             'panierMoyen': donnees['totaux']['moyenneMontantParVente'] ?? 0,
//           });

//           // Agréger les ventes par jour
//           if (donnees['graphiques'] != null &&
//               donnees['graphiques']['venteParJour'] != null) {
//             List<dynamic> ventesJournalieres =
//                 donnees['graphiques']['venteParJour'];
//             for (var vente in ventesJournalieres) {
//               String date = vente['date'] ?? '';
//               num montant = vente['montant'] ?? 0;
//               if (date.isNotEmpty && venteParJour.containsKey(date)) {
//                 venteParJour[date] = (venteParJour[date] ?? 0) + montant;
//               }
//             }
//           }

//           // Agréger les ventes par produit
//           if (donnees['graphiques'] != null &&
//               donnees['graphiques']['topProduits'] != null) {
//             List<dynamic> produits = donnees['graphiques']['topProduits'];
//             for (var produit in produits) {
//               String nom = produit['nom'] ?? 'Inconnu';
//               String id = produit['id'] ?? '';
//               String produitKey = '$id:$nom';
//               num montant = produit['montant'] ?? 0;
//               ventesParProduit[produitKey] =
//                   (ventesParProduit[produitKey] ?? 0) + montant;
//             }
//           }

//           // Agréger les ventes par vendeur
//           if (donnees['graphiques'] != null &&
//               donnees['graphiques']['topVendeurs'] != null) {
//             List<dynamic> vendeurs = donnees['graphiques']['topVendeurs'];
//             for (var vendeur in vendeurs) {
//               String nom = vendeur['nom'] ?? 'Inconnu';
//               String id = vendeur['id'] ?? '';
//               String magasinPrefix = '${magasin['nom']}: ';
//               String vendeurKey = '$id:$magasinPrefix$nom';
//               num montant = vendeur['montant'] ?? 0;
//               ventesParVendeur[vendeurKey] =
//                   (ventesParVendeur[vendeurKey] ?? 0) + montant;
//             }
//           }
//         }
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
//         String id = keyParts[0];
//         String nom = keyParts.length > 1
//             ? entry.key.substring(id.length + 1)
//             : 'Inconnu';
//         return {
//           'id': id,
//           'nom': nom,
//           'montant': entry.value,
//           'pourcentage': totalVentes > 0
//               ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
//               : '0%',
//         };
//       }).toList();

//       // Trier par montant décroissant
//       topVendeurs
//           .sort((a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

//       // Préparer les données des ventes par magasin pour graphique
//       List<Map<String, dynamic>> ventesParMagasinGraph =
//           ventesParMagasin.entries.map((entry) {
//         return {
//           'magasin': entry.key,
//           'montant': entry.value,
//           'pourcentage': totalVentes > 0
//               ? (entry.value / totalVentes * 100).toStringAsFixed(1) + '%'
//               : '0%',
//         };
//       }).toList();

//       // Trier par montant décroissant
//       ventesParMagasinGraph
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
//             'topVendeurs': topVendeurs.take(10).toList(), // Top 10 seulement
//             'ventesParMagasin': ventesParMagasinGraph,
//           },
//           'detailsParMagasin': detailsVentesParMagasin,
//         }
//       };

//       return resultat;
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération de la synthèse des ventes: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Récupère une synthèse globale des stocks pour tous les magasins
//   Future<Map<String, dynamic>> getSyntheseStockGlobale({
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer tous les magasins actifs
//       List<Map<String, dynamic>> magasins = await getAllMagasins();

//       if (magasins.isEmpty) {
//         return {
//           'success': false,
//           'message': 'Aucun magasin actif trouvé',
//         };
//       }

//       // Structures pour stocker les données agrégées
//       Map<String, Map<String, dynamic>> produitsGlobaux = {};
//       Map<String, num> stockParCategorie = {};
//       List<Map<String, dynamic>> detailsStockParMagasin = [];

//       // Variables pour calculer les totaux
//       num valeurTotaleStock = 0;
//       int nombreProduitsTotal = 0;
//       int nombreProduitsStockCritique = 0;
//       int nombreProduitsStockNul = 0;

//       // Pour chaque magasin, récupérer les données de stock
//       for (var magasin in magasins) {
//         Map<String, dynamic> donneesStock =
//             await _serviceReporting.getReportingStock(
//           magasinId: magasin['id'],
//           dateDebut: debutPeriode,
//           dateFin: finPeriode,
//         );

//         if (donneesStock['success'] == true &&
//             donneesStock['donnees'] != null) {
//           Map<String, dynamic> donnees = donneesStock['donnees'];

//           // Ajouter aux totaux
//           valeurTotaleStock += donnees['totaux']['valeurTotaleStock'] ?? 0;
//           nombreProduitsStockCritique +=
//               (donnees['totaux']['nombreProduitsStockCritique'] ?? 0) as int;
//           nombreProduitsStockNul +=
//               (donnees['totaux']['nombreProduitsStockNul'] ?? 0) as int;
//           // Ajouter aux détails par magasin
//           detailsStockParMagasin.add({
//             'magasinId': magasin['id'],
//             'magasinNom': magasin['nom'],
//             'valeurStock': donnees['totaux']['valeurTotaleStock'] ?? 0,
//             'nombreProduits': donnees['totaux']['nombreProduits'] ?? 0,
//             'nombreProduitsStockCritique':
//                 donnees['totaux']['nombreProduitsStockCritique'] ?? 0,
//             'nombreProduitsStockNul':
//                 donnees['totaux']['nombreProduitsStockNul'] ?? 0,
//             'pourcentageCritique':
//                 donnees['totaux']['pourcentageCritique'] ?? '0%',
//           });

//           // Agréger le stock par catégorie
//           if (donnees['graphiques'] != null &&
//               donnees['graphiques']['stockParCategorie'] != null) {
//             List<dynamic> categories =
//                 donnees['graphiques']['stockParCategorie'];
//             for (var categorie in categories) {
//               String nom = categorie['categorie'] ?? 'Non catégorisé';
//               num valeur = categorie['valeur'] ?? 0;
//               stockParCategorie[nom] = (stockParCategorie[nom] ?? 0) + valeur;
//             }
//           }

//           // Agréger les produits
//           if (donnees['produits'] != null) {
//             List<dynamic> produits = donnees['produits'];
//             nombreProduitsTotal += produits.length;

//             for (var produit in produits) {
//               String produitId = produit['id'] ?? '';
//               String produitNom = produit['nom'] ?? 'Inconnu';

//               if (produitId.isNotEmpty) {
//                 if (!produitsGlobaux.containsKey(produitId)) {
//                   produitsGlobaux[produitId] = {
//                     'id': produitId,
//                     'nom': produitNom,
//                     'categorie': produit['categorie'] ?? 'Non catégorisé',
//                     'unite': produit['unite'] ?? '',
//                     'stockTotal': 0,
//                     'valeurTotale': 0,
//                     'detailsParMagasin': [],
//                   };
//                 }

//                 // Mettre à jour les stocks totaux
//                 produitsGlobaux[produitId]!['stockTotal'] =
//                     (produitsGlobaux[produitId]!['stockTotal'] as num) +
//                         (produit['stockActuel'] ?? 0);
//                 produitsGlobaux[produitId]!['valeurTotale'] =
//                     (produitsGlobaux[produitId]!['valeurTotale'] as num) +
//                         (produit['valeurStock'] ?? 0);

//                 // Ajouter les détails par magasin
//                 (produitsGlobaux[produitId]!['detailsParMagasin'] as List).add({
//                   'magasinId': magasin['id'],
//                   'magasinNom': magasin['nom'],
//                   'stock': produit['stockActuel'] ?? 0,
//                   'valeur': produit['valeurStock'] ?? 0,
//                   'prixAchat': produit['prixAchat'] ?? 0,
//                   'prixVente': produit['prixVente'] ?? 0,
//                   'estCritique': produit['estCritique'] ?? false,
//                   'estNul': produit['estNul'] ?? false,
//                 });
//               }
//             }
//           }
//         }
//       }

//       // Transformer les produits en liste et trier
//       List<Map<String, dynamic>> produitsListe =
//           produitsGlobaux.values.toList();
//       produitsListe.sort((a, b) =>
//           (b['valeurTotale'] as num).compareTo(a['valeurTotale'] as num));

//       // Formater le stock par catégorie pour graphique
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

//       // Trier par valeur décroissante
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
//             'valeurTotaleStock': valeurTotaleStock,
//             'nombreProduitsUniques': produitsGlobaux.length,
//             'nombreProduitsTotal':
//                 nombreProduitsTotal, // Inclut les doublons entre magasins
//             'nombreProduitsStockCritique': nombreProduitsStockCritique,
//             'nombreProduitsStockNul': nombreProduitsStockNul,
//           },
//           'graphiques': {
//             'stockParCategorie': stockParCategorieGraph,
//           },
//           'produits': produitsListe,
//           'detailsParMagasin': detailsStockParMagasin,
//         }
//       };

//       return resultat;
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération de la synthèse des stocks: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Récupère une synthèse globale des transferts entre magasins
//   Future<Map<String, dynamic>> getSyntheseTransfertsGlobale({
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer tous les magasins actifs
//       List<Map<String, dynamic>> magasins = await getAllMagasins();

//       if (magasins.isEmpty) {
//         return {
//           'success': false,
//           'message': 'Aucun magasin actif trouvé',
//         };
//       }

//       // Structures pour stocker les données agrégées
//       Map<String, Map<String, int>> matriceTransferts = {};
//       Map<String, int> totalTransfertsParMagasin = {};
//       Map<String, int> totalTransfertsEntrantsParMagasin = {};
//       Map<String, int> totalTransfertsSortantsParMagasin = {};
//       Map<String, Map<String, dynamic>> produitsTransferes = {};

//       // Variables pour calculer les totaux
//       int totalTransferts = 0;
//       Map<String, int> statutsGlobaux = {};

//       // Pour chaque magasin, récupérer les données de transferts
//       for (var magasin in magasins) {
//         // Initialiser la ligne de la matrice pour ce magasin
//         if (!matriceTransferts.containsKey(magasin['id'])) {
//           matriceTransferts[magasin['id']] = {};
//           for (var autreMagasin in magasins) {
//             if (autreMagasin['id'] != magasin['id']) {
//               matriceTransferts[magasin['id']]![autreMagasin['id']] = 0;
//             }
//           }
//         }

//         // Récupérer les transferts pour ce magasin
//         Map<String, dynamic> donneesTransferts =
//             await _serviceReporting.getReportingTransferts(
//           magasinId: magasin['id'],
//           dateDebut: debutPeriode,
//           dateFin: finPeriode,
//           entrants: true,
//           sortants: true,
//         );

//         if (donneesTransferts['success'] == true &&
//             donneesTransferts['donnees'] != null) {
//           Map<String, dynamic> donnees = donneesTransferts['donnees'];

//           // Initialiser les compteurs pour ce magasin s'ils n'existent pas
//           totalTransfertsParMagasin[magasin['id']] =
//               totalTransfertsParMagasin[magasin['id']] ?? 0;
//           totalTransfertsEntrantsParMagasin[magasin['id']] =
//               totalTransfertsEntrantsParMagasin[magasin['id']] ?? 0;
//           totalTransfertsSortantsParMagasin[magasin['id']] =
//               totalTransfertsSortantsParMagasin[magasin['id']] ?? 0;

//           // Ajouter les transferts sortants à la matrice
//           if (donnees['transferts'] != null &&
//               donnees['transferts']['sortants'] != null) {
//             List<dynamic> transfertsSortants =
//                 donnees['transferts']['sortants'];

//             for (var transfert in transfertsSortants) {
//               String destinationId = transfert['magasinDestinationId'] ?? '';

//               if (destinationId.isNotEmpty &&
//                   matriceTransferts[magasin['id']]!
//                       .containsKey(destinationId)) {
//                 matriceTransferts[magasin['id']]![destinationId] =
//                     (matriceTransferts[magasin['id']]![destinationId] ?? 0) + 1;
//                 totalTransferts++;
//                 totalTransfertsParMagasin[magasin['id']] =
//                     (totalTransfertsParMagasin[magasin['id']] ?? 0) + 1;
//                 totalTransfertsSortantsParMagasin[magasin['id']] =
//                     (totalTransfertsSortantsParMagasin[magasin['id']] ?? 0) + 1;
//               }

//               // Compter par statut
//               String statut = transfert['statut'] ?? 'inconnu';
//               statutsGlobaux[statut] = (statutsGlobaux[statut] ?? 0) + 1;

//               // Agréger les produits transférés
//               if (transfert['produits'] != null) {
//                 List<dynamic> produits = transfert['produits'];
//                 for (var produit in produits) {
//                   String produitId = produit['produitId'] ?? '';
//                   String produitNom = produit['produitNom'] ?? 'Inconnu';
//                   num quantite =
//                       double.tryParse(produit['quantite'].toString()) ?? 0;

//                   if (produitId.isNotEmpty) {
//                     if (!produitsTransferes.containsKey(produitId)) {
//                       produitsTransferes[produitId] = {
//                         'id': produitId,
//                         'nom': produitNom,
//                         'unite': produit['unite'] ?? '',
//                         'quantiteTotale': 0,
//                         'nombreTransferts': 0,
//                       };
//                     }

//                     produitsTransferes[produitId]!['quantiteTotale'] =
//                         (produitsTransferes[produitId]!['quantiteTotale']
//                                 as num) +
//                             quantite;
//                     produitsTransferes[produitId]!['nombreTransferts'] =
//                         (produitsTransferes[produitId]!['nombreTransferts']
//                                 as int) +
//                             1;
//                   }
//                 }
//               }
//             }
//           }

//           // Compter les transferts entrants
//           if (donnees['transferts'] != null &&
//               donnees['transferts']['entrants'] != null) {
//             List<dynamic> transfertsEntrants =
//                 donnees['transferts']['entrants'];
//             totalTransfertsEntrantsParMagasin[magasin['id']] =
//                 (totalTransfertsEntrantsParMagasin[magasin['id']] ?? 0) +
//                     transfertsEntrants.length;
//           }
//         }
//       }

//       // Transformer les produits en liste et trier
//       List<Map<String, dynamic>> produitsListe =
//           produitsTransferes.values.toList();
//       produitsListe.sort((a, b) =>
//           (b['quantiteTotale'] as num).compareTo(a['quantiteTotale'] as num));

//       // Préparer les données de la matrice de transferts pour visualisation
//       List<Map<String, dynamic>> matriceTransfertsData = [];
//       Map<String, String> magasinIdsToNames = {};

//       // Créer un mapping des IDs vers les noms
//       for (var magasin in magasins) {
//         magasinIdsToNames[magasin['id']] = magasin['nom'];
//       }

//       // Générer les données de la matrice
//       matriceTransferts.forEach((sourceId, destinations) {
//         destinations.forEach((destinationId, nombre) {
//           if (nombre > 0) {
//             matriceTransfertsData.add({
//               'source': magasinIdsToNames[sourceId] ?? 'Inconnu',
//               'destination': magasinIdsToNames[destinationId] ?? 'Inconnu',
//               'nombre': nombre,
//             });
//           }
//         });
//       });

//       // Trier par nombre décroissant
//       matriceTransfertsData
//           .sort((a, b) => (b['nombre'] as int).compareTo(a['nombre'] as int));

//       // Préparer les données des transferts par magasin
//       List<Map<String, dynamic>> transfertsParMagasin = magasins.map((magasin) {
//         return {
//           'magasinId': magasin['id'],
//           'magasinNom': magasin['nom'],
//           'totalTransferts': totalTransfertsParMagasin[magasin['id']] ?? 0,
//           'transfertsEntrants':
//               totalTransfertsEntrantsParMagasin[magasin['id']] ?? 0,
//           'transfertsSortants':
//               totalTransfertsSortantsParMagasin[magasin['id']] ?? 0,
//         };
//       }).toList();

//       // Trier par nombre total de transferts décroissant
//       transfertsParMagasin.sort((a, b) =>
//           (b['totalTransferts'] as int).compareTo(a['totalTransferts'] as int));

//       // Formater les statuts pour graphique
//       List<Map<String, dynamic>> statutsGraph =
//           statutsGlobaux.entries.map((entry) {
//         return {
//           'statut': entry.key,
//           'nombre': entry.value,
//           'pourcentage': totalTransferts > 0
//               ? (entry.value / totalTransferts * 100).toStringAsFixed(1) + '%'
//               : '0%',
//         };
//       }).toList();

//       // Trier par nombre décroissant
//       statutsGraph
//           .sort((a, b) => (b['nombre'] as int).compareTo(a['nombre'] as int));

//       // Regrouper toutes les données
//       Map<String, dynamic> resultat = {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//           },
//           'totaux': {
//             'nombreTransferts': totalTransferts,
//             'nombreMagasins': magasins.length,
//           },
//           'matriceTransferts': matriceTransfertsData,
//           'statuts': statutsGraph,
//           'transfertsParMagasin': transfertsParMagasin,
//           'produitsTransferes':
//               produitsListe.take(20).toList(), // Top 20 seulement
//         }
//       };

//       return resultat;
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération de la synthèse des transferts: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Récupère une synthèse globale des ajustements de stock pour tous les magasins
//   Future<Map<String, dynamic>> getSyntheseAjustementsGlobale({
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer tous les magasins actifs
//       List<Map<String, dynamic>> magasins = await getAllMagasins();

//       if (magasins.isEmpty) {
//         return {
//           'success': false,
//           'message': 'Aucun magasin actif trouvé',
//         };
//       }

//       // Structures pour stocker les données agrégées
//       Map<String, int> totalAjustementsParMagasin = {};
//       Map<String, Map<String, dynamic>> ajustementsParProduit = {};
//       Map<String, int> totalAjustementParMotif = {};
//       List<Map<String, dynamic>> tousAjustements = [];

//       // Variables pour calculer les totaux
//       int totalAjustements = 0;
//       num totalAugmentations = 0;
//       num totalDiminutions = 0;

//       // Pour chaque magasin, récupérer les données d'ajustements
//       for (var magasin in magasins) {
//         Map<String, dynamic> donneesAjustements =
//             await _serviceReporting.getReportingAjustements(
//           magasinId: magasin['id'],
//           dateDebut: debutPeriode,
//           dateFin: finPeriode,
//         );

//         if (donneesAjustements['success'] == true &&
//             donneesAjustements['donnees'] != null) {
//           Map<String, dynamic> donnees = donneesAjustements['donnees'];

//           // Ajouter aux totaux
//           int nombreAjustements = donnees['totaux']['nombreAjustements'] ?? 0;
//           totalAjustements += nombreAjustements;
//           totalAjustementsParMagasin[magasin['id']] = nombreAjustements;

//           // Agréger les motifs
//           if (donnees['motifs'] != null) {
//             List<dynamic> motifs = donnees['motifs'];
//             for (var motif in motifs) {
//               String motifTexte = motif['motif'] ?? 'Non spécifié';
//               int nombre = motif['nombre'] ?? 0;
//               totalAjustementParMotif[motifTexte] =
//                   (totalAjustementParMotif[motifTexte] ?? 0) + nombre;
//             }
//           }

//           // Agréger les ajustements par produit
//           if (donnees['produits'] != null) {
//             List<dynamic> produits = donnees['produits'];
//             for (var produit in produits) {
//               String produitId = produit['produitId'] ?? '';
//               String nomProduit = produit['nomProduit'] ?? 'Inconnu';

//               if (produitId.isNotEmpty) {
//                 if (!ajustementsParProduit.containsKey(produitId)) {
//                   ajustementsParProduit[produitId] = {
//                     'id': produitId,
//                     'nom': nomProduit,
//                     'unite': produit['unite'] ?? '',
//                     'nombreAjustements': 0,
//                     'totalAugmentation': 0,
//                     'totalDiminution': 0,
//                     'bilan': 0,
//                     'parMagasin': {},
//                   };
//                 }

//                 // Mettre à jour les totaux pour ce produit
//                 ajustementsParProduit[produitId]!['nombreAjustements'] =
//                     (ajustementsParProduit[produitId]!['nombreAjustements']
//                             as int) +
//                         (produit['nombreAjustements'] ?? 0);
//                 ajustementsParProduit[produitId]!['totalAugmentation'] =
//                     (ajustementsParProduit[produitId]!['totalAugmentation']
//                             as num) +
//                         (produit['totalAugmentation'] ?? 0);
//                 ajustementsParProduit[produitId]!['totalDiminution'] =
//                     (ajustementsParProduit[produitId]!['totalDiminution']
//                             as num) +
//                         (produit['totalDiminution'] ?? 0);
//                 ajustementsParProduit[produitId]!['bilan'] =
//                     (ajustementsParProduit[produitId]!['totalAugmentation']
//                             as num) -
//                         (ajustementsParProduit[produitId]!['totalDiminution']
//                             as num);

//                 // Ajouter les détails par magasin
//                 Map<String, dynamic> parMagasin =
//                     ajustementsParProduit[produitId]!['parMagasin']
//                         as Map<String, dynamic>;
//                 parMagasin[magasin['id']] = {
//                   'magasinId': magasin['id'],
//                   'magasinNom': magasin['nom'],
//                   'nombreAjustements': produit['nombreAjustements'] ?? 0,
//                   'totalAugmentation': produit['totalAugmentation'] ?? 0,
//                   'totalDiminution': produit['totalDiminution'] ?? 0,
//                   'bilan': (produit['totalAugmentation'] ?? 0) -
//                       (produit['totalDiminution'] ?? 0),
//                 };

//                 // Mettre à jour les totaux globaux
//                 totalAugmentations += (produit['totalAugmentation'] ?? 0);
//                 totalDiminutions += (produit['totalDiminution'] ?? 0);
//               }
//             }
//           }

//           // Ajouter tous les ajustements individuels avec référence au magasin
//           if (donnees['ajustements'] != null) {
//             List<dynamic> ajustements = donnees['ajustements'];
//             for (var ajustement in ajustements) {
//               // Ajouter le nom du magasin
//               Map<String, dynamic> ajustementComplet =
//                   Map<String, dynamic>.from(ajustement);
//               ajustementComplet['magasinId'] = magasin['id'];
//               ajustementComplet['magasinNom'] = magasin['nom'];
//               tousAjustements.add(ajustementComplet);
//             }
//           }
//         }
//       }

//       // Transformer les produits en liste et trier
//       List<Map<String, dynamic>> produitsListe =
//           ajustementsParProduit.values.toList();
//       produitsListe.sort((a, b) => (b['nombreAjustements'] as int)
//           .compareTo(a['nombreAjustements'] as int));

//       // Préparer les données des ajustements par magasin
//       List<Map<String, dynamic>> ajustementsParMagasin =
//           magasins.map((magasin) {
//         return {
//           'magasinId': magasin['id'],
//           'magasinNom': magasin['nom'],
//           'nombreAjustements': totalAjustementsParMagasin[magasin['id']] ?? 0,
//         };
//       }).toList();

//       // Trier par nombre d'ajustements décroissant
//       ajustementsParMagasin.sort((a, b) => (b['nombreAjustements'] as int)
//           .compareTo(a['nombreAjustements'] as int));

//       // Formater les motifs pour graphique
//       List<Map<String, dynamic>> motifsGraph =
//           totalAjustementParMotif.entries.map((entry) {
//         return {
//           'motif': entry.key,
//           'nombre': entry.value,
//           'pourcentage': totalAjustements > 0
//               ? (entry.value / totalAjustements * 100).toStringAsFixed(1) + '%'
//               : '0%',
//         };
//       }).toList();

//       // Trier par nombre décroissant
//       motifsGraph
//           .sort((a, b) => (b['nombre'] as int).compareTo(a['nombre'] as int));

//       // Trier tous les ajustements par date (du plus récent au plus ancien)
//       tousAjustements.sort(
//           (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

//       // Regrouper toutes les données
//       Map<String, dynamic> resultat = {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//           },
//           'totaux': {
//             'nombreAjustements': totalAjustements,
//             'totalAugmentations': totalAugmentations,
//             'totalDiminutions': totalDiminutions,
//             'bilanNet': totalAugmentations - totalDiminutions,
//           },
//           'parMotif': motifsGraph,
//           'parMagasin': ajustementsParMagasin,
//           'produits': produitsListe.take(20).toList(), // Top 20 seulement
//           'ajustements': tousAjustements
//               .take(100)
//               .toList(), // Limiter pour éviter les données trop volumineuses
//         }
//       };

//       return resultat;
//     } catch (e, stackTrace) {
//       print(
//           'Erreur lors de la récupération de la synthèse des ajustements: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Génère un tableau de bord complet pour l'entreprise
//   Future<Map<String, dynamic>> getTableauBordEntreprise({
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer les synthèses des différentes catégories
//       Map<String, dynamic> syntheseVentes = await getSyntheseVentesGlobale(
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       Map<String, dynamic> syntheseStock = await getSyntheseStockGlobale(
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       // Période précédente de même durée pour les comparaisons
//       int nombreJours = finPeriode.difference(debutPeriode).inDays + 1;
//       DateTime debutPeriodePrecedente =
//           debutPeriode.subtract(Duration(days: nombreJours));
//       DateTime finPeriodePrecedente = debutPeriode.subtract(Duration(days: 1));

//       // Récupérer les données de ventes de la période précédente pour comparaison
//       Map<String, dynamic> syntheseVentesPrecedentes =
//           await getSyntheseVentesGlobale(
//         dateDebut: debutPeriodePrecedente,
//         dateFin: finPeriodePrecedente,
//       );

//       // Extraire les indicateurs de base
//       Map<String, dynamic> ventesDonnees = syntheseVentes['success']
//           ? syntheseVentes['donnees']
//           : {'totaux': {}, 'graphiques': {}};

//       Map<String, dynamic> stockDonnees = syntheseStock['success']
//           ? syntheseStock['donnees']
//           : {'totaux': {}, 'graphiques': {}};

//       Map<String, dynamic> ventesPrecedentesDonnees =
//           syntheseVentesPrecedentes['success']
//               ? syntheseVentesPrecedentes['donnees']
//               : {'totaux': {}};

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
//       int nombreProduitsUniques =
//           stockDonnees['totaux']['nombreProduitsUniques'] ?? 0;
//       int nombreProduitsStockCritique =
//           stockDonnees['totaux']['nombreProduitsStockCritique'] ?? 0;
//       int nombreProduitsStockNul =
//           stockDonnees['totaux']['nombreProduitsStockNul'] ?? 0;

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
//       num pourcentageStockCritique = nombreProduitsUniques > 0
//           ? (nombreProduitsStockCritique / nombreProduitsUniques * 100)
//           : 0;

//       // Récupérer les magasins
//       List<Map<String, dynamic>> magasins = await getAllMagasins();

//       // Regrouper toutes les données pour le tableau de bord
//       Map<String, dynamic> tableauBord = {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//             'nombreJours': nombreJours,
//           },
//           'entreprise': {
//             'nombreMagasins': magasins.length,
//             'magasins': magasins,
//           },
//           'kpi': {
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
//             },
//             'valorisationStock': {
//               'valeur': valeurStock,
//               'pourcentageCritique':
//                   pourcentageStockCritique.toStringAsFixed(1) + '%',
//             },
//             'tauxRotation': {
//               'valeur': tauxRotation.toStringAsFixed(2),
//             },
//           },
//           'graphiques': {
//             'evolutionVentes':
//                 ventesDonnees['graphiques']['venteParJour'] ?? [],
//             'repartitionStock':
//                 stockDonnees['graphiques']['stockParCategorie'] ?? [],
//             'ventesParMagasin':
//                 ventesDonnees['graphiques']['ventesParMagasin'] ?? [],
//             'topProduits': ventesDonnees['graphiques']['topProduits'] ?? [],
//             'topVendeurs': ventesDonnees['graphiques']['topVendeurs'] ?? [],
//           },
//           'alertes': {
//             'stockCritique': nombreProduitsStockCritique,
//             'stockNul': nombreProduitsStockNul,
//             'produitsCritiques': stockDonnees['produits'] != null
//                 ? (stockDonnees['produits'] as List<dynamic>)
//                     .where((p) => (p['stockTotal'] as num) <= 0)
//                     .take(5)
//                     .toList()
//                 : [],
//           },
//           'detailsParMagasin': ventesDonnees['detailsParMagasin'] ?? [],
//         }
//       };

//       return tableauBord;
//     } catch (e, stackTrace) {
//       print(
//           'Erreur lors de la génération du tableau de bord de l\'entreprise: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }

//   /// Récupère les performances des magasins et les compare
//   Future<Map<String, dynamic>> getPerformancesMagasins({
//     DateTime? dateDebut,
//     DateTime? dateFin,
//   }) async {
//     try {
//       // Définir les dates par défaut si non spécifiées
//       final DateTime now = DateTime.now();
//       final DateTime finPeriode = dateFin ?? now;
//       final DateTime debutPeriode =
//           dateDebut ?? finPeriode.subtract(Duration(days: 30));

//       // Récupérer tous les magasins actifs
//       List<Map<String, dynamic>> magasins = await getAllMagasins();

//       if (magasins.isEmpty) {
//         return {
//           'success': false,
//           'message': 'Aucun magasin actif trouvé',
//         };
//       }

//       // Structures pour stocker les données agrégées
//       List<Map<String, dynamic>> performancesMagasins = [];
//       List<Map<String, dynamic>> evolutionVentesParMagasin = [];

//       // Récupérer la synthèse des ventes
//       Map<String, dynamic> syntheseVentes = await getSyntheseVentesGlobale(
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       // Récupérer la synthèse des stocks
//       Map<String, dynamic> syntheseStock = await getSyntheseStockGlobale(
//         dateDebut: debutPeriode,
//         dateFin: finPeriode,
//       );

//       // Vérifier si les synthèses ont été récupérées avec succès
//       if (syntheseVentes['success'] != true ||
//           syntheseStock['success'] != true) {
//         return {
//           'success': false,
//           'message': 'Erreur lors de la récupération des données de base',
//         };
//       }

//       // Extraire les données
//       Map<String, dynamic> ventesDonnees = syntheseVentes['donnees'];
//       Map<String, dynamic> stockDonnees = syntheseStock['donnees'];

//       // Calcul des totaux pour référence
//       num totalVentesGlobal = ventesDonnees['totaux']['montant'] ?? 0;
//       num valeurStockGlobal = stockDonnees['totaux']['valeurTotaleStock'] ?? 0;

//       // Calculer les performances pour chaque magasin
//       for (var magasin in magasins) {
//         String magasinId = magasin['id'];
//         String magasinNom = magasin['nom'];

//         // Récupérer les KPI spécifiques pour ce magasin
//         Map<String, dynamic> kpiMagasin = await _serviceReporting.getKPI(
//           magasinId: magasinId,
//           dateDebut: debutPeriode,
//           dateFin: finPeriode,
//         );

//         // Données de ventes pour ce magasin
//         Map<String, dynamic>? detailsVentes = ventesDonnees['detailsParMagasin']
//             ?.firstWhere((details) => details['magasinId'] == magasinId,
//                 orElse: () => {'montantTotal': 0, 'nombreVentes': 0});

//         // Données de stock pour ce magasin
//         Map<String, dynamic>? detailsStock = stockDonnees['detailsParMagasin']
//             ?.firstWhere((details) => details['magasinId'] == magasinId,
//                 orElse: () => {'valeurStock': 0, 'nombreProduits': 0});

//         // Si les KPI ont été récupérés avec succès
//         if (kpiMagasin['success'] == true && kpiMagasin['donnees'] != null) {
//           Map<String, dynamic> donnees = kpiMagasin['donnees'];

//           // Calcul du pourcentage de contribution aux ventes globales
//           num montantVentes = detailsVentes?['montantTotal'] ?? 0;
//           num pourcentageVentes = totalVentesGlobal > 0
//               ? (montantVentes / totalVentesGlobal * 100)
//               : 0;

//           // Calcul du pourcentage de contribution au stock global
//           num valeurStock = detailsStock?['valeurStock'] ?? 0;
//           num pourcentageStock = valeurStockGlobal > 0
//               ? (valeurStock / valeurStockGlobal * 100)
//               : 0;

//           // Récupérer les données de performance du magasin
//           performancesMagasins.add({
//             'magasinId': magasinId,
//             'magasinNom': magasinNom,
//             'ville': magasin['ville'] ?? '',
//             'ventes': {
//               'montantTotal': montantVentes,
//               'pourcentage': pourcentageVentes.toStringAsFixed(1) + '%',
//               'nombreVentes': detailsVentes?['nombreVentes'] ?? 0,
//               'ventesQuotidiennes':
//                   donnees['ventes']?['ventesQuotidiennes']?['valeur'] ?? 0,
//               'panierMoyen': donnees['ventes']?['panierMoyen']?['valeur'] ?? 0,
//               'tendance':
//                   donnees['ventes']?['chiffreAffaires']?['tendance'] ?? '0%',
//               'tendancePositive': donnees['ventes']?['chiffreAffaires']
//                       ?['tendancePositive'] ??
//                   false,
//             },
//             'stock': {
//               'valeur': valeurStock,
//               'pourcentage': pourcentageStock.toStringAsFixed(1) + '%',
//               'tauxRotation':
//                   donnees['stock']?['tauxRotation']?['valeur'] ?? '0',
//               'pourcentageCritique':
//                   donnees['stock']?['stockCritique']?['pourcentage'] ?? '0%',
//               'nombreProduits': detailsStock?['nombreProduits'] ?? 0,
//             },
//           });

//           // Récupérer les données d'évolution des ventes sur la période
//           Map<String, dynamic> reportingVentes =
//               await _serviceReporting.getReportingVentes(
//             magasinId: magasinId,
//             dateDebut: debutPeriode,
//             dateFin: finPeriode,
//           );

//           if (reportingVentes['success'] == true &&
//               reportingVentes['donnees']?['graphiques']?['venteParJour'] !=
//                   null) {
//             List<dynamic> ventesJournalieres =
//                 reportingVentes['donnees']['graphiques']['venteParJour'];

//             // Ajouter le nom du magasin à chaque point de données
//             List<Map<String, dynamic>> ventesMagasin =
//                 ventesJournalieres.map((vente) {
//               return {
//                 'magasinId': magasinId,
//                 'magasinNom': magasinNom,
//                 'date': vente['date'],
//                 'montant': vente['montant'],
//               };
//             }).toList();

//             evolutionVentesParMagasin.addAll(ventesMagasin);
//           }
//         }
//       }

//       // Trier les magasins par ventes décroissantes
//       performancesMagasins.sort((a, b) => (b['ventes']['montantTotal'] as num)
//           .compareTo(a['ventes']['montantTotal'] as num));

//       return {
//         'success': true,
//         'donnees': {
//           'periode': {
//             'debut': debutPeriode,
//             'fin': finPeriode,
//           },
//           'performances': performancesMagasins,
//           'evolutionVentes': evolutionVentesParMagasin,
//         }
//       };
//     } catch (e, stackTrace) {
//       print('Erreur lors de la récupération des performances des magasins: $e');
//       print('Stack trace: $stackTrace');
//       return {
//         'success': false,
//         'message': 'Erreur: ${e.toString()}',
//       };
//     }
//   }
//   /// Récupère une synthèse globale des stocks à une date spécifique pour tous les magasins
// Future<Map<String, dynamic>> getSyntheseStockGlobaleADate({
//   required DateTime dateReference,
//   DateTime? dateDebut,
// }) async {
//   try {
//     // Si dateDebut n'est pas spécifiée, on utilise la date de référence moins 30 jours par défaut
//     final DateTime debutPeriode = dateDebut ?? dateReference.subtract(const Duration(days: 30));
    
//     // Récupérer tous les magasins actifs
//     List<Map<String, dynamic>> magasins = await getAllMagasins();

//     if (magasins.isEmpty) {
//       return {
//         'success': false,
//         'message': 'Aucun magasin actif trouvé',
//       };
//     }

//     // Lancer les requêtes en parallèle pour tous les magasins
//     List<Future<Map<String, dynamic>>> futures = magasins.map((magasin) => 
//       _serviceReporting.getStockMagasinADate(
//         magasinId: magasin['id'],
//         dateReference: dateReference,
//         dateDebut: debutPeriode,
//       )
//     ).toList();
    
//     List<Map<String, dynamic>> resultats = await Future.wait(futures);
    
//     // Structures pour stocker les données agrégées
//     Map<String, Map<String, dynamic>> produitsGlobaux = {};
//     Map<String, num> stockParCategorie = {};
//     List<Map<String, dynamic>> detailsStockParMagasin = [];
    
//     // Variables pour calculer les totaux
//     num valeurTotaleStock = 0;
//     int nombreProduitsTotal = 0;
//     int nombreProduitsStockCritique = 0;
//     int nombreProduitsStockNul = 0;
    
//     // Totaux des mouvements
//     num totalEntreesPendant = 0;
//     num totalSortiesPendant = 0;
//     num totalAjustementsPositifsPendant = 0;
//     num totalAjustementsNegatifsPendant = 0;
//     num totalTransfertsEntrantsPendant = 0;
//     num totalTransfertsSortantsPendant = 0;
    
//     // Agréger les résultats de tous les magasins
//     for (int i = 0; i < magasins.length; i++) {
//       var magasin = magasins[i];
//       var resultat = resultats[i];
      
//       if (resultat['success'] == true && resultat['donnees'] != null) {
//         var donnees = resultat['donnees'];
        
//         // Ajouter aux totaux
//         valeurTotaleStock += donnees['totaux']['valeurTotaleStock'] ?? 0;
//         nombreProduitsStockCritique += (donnees['totaux']['nombreProduitsStockCritique'] ?? 0) as int;
//         nombreProduitsStockNul += (donnees['totaux']['nombreProduitsStockNul'] ?? 0) as int;
        
//         // Agréger les mouvements
//         var mouvementsPendant = donnees['mouvementsPendant'];
//         if (mouvementsPendant != null) {
//           totalEntreesPendant += mouvementsPendant['entrees'] ?? 0;
//           totalSortiesPendant += mouvementsPendant['sorties'] ?? 0;
//           totalAjustementsPositifsPendant += mouvementsPendant['ajustementsPositifs'] ?? 0;
//           totalAjustementsNegatifsPendant += mouvementsPendant['ajustementsNegatifs'] ?? 0;
//           totalTransfertsEntrantsPendant += mouvementsPendant['transfertsEntrants'] ?? 0;
//           totalTransfertsSortantsPendant += mouvementsPendant['transfertsSortants'] ?? 0;
//         }
        
//         // Ajouter aux détails par magasin
//         detailsStockParMagasin.add({
//           'magasinId': magasin['id'],
//           'magasinNom': magasin['nom'],
//           'valeurStock': donnees['totaux']['valeurTotaleStock'] ?? 0,
//           'nombreProduits': donnees['totaux']['nombreProduits'] ?? 0,
//           'nombreProduitsStockCritique': donnees['totaux']['nombreProduitsStockCritique'] ?? 0,
//           'nombreProduitsStockNul': donnees['totaux']['nombreProduitsStockNul'] ?? 0,
//           'pourcentageCritique': donnees['totaux']['pourcentageCritique'] ?? '0%',
//         });
        
//         // Agréger les produits
//         List<dynamic> produits = donnees['produits'] ?? [];
//         nombreProduitsTotal += produits.length;
        
//         for (var produit in produits) {
//           String produitId = produit['id'] ?? '';
//           if (produitId.isEmpty) continue;
          
//           if (!produitsGlobaux.containsKey(produitId)) {
//             produitsGlobaux[produitId] = {
//               'id': produitId,
//               'nom': produit['nom'] ?? 'Inconnu',
//               'categorie': produit['categorie'] ?? 'Non catégorisé',
//               'unite': produit['unite'] ?? '',
//               'stockTotal': 0,
//               'valeurTotale': 0,
//               'detailsParMagasin': [],
//               'mouvementsPendant': {
//                 'entrees': 0,
//                 'sorties': 0,
//                 'ajustementsPositifs': 0,
//                 'ajustementsNegatifs': 0,
//                 'transfertsEntrants': 0,
//                 'transfertsSortants': 0,
//                 'total': 0,
//               },
//             };
//           }
          
//           // Mettre à jour les stocks totaux
//           produitsGlobaux[produitId]!['stockTotal'] = 
//               (produitsGlobaux[produitId]!['stockTotal'] as num) + 
//               (produit['stockADate'] ?? 0);
              
//           produitsGlobaux[produitId]!['valeurTotale'] = 
//               (produitsGlobaux[produitId]!['valeurTotale'] as num) + 
//               (produit['valeurStock'] ?? 0);
          
//           // Agréger les mouvements du produit
//           var produitMouvements = produit['mouvementsPendant'];
//           if (produitMouvements != null) {
//             var mouvementsGlobaux = produitsGlobaux[produitId]!['mouvementsPendant'] as Map<String, dynamic>;
//              mouvementsGlobaux['ajustementsPositifs'] = ((mouvementsGlobaux['ajustementsPositifs'] as num) + (produitMouvements['ajustementsPositifs'] ?? 0)).toInt();

//             mouvementsGlobaux['entrees'] = (mouvementsGlobaux['entrees'] as num) + (produitMouvements['entrees'] ?? 0);
//             mouvementsGlobaux['sorties'] = (mouvementsGlobaux['sorties'] as num) + (produitMouvements['sorties'] ?? 0);
//             mouvementsGlobaux['ajustementsNegatifs'] = (mouvementsGlobaux['ajustementsNegatifs'] as num) + (produitMouvements['ajustementsNegatifs'] ?? 0);
//             mouvementsGlobaux['transfertsEntrants'] = (mouvementsGlobaux['transfertsEntrants'] as num) + (produitMouvements['transfertsEntrants'] ?? 0);
//             mouvementsGlobaux['transfertsSortants'] = (mouvementsGlobaux['transfertsSortants'] as num) + (produitMouvements['transfertsSortants'] ?? 0);
//             mouvementsGlobaux['total'] = (mouvementsGlobaux['entrees'] as num) + 
//                                          (mouvementsGlobaux['transfertsEntrants'] as num) + 
//                                          (mouvementsGlobaux['ajustementsPositifs'] as num) - 
//                                          (mouvementsGlobaux['sorties'] as num) - 
//                                          (mouvementsGlobaux['transfertsSortants'] as num) - 
//                                          (mouvementsGlobaux['ajustementsNegatifs'] as num);
//           }
          
//           // Ajouter les détails par magasin
//           (produitsGlobaux[produitId]!['detailsParMagasin'] as List).add({
//             'magasinId': magasin['id'],
//             'magasinNom': magasin['nom'],
//             'stock': produit['stockADate'] ?? 0,
//             'valeur': produit['valeurStock'] ?? 0,
//             'prixAchat': produit['prixAchat'] ?? 0,
//             'prixVente': produit['prixVente'] ?? 0,
//             'estCritique': produit['estCritique'] ?? false,
//             'estNul': produit['estNul'] ?? false,
//           });
//         }
        
//         // Agréger le stock par catégorie
//         var graphiques = donnees['graphiques'];
//         if (graphiques != null && graphiques['stockParCategorie'] != null) {
//           List<dynamic> categories = graphiques['stockParCategorie'];
//           for (var categorie in categories) {
//             String nom = categorie['categorie'] ?? 'Non catégorisé';
//             num valeur = categorie['valeur'] ?? 0;
//             stockParCategorie[nom] = (stockParCategorie[nom] ?? 0) + valeur;
//           }
//         }
//       }
//     }
    
//     // Transformer les produits en liste et trier
//     List<Map<String, dynamic>> produitsListe = produitsGlobaux.values.toList();
//     produitsListe.sort((a, b) => 
//         (b['valeurTotale'] as num).compareTo(a['valeurTotale'] as num));
    
//     // Formater le stock par catégorie pour graphique
//     List<Map<String, dynamic>> stockParCategorieGraph = 
//         stockParCategorie.entries.map((entry) {
//       return {
//         'categorie': entry.key,
//         'valeur': entry.value,
//         'pourcentage': valeurTotaleStock > 0
//             ? (entry.value / valeurTotaleStock * 100).toStringAsFixed(1) + '%'
//             : '0%',
//       };
//     }).toList();
    
//     // Trier par valeur décroissante
//     stockParCategorieGraph.sort((a, b) => 
//         (b['valeur'] as num).compareTo(a['valeur'] as num));
    
//     // Résultat final
//     return {
//       'success': true,
//       'donnees': {
//         'date': dateReference,
//         'periode': {
//           'debut': debutPeriode,
//           'fin': dateReference,
//         },
//         'totaux': {
//           'valeurTotaleStock': valeurTotaleStock,
//           'nombreProduitsUniques': produitsGlobaux.length,
//           'nombreProduitsTotal': nombreProduitsTotal,
//           'nombreProduitsStockCritique': nombreProduitsStockCritique,
//           'nombreProduitsStockNul': nombreProduitsStockNul,
//         },
//         'mouvementsPendant': {
//           'entrees': totalEntreesPendant,
//           'sorties': totalSortiesPendant,
//           'ajustementsPositifs': totalAjustementsPositifsPendant,
//           'ajustementsNegatifs': totalAjustementsNegatifsPendant,
//           'transfertsEntrants': totalTransfertsEntrantsPendant,
//           'transfertsSortants': totalTransfertsSortantsPendant,
//           'total': totalEntreesPendant + 
//                    totalTransfertsEntrantsPendant + 
//                    totalAjustementsPositifsPendant - 
//                    totalSortiesPendant - 
//                    totalTransfertsSortantsPendant - 
//                    totalAjustementsNegatifsPendant,
//         },
//         'graphiques': {
//           'stockParCategorie': stockParCategorieGraph,
//         },
//         'produits': produitsListe,
//         'detailsParMagasin': detailsStockParMagasin,
//       }
//     };
//   } catch (e, stackTrace) {
//     print('Erreur lors de la récupération de la synthèse des stocks à date: $e');
//     print('Stack trace: $stackTrace');
//     return {
//       'success': false,
//       'message': 'Erreur: ${e.toString()}',
//     };
//   }
// }
// }
