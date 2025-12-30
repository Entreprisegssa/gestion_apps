// service_reporting_optimise.dart - Version restructurée
// Alignée avec les fonctions Cloud Firebase de génération de rapports

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';

class ServiceReportingOptimiseNew {
  static final ServiceReportingOptimiseNew _instance =
      ServiceReportingOptimiseNew._internal();
  factory ServiceReportingOptimiseNew() => _instance;
  ServiceReportingOptimiseNew._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // URL de la fonction Cloud et token de sécurité
  static const String _cloudFunctionUrl =
      'https://us-central1-gestion_apps-4e637.cloudfunctions.net/';
  static const String _securityToken =
      'e56f375a943f114a0b0297f7c6ad066c0fe958bec02c815342d872fc113d834d';

  // Gestionnaire de cache amélioré
  final Map<String, dynamic> _memoryCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheDefaultValidity = Duration(minutes: 15);
  static const String _cachePrefix = 'rapport_cache_';

  // Durées personnalisées selon le type de données
  static const Duration _cacheDashboardValidity = Duration(minutes: 5);
  static const Duration _cacheReportValidity = Duration(hours: 1);
  static const Duration _cacheStockValidity = Duration(hours: 4);
  static const Duration _cacheEntreesValidity = Duration(hours: 2);

  // File d'attente pour les mises à jour asynchrones
  final List<_UpdateRequest> _updateQueue = [];
  bool _isUpdating = false;
  final StreamController<String> _updateStatusController =
      StreamController<String>.broadcast();
  Stream<String> get updateStatus => _updateStatusController.stream;

  /// Initialise le service et charge le cache persistant
  Future<void> initialize() async {
    await _loadPersistedCache();

    // Vérifier si un nouveau jour a commencé et déclencher les mises à jour nécessaires
    await _checkAndTriggerDailyUpdate();

    _processDeferredUpdates();
  } // Vérifie si les rapports temporels doivent être mis à jour (changement de jour)

  Future<bool> _checkAndTriggerDailyUpdate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUpdateStr = prefs.getString('last_daily_update');
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // Convertir lastUpdate en DateTime si non-null
      final lastUpdate =
          lastUpdateStr != null ? DateTime.parse(lastUpdateStr) : null;

      // Si pas de mise à jour aujourd'hui ou première exécution
      if (lastUpdate == null || lastUpdate.isBefore(today)) {
        _updateStatusController.add(
            'Déclenchement mise à jour quotidienne des rapports temporels');

        // Liste des périodes temporelles à mettre à jour en priorité
        final periodesQuotidiennes = [
          'today',
          'yesterday',
          'day_before_yesterday',
          'current_month',
          'current_quarter',
          'current_year'
        ];

        // Déclencher la mise à jour de ces périodes avec priorité élevée
        for (final periode in periodesQuotidiennes) {
          _enqueueReportGeneration(
            _UpdateRequest(
              periodeType: periode,
              isGlobal: true,
              priority: 10, // Priorité maximale
            ),
          );
        }

        // Enregistrer la date de mise à jour
        await prefs.setString('last_daily_update', now.toIso8601String());
        return true;
      }

      return false;
    } catch (e) {
      _updateStatusController
          .add('Erreur vérification mise à jour quotidienne: $e');
      return false;
    }
  }

  /// Récupère les mouvements de stock (entrées, sorties, transferts, etc.)

// Mettre à jour la fonction existante de récupération des mouvements de stock
  Future<Map<String, dynamic>> getMouvementsStock({
    String? magasinId,
    required String periodeType,
    String? produitId,
    bool forceRefresh = false,
  }) async {
    final cacheKey =
        'mouvements-stock-${periodeType}${magasinId != null ? '-$magasinId' : ''}${produitId != null ? '-$produitId' : ''}';

    // Vérifier le cache avec validité spécifique pour les mouvements de stock
    if (!forceRefresh && _isCacheValid(cacheKey, Duration(hours: 3))) {
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController.add(
          'Récupération mouvements de stock: $periodeType${magasinId != null ? ' - $magasinId' : ''}${produitId != null ? ' - $produitId' : ''}');

      // Construire l'URL de la fonction
      String url =
          '${_cloudFunctionUrl}getMouvementsStock?periodeType=$periodeType';
      if (magasinId != null) {
        url += '&magasinId=$magasinId';
      }
      if (produitId != null) {
        url += '&produitId=$produitId';
      }

      // Appel à la fonction Cloud dédiée
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          final data = jsonResponse['mouvementsStock'] ?? {};
          await _updateCache(cacheKey, data);
          return data;
        }
      }

      throw Exception('Erreur ou format de réponse inattendu');
    } catch (e) {
      _updateStatusController
          .add('Erreur récupération mouvements de stock: $e');

      // Essayer de récupérer les mouvements depuis le rapport global
      if (magasinId == null) {
        try {
          final rapportGlobal = await getRapportGlobal(
            periodeType: periodeType,
          );

          if (rapportGlobal.isNotEmpty &&
              rapportGlobal['mouvementsStock'] != null) {
            final mouvementsData = rapportGlobal['mouvementsStock'];

            // Appliquer le filtre par produit si nécessaire
            if (produitId != null && mouvementsData['produits'] != null) {
              mouvementsData['produits'] = (mouvementsData['produits'] as List)
                  .where((p) => p['id'] == produitId)
                  .toList();
            }

            await _updateCache(cacheKey, mouvementsData);
            return mouvementsData;
          }
        } catch (_) {
          // Ignorer les erreurs de récupération de rapport
        }
      }

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      // Retourner un objet vide par défaut
      return _createEmptyMouvementsStock();
    }
  }

  /// Récupère les détails paginés des mouvements de stock pour un produit spécifique
  Future<Map<String, dynamic>> getDetailsMouvementsProduit({
    required String produitId,
    String? magasinId,
    required String periodeType,
    String?
        typeMouvement, // 'entrees', 'ventes', 'transferts_entrants', 'transferts_sortants', 'ajustements'
    int pageSize = 20,
    DocumentSnapshot? lastDocument,
    bool forceRefresh = false,
  }) async {
    try {
      _updateStatusController.add(
          'Récupération détails mouvements produit: $produitId - $periodeType');

      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}getProduitMouvements?produitId=$produitId&periodeType=$periodeType';
      if (magasinId != null) {
        url += '&magasinId=$magasinId';
      }
      if (typeMouvement != null) {
        url += '&typeMouvement=$typeMouvement';
      }
      if (lastDocument != null) {
        url += '&lastDocumentId=${lastDocument.id}';
      }
      url += '&pageSize=$pageSize';

      // Appel à la fonction Cloud
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          return {
            'produit': jsonResponse['produit'] ?? {},
            'mouvements': jsonResponse['mouvements'] ?? {},
            'parMagasin': jsonResponse['parMagasin'] ?? [],
            'statistiques': jsonResponse['statistiques'] ?? {},
          };
        }
      }

      throw Exception('Erreur ou format de réponse inattendu');
    } catch (e) {
      _updateStatusController
          .add('Erreur récupération détails mouvements produit: $e');

      // Essayer de récupérer depuis les mouvements globaux
      try {
        final mouvementsStock = await getMouvementsStock(
          periodeType: periodeType,
          produitId: produitId,
          magasinId: magasinId,
        );

        if (mouvementsStock.isNotEmpty &&
            mouvementsStock['produits'] != null &&
            (mouvementsStock['produits'] as List).isNotEmpty) {
          final produitData = (mouvementsStock['produits'] as List).first;
          return {
            'produit': {
              'id': produitData['id'],
              'nom': produitData['nom'],
              'categorie': produitData['categorie'],
            },
            'mouvements': {
              'stockInitial': produitData['stockInitial'],
              'entrees': produitData['entrees'],
              'ventes': produitData['ventes'],
              'transfertsEntrants': produitData['transfertsEntrants'],
              'transfertsSortants': produitData['transfertsSortants'],
              'ajustements': produitData['ajustements'],
              'stockFinal': produitData['stockFinal'],
            },
            'parMagasin': produitData['parMagasin'] ?? [],
            'statistiques': {},
          };
        }
      } catch (_) {
        // Ignorer les erreurs
      }

      return {
        'produit': {},
        'mouvements': {},
        'parMagasin': [],
        'statistiques': {},
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> getMouvementsStatus() async {
    final cacheKey = 'mouvements-status';

    // Cache valide pendant 15 minutes
    if (_isCacheValid(cacheKey, Duration(minutes: 15))) {
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController
          .add('Récupération statut des mouvements de stock');

      final response = await http.get(
        Uri.parse('${_cloudFunctionUrl}getMouvementsStatus'),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          final data = {
            'mouvements': jsonResponse['mouvements'] ?? [],
            'toutesLesPeriodes': jsonResponse['toutesLesPeriodes'] ?? [],
            'calculEnCours': jsonResponse['calculEnCours'] ?? false,
            'metadata': jsonResponse['metadata'] ?? {},
          };
          await _updateCache(cacheKey, data);
          return data;
        }
      }

      throw Exception('Erreur récupération statut mouvements');
    } catch (e) {
      _updateStatusController.add('Erreur récupération statut mouvements: $e');

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      return {
        'mouvements': [],
        'toutesLesPeriodes': [],
        'calculEnCours': false,
        'metadata': {'error': e.toString()},
      };
    }
  }

  Future<bool> triggerMouvementsCalculation(String periodeType) async {
    try {
      _updateStatusController
          .add('Déclenchement calcul mouvements: $periodeType');

      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getMouvementsStock?periodeType=$periodeType&forceUpdate=true'),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        // Supprimer du cache les entrées liées à cette période
        final keysToRemove = _memoryCache.keys
            .where((k) => k.startsWith('mouvements-stock-$periodeType'))
            .toList();

        for (final key in keysToRemove) {
          _memoryCache.remove(key);
          _cacheTimestamps.remove(key);
        }

        _updateStatusController
            .add('Calcul mouvements déclenché: $periodeType');
        return jsonResponse['success'] == true;
      }

      throw Exception('Erreur déclenchement calcul');
    } catch (e) {
      _updateStatusController.add('Erreur déclenchement calcul mouvements: $e');
      return false;
    }
  }

  /// Exporte les mouvements de stock au format CSV
  // Fonction d'exportation des mouvements au format CSV
  Future<String> exportMouvementsStockCSV({
    required String periodeType,
    String? magasinId,
    String? categorieId,
  }) async {
    try {
      _updateStatusController
          .add('Export CSV des mouvements de stock: $periodeType');

      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}exportMouvementsStockCSV?periodeType=$periodeType';
      if (magasinId != null) {
        url += '&magasinId=$magasinId';
      }
      if (categorieId != null) {
        url += '&categorieId=$categorieId';
      }

      // Appel à la fonction Cloud
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          return jsonResponse['csvData'] ?? '';
        }
      }

      throw Exception('Erreur lors de l\'export CSV');
    } catch (e) {
      _updateStatusController.add('Erreur export CSV: $e');
      return '';
    }
  }
  // Méthodes de conversion et formattage pour l'UI

// Méthode pour formater les données de mouvements pour l'affichage dans un tableau
// Méthode pour formater les données de mouvements pour l'affichage dans un tableau
  List<Map<String, dynamic>> formatMouvementsForTable(
      Map<String, dynamic> mouvementsData) {
    final List<Map<String, dynamic>> tableData = [];

    // S'assurer que les produits existent
    if (mouvementsData.isEmpty || mouvementsData['produits'] == null) {
      return tableData;
    }

    // Parcourir les produits et formater pour l'affichage
    for (var produit in mouvementsData['produits']) {
      tableData.add({
        'id': produit['id'],
        'nom': produit['nom'],
        'categorie': produit['categorie'] ?? 'Non catégorisé',
        'stockInitial': produit['stockInitial']['quantite'],
        'valeurInitiale': produit['stockInitial']['valeur'],
        'entrees': produit['entrees']['quantite'],
        'valeurEntrees': produit['entrees']['valeur'],
        'ventes': produit['ventes']['quantite'],
        'valeurVentes': produit['ventes']['valeur'],
        'transfertsEntrants': produit['transfertsEntrants']['quantite'],
        'transfertsSortants': produit['transfertsSortants']['quantite'],
        'ajustements': produit['ajustements']['augmentations'] -
            produit['ajustements']['diminutions'],
        'stockFinal': produit['stockFinal']['quantite'],
        'valeurFinale': produit['stockFinal']['valeur'],
        // Calcul de la variation
        'variation': produit['stockFinal']['quantite'] -
            produit['stockInitial']['quantite'],
        'variationPourcentage': produit['stockInitial']['quantite'] > 0
            ? ((produit['stockFinal']['quantite'] -
                            produit['stockInitial']['quantite']) /
                        produit['stockInitial']['quantite'] *
                        100)
                    .toStringAsFixed(1) +
                '%'
            : 'N/A',
      });
    }

    return tableData;
  }

// Méthode pour formater les données par magasin
  List<Map<String, dynamic>> formatMagasinsMouvements(
      Map<String, dynamic> mouvementsData) {
    final List<Map<String, dynamic>> magasinsData = [];

    // S'assurer que les magasins existent
    if (mouvementsData.isEmpty || mouvementsData['totauxParMagasin'] == null) {
      return magasinsData;
    }

    // Parcourir les magasins et formater pour l'affichage
    for (var magasin in mouvementsData['totauxParMagasin']) {
      magasinsData.add({
        'id': magasin['magasinId'],
        'nom': magasin['magasinNom'],
        'stockInitial': magasin['stockInitial']['quantite'],
        'valeurInitiale': magasin['stockInitial']['valeur'],
        'entrees': magasin['entrees']['quantite'],
        'valeurEntrees': magasin['entrees']['valeur'],
        'ventes': magasin['ventes']['quantite'],
        'valeurVentes': magasin['ventes']['valeur'],
        'transfertsEntrants': magasin['transfertsEntrants']['quantite'],
        'transfertsSortants': magasin['transfertsSortants']['quantite'],
        'ajustements': magasin['ajustements']['augmentations'] -
            magasin['ajustements']['diminutions'],
        'stockFinal': magasin['stockFinal']['quantite'],
        'valeurFinale': magasin['stockFinal']['valeur'],
        // Taux de rotation = ventes / stock moyen
        'tauxRotation': ((magasin['stockInitial']['quantite'] +
                        magasin['stockFinal']['quantite']) /
                    2) >
                0
            ? (magasin['ventes']['quantite'] /
                    ((magasin['stockInitial']['quantite'] +
                            magasin['stockFinal']['quantite']) /
                        2))
                .toStringAsFixed(2)
            : '0',
      });
    }

    return magasinsData;
  }

// Méthode pour extraire les données pour un graphique de l'évolution des stocks
  Map<String, dynamic> getStockEvolutionChart(
      Map<String, dynamic> mouvementsData) {
    // Vérifier que les données existent
    if (mouvementsData.isEmpty || mouvementsData['produits'] == null) {
      return {
        'labels': [],
        'datasets': [],
      };
    }

    // Trier les produits par variation de stock (décroissante)
    final produits = List.from(mouvementsData['produits']);
    produits.sort((a, b) {
      final variationA =
          a['stockFinal']['quantite'] - a['stockInitial']['quantite'];
      final variationB =
          b['stockFinal']['quantite'] - b['stockInitial']['quantite'];
      return variationB.compareTo(variationA);
    });

    // Limiter aux 10 premiers produits pour la clarté du graphique
    final topProduits = produits.take(10).toList();

    // Préparer les données du graphique
    final labels = topProduits.map((p) => p['nom']).toList();
    final stockInitial =
        topProduits.map((p) => p['stockInitial']['quantite']).toList();
    final stockFinal =
        topProduits.map((p) => p['stockFinal']['quantite']).toList();

    return {
      'labels': labels,
      'datasets': [
        {
          'label': 'Stock Initial',
          'data': stockInitial,
          'backgroundColor': 'rgba(54, 162, 235, 0.5)',
        },
        {
          'label': 'Stock Final',
          'data': stockFinal,
          'backgroundColor': 'rgba(75, 192, 192, 0.5)',
        }
      ],
    };
  }

// Méthode pour extraire les données pour un graphique circulaire des entrées/sorties
  Map<String, dynamic> getFlowChart(Map<String, dynamic> mouvementsData) {
    // Vérifier que les données existent
    if (mouvementsData.isEmpty || mouvementsData['totauxGlobaux'] == null) {
      return {
        'labels': [],
        'datasets': [],
      };
    }

    // Extraire les données du flux
    final totaux = mouvementsData['totauxGlobaux'];
    final entrees = totaux['entrees']['quantite'] ?? 0;
    final ventes = totaux['ventes']['quantite'] ?? 0;
    final transfertsEntrants = totaux['transfertsEntrants']['quantite'] ?? 0;
    final transfertsSortants = totaux['transfertsSortants']['quantite'] ?? 0;
    final ajustementsPos = totaux['ajustements']['augmentations'] ?? 0;
    final ajustementsNeg = totaux['ajustements']['diminutions'] ?? 0;

    // Préparer les données du graphique
    return {
      'labels': [
        'Entrées',
        'Ventes',
        'Transferts Entrants',
        'Transferts Sortants',
        'Ajustements +',
        'Ajustements -'
      ],
      'datasets': [
        {
          'data': [
            entrees,
            ventes,
            transfertsEntrants,
            transfertsSortants,
            ajustementsPos,
            ajustementsNeg
          ],
          'backgroundColor': [
            'rgba(75, 192, 192, 0.7)', // Entrées
            'rgba(255, 99, 132, 0.7)', // Ventes
            'rgba(54, 162, 235, 0.7)', // Transferts entrants
            'rgba(255, 159, 64, 0.7)', // Transferts sortants
            'rgba(153, 102, 255, 0.7)', // Ajustements positifs
            'rgba(201, 203, 207, 0.7)' // Ajustements négatifs
          ],
        }
      ],
    };
  }

// Méthode pour calculer les indicateurs de performance de stock
  Map<String, dynamic> calculateStockKPIs(Map<String, dynamic> mouvementsData) {
    // Vérifier que les données existent
    if (mouvementsData.isEmpty || mouvementsData['totauxGlobaux'] == null) {
      return {
        'tauxRotation': '0',
        'couvertureStock': '0 jours',
        'ratioEntreesSorties': '0',
        'variationStock': '0%',
        'indicateurs': []
      };
    }

    final totaux = mouvementsData['totauxGlobaux'];

    // Calculer le stock moyen
    final stockInitial = totaux['stockInitial']['quantite'] ?? 0;
    final stockFinal = totaux['stockFinal']['quantite'] ?? 0;
    final stockMoyen = (stockInitial + stockFinal) / 2;

    // Ventes
    final ventes = totaux['ventes']['quantite'] ?? 0;

    // Calculer le taux de rotation
    final tauxRotation = stockMoyen > 0 ? (ventes / stockMoyen) : 0;

    // Calculer la couverture de stock (en jours)
    // Estimation simple : 30 jours / taux de rotation
    final couvertureStock = tauxRotation > 0 ? 30 / tauxRotation : 0;

    // Ratio entrées / sorties
    final entrees = totaux['entrees']['quantite'] ?? 0;
    final sorties = ventes + (totaux['transfertsSortants']['quantite'] ?? 0);
    final ratioEntreesSorties = sorties > 0 ? entrees / sorties : 0;

    // Variation de stock
    final variationStock =
        stockInitial > 0 ? (stockFinal - stockInitial) / stockInitial * 100 : 0;

    // Liste d'indicateurs avec leur interprétation
    final indicateurs = [
      {
        'nom': 'Taux de rotation',
        'valeur': tauxRotation.toStringAsFixed(2),
        'interpretation':
            tauxRotation > 2 ? 'Bon' : (tauxRotation > 1 ? 'Moyen' : 'Faible'),
        'description':
            'Mesure combien de fois le stock est renouvelé durant la période'
      },
      {
        'nom': 'Couverture de stock',
        'valeur': '${couvertureStock.toStringAsFixed(1)} jours',
        'interpretation': couvertureStock < 45
            ? 'Bon'
            : (couvertureStock < 90 ? 'Moyen' : 'Élevé'),
        'description':
            'Estimation du nombre de jours de vente couverts par le stock'
      },
      {
        'nom': 'Ratio Entrées/Sorties',
        'valeur': ratioEntreesSorties.toStringAsFixed(2),
        'interpretation':
            (ratioEntreesSorties > 0.9 && ratioEntreesSorties < 1.1)
                ? 'Équilibré'
                : (ratioEntreesSorties < 0.9
                    ? 'Sous-approvisionnement'
                    : 'Sur-approvisionnement'),
        'description': 'Rapport entre les entrées et les sorties de stock'
      },
      {
        'nom': 'Variation de stock',
        'valeur': '${variationStock.toStringAsFixed(1)}%',
        'interpretation': (variationStock > -5 && variationStock < 5)
            ? 'Stable'
            : (variationStock < -5 ? 'Baisse' : 'Hausse'),
        'description': 'Évolution du niveau de stock sur la période'
      },
    ];

    return {
      'tauxRotation': tauxRotation.toStringAsFixed(2),
      'couvertureStock': '${couvertureStock.toStringAsFixed(1)} jours',
      'ratioEntreesSorties': ratioEntreesSorties.toStringAsFixed(2),
      'variationStock': '${variationStock.toStringAsFixed(1)}%',
      'indicateurs': indicateurs
    };
  }

  /// Création d'un objet mouvements de stock vide
  Map<String, dynamic> _createEmptyMouvementsStock() {
    return {
      'produits': [],
      'totauxParMagasin': [],
      'totauxGlobaux': {
        'stockInitial': {'quantite': 0, 'valeur': 0},
        'entrees': {'quantite': 0, 'valeur': 0, 'nombreBons': 0},
        'ventes': {'quantite': 0, 'valeur': 0, 'nombreFactures': 0},
        'transferts': {
          'quantiteEntrants': 0,
          'valeurEntrants': 0,
          'nombreTransfertsEntrants': 0,
          'quantiteSortants': 0,
          'valeurSortants': 0,
          'nombreTransfertsSortants': 0
        },
        'ajustements': {
          'augmentations': 0,
          'diminutions': 0,
          'nombreAjustements': 0
        },
        'stockFinal': {'quantite': 0, 'valeur': 0}
      },
      'audit': {
        'dateGeneration': DateTime.now().toIso8601String(),
        'genereePar': 'system'
      }
    };
  }

  /// Récupère la version modifiée du rapport global avec les mouvements de stock
  Future<Map<String, dynamic>> getRapportGlobalAvecMouvements({
    required String periodeType,
    bool includeMovements = true,
    bool forceRefresh = false,
  }) async {
    // D'abord récupérer le rapport global standard
    final rapport = await getRapportGlobal(
      periodeType: periodeType,
      forceRefresh: forceRefresh,
    );

    // Si les mouvements ne sont pas demandés ou sont déjà présents, renvoyer le rapport tel quel
    if (!includeMovements || rapport.containsKey('mouvementsStock')) {
      return rapport;
    }

    // Sinon, récupérer les mouvements de stock séparément
    final mouvements = await getMouvementsStock(
      periodeType: periodeType,
      forceRefresh: forceRefresh,
    );

    // Fusionner les données (créer une copie pour ne pas modifier le cache du rapport original)
    final rapportComplet = Map<String, dynamic>.from(rapport);
    rapportComplet['mouvementsStock'] = mouvements;

    return rapportComplet;
  }

  /// Charge le cache persistant depuis SharedPreferences
  Future<void> _loadPersistedCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((key) => key.startsWith(_cachePrefix));

      for (final key in keys) {
        final jsonString = prefs.getString(key);
        if (jsonString != null) {
          try {
            final data = json.decode(jsonString);
            final cacheKey = key.replaceFirst(_cachePrefix, '');
            _memoryCache[cacheKey] = data['data'];
            _cacheTimestamps[cacheKey] = DateTime.parse(data['timestamp']);
          } catch (e) {
            // Ignorer les entrées de cache corrompues
            await prefs.remove(key);
          }
        }
      }
      _updateStatusController
          .add('Cache chargé: ${_memoryCache.length} entrées');
    } catch (e) {
      _updateStatusController.add('Erreur chargement cache: $e');
    }
  }

  /// Persiste une entrée de cache
  Future<void> _persistCacheEntry(String key, dynamic data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheData = {
        'data': data,
        'timestamp': DateTime.now().toIso8601String(),
      };
      await prefs.setString('$_cachePrefix$key', json.encode(cacheData));
    } catch (e) {
      // Échec silencieux de la persistance - le cache mémoire fonctionne toujours
    }
  }

  /// Vérifie si une entrée de cache est valide
  bool _isCacheValid(String key, [Duration? validityDuration]) {
    final timestamp = _cacheTimestamps[key];
    if (timestamp == null) return false;

    final duration = validityDuration ?? _cacheDefaultValidity;
    return DateTime.now().difference(timestamp) < duration;
  }

  /// Met à jour le cache
  Future<void> _updateCache(String key, dynamic data) async {
    _memoryCache[key] = data;
    _cacheTimestamps[key] = DateTime.now();
    await _persistCacheEntry(key, data);
  }

  /// Récupère un rapport précalculé pour un magasin
  Future<Map<String, dynamic>> getRapportMagasin({
    required String magasinId,
    required String periodeType,
    bool forceRefresh = false,
  }) async {
    // Validation du type de période
    if (!_isValidPeriodType(periodeType)) {
      throw Exception('Type de période non valide: $periodeType');
    }

    final cacheKey = 'rapport-$magasinId-$periodeType';

    // Vérifier le cache (validité plus longue pour les rapports)
    if (!forceRefresh && _isCacheValid(cacheKey, _cacheReportValidity)) {
      _updateStatusController.add('Cache utilisé: $cacheKey');
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController
          .add('Récupération rapport: $magasinId - $periodeType');

      // Vérifier si c'est une période personnalisée
      final bool isPeriodePersonnalisee = periodeType.startsWith('custom_');
      final String collectionPath =
          isPeriodePersonnalisee ? 'periodes_personnalisees' : 'periodes';

      // Récupérer le rapport précalculé depuis Firestore
      final docSnapshot = await _firestore
          .collection('rapports_magasins')
          .doc(magasinId)
          .collection(collectionPath)
          .doc(periodeType)
          .get();

      if (!docSnapshot.exists) {
        // Le rapport n'existe pas, déclencher la génération
        _updateStatusController
            .add('Rapport non trouvé, génération en cours: $cacheKey');

        // Ajouter à la file d'attente avec haute priorité
        _enqueueReportGeneration(
          _UpdateRequest(
            magasinId: magasinId,
            periodeType: periodeType,
            priority: 10, // Priorité élevée
          ),
        );

        // Essayer de récupérer via l'API directement
        try {
          final directResult = await _getReportFromAPI(magasinId, periodeType);
          if (directResult.isNotEmpty) {
            await _updateCache(cacheKey, directResult);
            return directResult;
          }
        } catch (_) {
          // Si l'API échoue, continuer avec un rapport vide
        }

        // Retourner un rapport vide temporaire
        final emptyReport = _createEmptyReport(magasinId, periodeType);
        await _updateCache(cacheKey, emptyReport);
        return emptyReport;
      }

      // Le rapport existe
      final data = docSnapshot.data()!;

      // Vérifier l'âge du rapport
      final lastUpdate = data['metadata']?['derniereMiseAJour'] as Timestamp?;
      if (lastUpdate != null) {
        final age = DateTime.now().difference(lastUpdate.toDate());

        // Si le rapport est trop ancien, mettre en file d'attente pour mise à jour
        if (age.inHours > 12) {
          _updateStatusController
              .add('Rapport ancien, mise à jour déclenchée: $cacheKey');
          _enqueueReportGeneration(
            _UpdateRequest(
              magasinId: magasinId,
              periodeType: periodeType,
              priority: 5, // Priorité moyenne
            ),
          );
        }
      }

      await _updateCache(cacheKey, data);
      return data;
    } catch (e) {
      _updateStatusController.add('Erreur récupération rapport: $e');

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      // Ou créer un rapport vide
      final emptyReport = _createEmptyReport(magasinId, periodeType);
      await _updateCache(cacheKey, emptyReport);
      return emptyReport;
    }
  }

  /// Génère un rapport personnalisé pour une plage de dates spécifique
  Future<Map<String, dynamic>> genererRapportPersonnalise({
    required String magasinId,
    required DateTime dateDebut,
    required DateTime dateFin,
    bool forceRefresh = false,
  }) async {
    // Validation des dates
    if (dateFin.isBefore(dateDebut)) {
      throw Exception('La date de fin doit être après la date de début');
    }

    // Formater pour l'ID du rapport
    final startDate = dateDebut.toIso8601String().split('T')[0];
    final endDate = dateFin.toIso8601String().split('T')[0];
    final periodeType = 'custom_${startDate}_${endDate}';
    final cacheKey = 'rapport-$magasinId-$periodeType';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey, _cacheReportValidity)) {
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController.add(
          'Génération rapport personnalisé: $magasinId ($startDate - $endDate)');

      // Vérifier si le rapport existe déjà
      final docSnapshot = await _firestore
          .collection('rapports_magasins')
          .doc(magasinId)
          .collection('periodes_personnalisees')
          .doc(periodeType)
          .get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data()!;
        await _updateCache(cacheKey, data);
        return data;
      }

      // Le rapport n'existe pas, générer via l'API
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}generateCustomPeriodReport?magasinId=$magasinId&startDate=$startDate&endDate=$endDate'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (jsonResponse['success'] == true) {
          // Si le rapport est inclus directement dans la réponse
          if (jsonResponse['rapport'] != null) {
            final rapport = jsonResponse['rapport'];
            await _updateCache(cacheKey, rapport);
            return rapport;
          }

          // Sinon, essayer de récupérer le rapport nouvellement généré
          final newDocSnapshot = await _firestore
              .collection('rapports_magasins')
              .doc(magasinId)
              .collection('periodes_personnalisees')
              .doc(periodeType)
              .get();

          if (newDocSnapshot.exists) {
            final data = newDocSnapshot.data()!;
            await _updateCache(cacheKey, data);
            return data;
          }
        }
      }

      // En cas d'échec, retourner un rapport vide
      final emptyReport = _createEmptyReport(magasinId, periodeType);
      await _updateCache(cacheKey, emptyReport);
      return emptyReport;
    } catch (e) {
      _updateStatusController.add('Erreur génération rapport personnalisé: $e');

      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      final emptyReport = _createEmptyReport(magasinId, periodeType);
      await _updateCache(cacheKey, emptyReport);
      return emptyReport;
    }
  }

  /// Récupère un rapport global
  Future<Map<String, dynamic>> getRapportGlobal({
    required String periodeType,
    bool forceRefresh = false,
  }) async {
    // Validation du type de période
    if (!_isValidPeriodType(periodeType)) {
      throw Exception('Type de période non valide: $periodeType');
    }

    final cacheKey = 'rapport-global-$periodeType';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey, _cacheReportValidity)) {
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController.add('Récupération rapport global: $periodeType');

      // Récupérer le rapport global précalculé
      final docSnapshot = await _firestore
          .collection('rapports_globaux')
          .doc(periodeType)
          .get();

      if (!docSnapshot.exists) {
        // Le rapport n'existe pas, déclencher la génération
        _updateStatusController
            .add('Rapport global non trouvé, génération en cours');

        // Essayer une récupération directe via l'API
        try {
          final response = await http.get(
            Uri.parse('${_cloudFunctionUrl}getReport?periodType=$periodeType'),
            headers: {'Authorization': 'Bearer $_securityToken'},
          );

          if (response.statusCode == 200) {
            final jsonResponse = json.decode(response.body);
            if (jsonResponse['success'] == true &&
                jsonResponse['rapport'] != null) {
              final rapport = jsonResponse['rapport'];
              await _updateCache(cacheKey, rapport);
              return rapport;
            }
          }
        } catch (_) {
          // Si l'API échoue, continuer avec un rapport vide
        }

        // Déclencher la génération asynchrone
        _enqueueReportGeneration(
          _UpdateRequest(
            periodeType: periodeType,
            isGlobal: true,
            priority: 8, // Priorité élevée pour les rapports globaux
          ),
        );

        // Retourner un rapport global vide en attendant
        return _createEmptyGlobalReport(periodeType);
      }

      // Le rapport existe
      final data = docSnapshot.data()!;

      // Vérifier l'âge du rapport
      final lastUpdate = data['metadata']?['derniereMiseAJour'] as Timestamp?;
      if (lastUpdate != null) {
        final age = DateTime.now().difference(lastUpdate.toDate());

        // Si le rapport est trop ancien, mettre en file d'attente pour mise à jour
        if (age.inHours > 6) {
          _updateStatusController
              .add('Rapport global ancien, mise à jour déclenchée');
          _enqueueReportGeneration(
            _UpdateRequest(
              periodeType: periodeType,
              isGlobal: true,
              priority: 4, // Priorité moyenne
            ),
          );
        }
      }

      await _updateCache(cacheKey, data);
      return data;
    } catch (e) {
      _updateStatusController.add('Erreur récupération rapport global: $e');

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      return _createEmptyGlobalReport(periodeType);
    }
  }

  /// Récupère et écoute les mises à jour en temps réel d'un rapport
  Stream<Map<String, dynamic>> watchRapport({
    required String magasinId,
    required String periodeType,
  }) {
    // Validation du type de période
    if (!_isValidPeriodType(periodeType)) {
      throw Exception('Type de période non valide: $periodeType');
    }

    // Déterminer la collection à utiliser
    final bool isPeriodePersonnalisee = periodeType.startsWith('custom_');
    final String collectionPath =
        isPeriodePersonnalisee ? 'periodes_personnalisees' : 'periodes';
    final cacheKey = 'rapport-$magasinId-$periodeType';

    // Récupérer le rapport initial depuis le cache si disponible
    Map<String, dynamic> initialData = {};
    if (_memoryCache.containsKey(cacheKey)) {
      initialData = _memoryCache[cacheKey];
    }

    return _firestore
        .collection('rapports_magasins')
        .doc(magasinId)
        .collection(collectionPath)
        .doc(periodeType)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        // Mettre à jour le cache avec les nouvelles données
        _updateCache(cacheKey, data);
        return data;
      } else {
        // Retourner les données initiales ou un rapport vide
        return initialData.isNotEmpty
            ? initialData
            : _createEmptyReport(magasinId, periodeType);
      }
    });
  }

  /// Écoute les mises à jour en temps réel d'un rapport global
  Stream<Map<String, dynamic>> watchRapportGlobal({
    required String periodeType,
  }) {
    // Validation du type de période
    if (!_isValidPeriodType(periodeType)) {
      throw Exception('Type de période non valide: $periodeType');
    }

    final cacheKey = 'rapport-global-$periodeType';

    // Récupérer le rapport initial depuis le cache si disponible
    Map<String, dynamic> initialData = {};
    if (_memoryCache.containsKey(cacheKey)) {
      initialData = _memoryCache[cacheKey];
    }

    return _firestore
        .collection('rapports_globaux')
        .doc(periodeType)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        // Mettre à jour le cache avec les nouvelles données
        _updateCache(cacheKey, data);
        return data;
      } else {
        // Retourner les données initiales ou un rapport vide
        return initialData.isNotEmpty
            ? initialData
            : _createEmptyGlobalReport(periodeType);
      }
    });
  }

  /// Récupère les ventes journalières en temps réel
  /// Récupère les ventes journalières en temps réel avec option pour inclure les entrées
  Future<Map<String, dynamic>> getVentesJournalieres({
    required String magasinId,
    bool forceRefresh = false,
    bool includeEntrees = false, // Nouveau paramètre pour les entrées
  }) async {
    final today = DateTime.now();
    final dateStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final cacheKey = 'ventes-jour-$magasinId-$dateStr';

    // Cache avec validité très courte pour les données temps réel (5 minutes)
    if (!forceRefresh && _isCacheValid(cacheKey, Duration(minutes: 5))) {
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController
          .add('Récupération ventes journalières: $magasinId');

      // Appel à la fonction Cloud dédiée
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getRealtimeDailySales?magasinId=$magasinId'),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      Map<String, dynamic> dataToReturn = {};

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          dataToReturn = jsonResponse['data'] ?? {};
        }
      } else {
        throw Exception(
            'Erreur de récupération des ventes: ${response.statusCode}');
      }

      // Ajouter la récupération des entrées si demandé
      if (includeEntrees) {
        try {
          final entreesResponse = await http.get(
            Uri.parse(
                '${_cloudFunctionUrl}getRealtimeDailyEntrees?magasinId=$magasinId'),
            headers: {'Authorization': 'Bearer $_securityToken'},
          );

          if (entreesResponse.statusCode == 200) {
            final entreesJson = json.decode(entreesResponse.body);
            if (entreesJson['success'] == true) {
              dataToReturn['entrees'] = entreesJson['data'] ??
                  {
                    'totaux': {
                      'nombreBons': 0,
                      'valeurTotale': 0,
                      'quantiteTotale': 0
                    },
                    'derniers_bons': []
                  };
            }
          }
        } catch (e) {
          _updateStatusController
              .add('Erreur récupération entrées journalières: $e');
          // Continuer avec des données d'entrées vides
          dataToReturn['entrees'] = {
            'totaux': {'nombreBons': 0, 'valeurTotale': 0, 'quantiteTotale': 0},
            'derniers_bons': []
          };
        }
      }

      // Mettre en cache le résultat complet
      await _updateCache(cacheKey, dataToReturn);
      return dataToReturn;
    } catch (e) {
      _updateStatusController
          .add('Erreur récupération ventes journalières: $e');

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      // Sinon, essayer de récupérer depuis un rapport today
      try {
        final rapport = await getRapportMagasin(
          magasinId: magasinId,
          periodeType: 'today',
        );

        Map<String, dynamic> resultat = {};

        if (rapport.isNotEmpty && rapport['ventes'] != null) {
          resultat['ventes'] = {
            'totaux': rapport['ventes']['totaux'] ?? {},
            'top_produits':
                rapport['ventes']['graphiques']['topProduits'] ?? [],
          };
        }

        // Ajouter les entrées si demandé
        if (includeEntrees &&
            rapport.isNotEmpty &&
            rapport['entrees'] != null) {
          resultat['entrees'] = {
            'totaux': rapport['entrees']['totaux'] ?? {},
            'derniers_bons':
                [], // Les rapports précalculés n'incluent pas cette information
          };
        }

        return resultat;
      } catch (_) {
        // Ignorer les erreurs de récupération de rapport
      }

      // Retourner un objet vide par défaut
      Map<String, dynamic> defaultResult = {
        'ventes': {
          'montant': 0,
          'nombreVentes': 0,
        },
        'top_produits': [],
      };

      // Ajouter les entrées vides si demandé
      if (includeEntrees) {
        defaultResult['entrees'] = {
          'totaux': {'nombreBons': 0, 'valeurTotale': 0, 'quantiteTotale': 0},
          'derniers_bons': []
        };
      }

      return defaultResult;
    }
  }

  /// Récupère la liste des périodes disponibles
  Future<List<Map<String, String>>> getPeriodesDisponibles() async {
    final cacheKey = 'periodes-disponibles';

    // Cache avec longue validité pour les périodes standards (24 heures)
    if (_isCacheValid(cacheKey, Duration(hours: 24))) {
      return List<Map<String, String>>.from(_memoryCache[cacheKey] ?? []);
    }

    try {
      // Récupérer depuis l'API
      final response = await http.get(
        Uri.parse('${_cloudFunctionUrl}getAvailablePeriods'),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true &&
            jsonResponse['periodes'] != null) {
          final List<dynamic> periodes = jsonResponse['periodes'];
          final formattedPeriodes = periodes
              .map((p) => {
                    'type': p['type'] as String,
                    'label': p['label'] as String,
                  })
              .toList();

          await _updateCache(cacheKey, formattedPeriodes);
          return List<Map<String, String>>.from(formattedPeriodes);
        }
      }

      // Si l'API échoue, utiliser les périodes par défaut
      return _getDefaultPeriodes();
    } catch (e) {
      _updateStatusController.add('Erreur récupération périodes: $e');

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return List<Map<String, String>>.from(_memoryCache[cacheKey] ?? []);
      }

      // Ou les périodes par défaut
      return _getDefaultPeriodes();
    }
  }

  /// Périodes par défaut si l'API n'est pas disponible
  List<Map<String, String>> _getDefaultPeriodes() {
    return [
      {'type': 'today', 'label': "Aujourd'hui"},
      {'type': 'yesterday', 'label': 'Hier'},
      {'type': 'last_7_days', 'label': '7 derniers jours'},
      {'type': 'last_30_days', 'label': '30 derniers jours'},
      {'type': 'current_month', 'label': 'Mois en cours'},
      {'type': 'previous_month', 'label': 'Mois précédent'},
      {'type': 'current_year', 'label': 'Année en cours'},
      {'type': 'previous_year', 'label': 'Année précédente'},
    ];
  }

  /// Vérifie si un type de période est valide
  bool _isValidPeriodType(String periodeType) {
    // Les périodes personnalisées commencent par 'custom_'
    if (periodeType.startsWith('custom_')) {
      // Vérifier le format custom_YYYY-MM-DD_YYYY-MM-DD
      final parts = periodeType.replaceFirst('custom_', '').split('_');
      return parts.length == 2 &&
          _isValidDateFormat(parts[0]) &&
          _isValidDateFormat(parts[1]);
    }

    // Liste des périodes standards
    final periodesStandards = [
      'today',
      'yesterday',
      'day_before_yesterday',
      'last_3_days',
      'last_5_days',
      'last_7_days',
      'last_15_days',
      'last_30_days',
      'last_90_days',
      'last_180_days',
      'last_365_days',
      'last_730_days',
      'last_1095_days',
      'current_month',
      'previous_month',
      'current_quarter',
      'previous_quarter',
      'current_year',
      'previous_year'
    ];

    return periodesStandards.contains(periodeType);
  }

  /// Vérifie si une chaîne est au format YYYY-MM-DD
  bool _isValidDateFormat(String date) {
    final regex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (!regex.hasMatch(date)) return false;

    try {
      final parts = date.split('-');
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final day = int.parse(parts[2]);

      // Vérifier si la date est valide
      if (year < 2000 || year > 2100) return false;
      if (month < 1 || month > 12) return false;
      if (day < 1 || day > 31) return false;

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Récupère les détails paginés (ventes, transferts, entrées, etc.)
  Future<Map<String, dynamic>> getDetailsPagines({
    required String magasinId,
    required String detailType,
    DateTime? dateDebut,
    DateTime? dateFin,
    int pageSize = 50,
    DocumentSnapshot? lastDocument,
  }) async {
    try {
      final debut = dateDebut ?? DateTime.now().subtract(Duration(days: 30));
      final fin = dateFin ?? DateTime.now();

      Query query;

      switch (detailType) {
        case 'ventes':
          query = _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('ventes')
              .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(debut))
              .where('date', isLessThanOrEqualTo: Timestamp.fromDate(fin))
              .where('annule', isEqualTo: false)
              .orderBy('date', descending: true)
              .limit(pageSize);
          break;
        case 'transferts_recus':
          query = _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('transferts_recus')
              .where('dateTransfert',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(debut))
              .where('dateTransfert',
                  isLessThanOrEqualTo: Timestamp.fromDate(fin))
              .orderBy('dateTransfert', descending: true)
              .limit(pageSize);
          break;
        case 'transferts_realises':
          query = _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('transferts_realises')
              .where('dateTransfert',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(debut))
              .where('dateTransfert',
                  isLessThanOrEqualTo: Timestamp.fromDate(fin))
              .orderBy('dateTransfert', descending: true)
              .limit(pageSize);
          break;
        case 'entrees_stock': // Ajout du support pour les entrées de stock
          query = _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('entrees_stock')
              .where('dateCreation',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(debut))
              .where('dateCreation',
                  isLessThanOrEqualTo: Timestamp.fromDate(fin))
              .orderBy('dateCreation', descending: true)
              .limit(pageSize);
          break;
        default:
          throw Exception(
              'Type de détail non supporté pour la pagination: $detailType');
      }

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      final snapshot = await query.get();

      return {
        'documents': snapshot.docs
            .map((doc) => {
                  'id': doc.id,
                  'data': doc.data(),
                })
            .toList(),
        'lastDocument': snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        'hasMore': snapshot.docs.length == pageSize,
      };
    } catch (e) {
      _updateStatusController.add('Erreur récupération détails paginés: $e');
      return {
        'documents': [],
        'lastDocument': null,
        'hasMore': false,
        'error': e.toString(),
      };
    }
  }

  /// Récupère les notifications de rapports
  Future<List<Map<String, dynamic>>> getReportNotifications({
    String? magasinId,
    bool forceRefresh = false,
  }) async {
    final cacheKey = 'notifications-${magasinId ?? 'global'}';

    // Cache avec validité courte pour les notifications (15 minutes)
    if (!forceRefresh && _isCacheValid(cacheKey, Duration(minutes: 15))) {
      return List<Map<String, dynamic>>.from(_memoryCache[cacheKey] ?? []);
    }

    try {
      // Construire l'URL
      String url = '${_cloudFunctionUrl}getReportNotifications';
      if (magasinId != null) {
        url += '?magasinId=$magasinId';
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true &&
            jsonResponse['notifications'] != null) {
          final notifications = jsonResponse['notifications'];
          await _updateCache(cacheKey, notifications);
          return List<Map<String, dynamic>>.from(notifications);
        }
      }

      // Si l'API échoue, retourner une liste vide
      return [];
    } catch (e) {
      _updateStatusController.add('Erreur récupération notifications: $e');

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return List<Map<String, dynamic>>.from(_memoryCache[cacheKey] ?? []);
      }

      return [];
    }
  }

  /// Gestion de la file d'attente des mises à jour
  void _enqueueReportGeneration(_UpdateRequest request) {
    // Éviter les doublons
    final existingIndex = _updateQueue.indexWhere((item) =>
        item.magasinId == request.magasinId &&
        item.periodeType == request.periodeType &&
        item.isGlobal == request.isGlobal);

    if (existingIndex >= 0) {
      // Mettre à jour la priorité si la nouvelle requête est plus prioritaire
      if (request.priority > _updateQueue[existingIndex].priority) {
        _updateQueue[existingIndex] = request;
      }
      return;
    }

    // Ajouter la requête à la file d'attente
    _updateQueue.add(request);

    // Démarrer le traitement si ce n'est pas déjà en cours
    if (!_isUpdating) {
      _processDeferredUpdates();
    }
  }

  /// Traitement asynchrone des mises à jour en file d'attente
  Future<void> _processDeferredUpdates() async {
    if (_isUpdating || _updateQueue.isEmpty) return;

    _isUpdating = true;
    _updateStatusController
        .add('Traitement ${_updateQueue.length} mises à jour en attente');

    try {
      // Trier par priorité décroissante
      _updateQueue.sort((a, b) => b.priority.compareTo(a.priority));

      while (_updateQueue.isNotEmpty) {
        final request = _updateQueue.removeAt(0);
        await _processUpdateRequest(request);

        // Pause entre les requêtes pour éviter de surcharger l'API
        await Future.delayed(Duration(seconds: 2));
      }
    } catch (e) {
      _updateStatusController.add('Erreur traitement file d\'attente: $e');
    } finally {
      _isUpdating = false;

      // Vérifier s'il y a de nouvelles requêtes ajoutées pendant le traitement
      if (_updateQueue.isNotEmpty) {
        // Attendre un peu avant de recommencer
        await Future.delayed(Duration(seconds: 5));
        _processDeferredUpdates();
      }
    }
  }

  /// Traitement d'une requête de mise à jour individuelle
  Future<void> _processUpdateRequest(_UpdateRequest request) async {
    try {
      if (request.isGlobal) {
        _updateStatusController
            .add('Mise à jour rapport global: ${request.periodeType}');
        await _callGenerateGlobalReport(request.periodeType);
      } else if (request.periodeType.startsWith('custom_')) {
        final periodeParts =
            request.periodeType.replaceFirst('custom_', '').split('_');
        if (periodeParts.length == 2) {
          _updateStatusController.add(
              'Mise à jour rapport personnalisé: ${request.magasinId} - ${request.periodeType}');
          await _callGenerateCustomReport(
              request.magasinId!, periodeParts[0], periodeParts[1]);
        }
      } else {
        _updateStatusController.add(
            'Mise à jour rapport standard: ${request.magasinId} - ${request.periodeType}');
        await _callGenerateReport(request.magasinId!, request.periodeType);
      }
    } catch (e) {
      _updateStatusController
          .add('Erreur traitement requête ${request.periodeType}: $e');
    }
  }

  /// Appel à l'API pour générer un rapport standard
  Future<void> _callGenerateReport(String magasinId, String periodeType) async {
    final response = await http.get(
      Uri.parse(
          '${_cloudFunctionUrl}generatePrecalculatedReports?magasinId=$magasinId&periodType=$periodeType'),
      headers: {'Authorization': 'Bearer $_securityToken'},
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur génération rapport: ${response.body}');
    }
  }

  /// Appel à l'API pour générer un rapport global
  Future<void> _callGenerateGlobalReport(String periodeType) async {
    final response = await http.get(
      Uri.parse(
          '${_cloudFunctionUrl}generatePrecalculatedReports?periodType=$periodeType'),
      headers: {'Authorization': 'Bearer $_securityToken'},
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur génération rapport global: ${response.body}');
    }
  }

  /// Appel à l'API pour générer un rapport personnalisé
  Future<void> _callGenerateCustomReport(
      String magasinId, String startDate, String endDate) async {
    final response = await http.get(
      Uri.parse(
          '${_cloudFunctionUrl}generateCustomPeriodReport?magasinId=$magasinId&startDate=$startDate&endDate=$endDate'),
      headers: {'Authorization': 'Bearer $_securityToken'},
    );

    if (response.statusCode != 200) {
      throw Exception(
          'Erreur génération rapport personnalisé: ${response.body}');
    }
  }

  /// Récupération directe d'un rapport via l'API
  Future<Map<String, dynamic>> _getReportFromAPI(
      String magasinId, String periodeType) async {
    final response = await http.get(
      Uri.parse(
          '${_cloudFunctionUrl}getReport?magasinId=$magasinId&periodType=$periodeType'),
      headers: {'Authorization': 'Bearer $_securityToken'},
    );

    if (response.statusCode == 200) {
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true && jsonResponse['rapport'] != null) {
        return jsonResponse['rapport'];
      }
    }

    return {};
  }

  /// Création d'un rapport vide temporaire
  Map<String, dynamic> _createEmptyReport(
      String magasinId, String periodeType) {
    DateTime dateDebut, dateFin;

    if (periodeType.startsWith('custom_')) {
      final parts = periodeType.replaceFirst('custom_', '').split('_');
      if (parts.length == 2) {
        try {
          dateDebut = DateTime.parse(parts[0]);
          dateFin = DateTime.parse(parts[1]);
        } catch (_) {
          dateDebut = DateTime.now().subtract(Duration(days: 30));
          dateFin = DateTime.now();
        }
      } else {
        dateDebut = DateTime.now().subtract(Duration(days: 30));
        dateFin = DateTime.now();
      }
    } else {
      // Dates standards selon le type de période
      switch (periodeType) {
        case 'today':
          dateDebut = DateTime.now();
          dateFin = DateTime.now();
          break;
        case 'yesterday':
          dateDebut = DateTime.now().subtract(Duration(days: 1));
          dateFin = DateTime.now().subtract(Duration(days: 1));
          break;
        case 'last_7_days':
          dateDebut = DateTime.now().subtract(Duration(days: 7));
          dateFin = DateTime.now();
          break;
        case 'last_30_days':
          dateDebut = DateTime.now().subtract(Duration(days: 30));
          dateFin = DateTime.now();
          break;
        default:
          dateDebut = DateTime.now().subtract(Duration(days: 30));
          dateFin = DateTime.now();
      }
    }

    return {
      'metadata': {
        'magasinId': magasinId,
        'periodeType': periodeType,
        'dateDebut': dateDebut,
        'dateFin': dateFin,
        'derniereMiseAJour': DateTime.now(),
        'status': 'pending',
        'version': '3.0',
      },
      'ventes': {
        'totaux': {
          'montant': 0,
          'nombreVentes': 0,
          'nombreProduits': 0,
          'moyenneVentesParJour': 0,
          'moyenneMontantParVente': 0,
          'moyenneProduitParVente': 0,
        },
        'graphiques': {
          'ventesParJour': [],
          'ventesParHeure': [],
          'ventesParJourSemaine': [],
          'topProduits': [],
          'topVendeurs': [],
          'ventesParCategorie': [],
        },
      },
      'stock': {
        'totaux': {
          'valeurTotaleStock': 0,
          'nombreProduits': 0,
          'nombreProduitsStockCritique': 0,
          'nombreProduitsStockNul': 0,
          'pourcentageCritique': '0%',
        },
        'graphiques': {
          'stockParCategorie': [],
        },
        'produits': [],
      },
      'transferts': {
        'entrants': {
          'total': 0,
          'produits': [],
          'transferts': [],
          'magasinsOrigines': [],
        },
        'sortants': {
          'total': 0,
          'produits': [],
          'transferts': [],
          'magasinsDestinations': [],
        },
        'parJour': [],
      },
      'entrees': {
        'totaux': {
          'nombreBons': 0,
          'quantiteTotale': 0,
          'valeurTotale': 0,
          'moyenneParBon': 0
        },
        'graphiques': {
          'entreesParJour': [],
          'topProduits': [],
          'fournisseurs': [],
          'entreesParCategorie': []
        }
      },
      'ajustements': {
        'total': 0,
        'totaux': {
          'augmentation': 0,
          'diminution': 0,
        },
        'parProduit': [],
        'parMotif': [],
        'parJour': [],
        'ajustements': [],
      },
      'vendeurs': [],
      'kpi': {
        'chiffreAffaires': {
          'valeur': 0,
          'tendance': '0%',
          'tendancePositive': false,
        },
        'entrees': {
          'valeur': 0,
          'quantite': 0,
          'nombreBons': 0,
          'tendanceValeur': '0%',
          'tendanceQuantite': '0%',
          'tendancePositiveValeur': false,
          'tendancePositiveQuantite': false,
          'ratioEntreesVentes': '0'
        },
        'nombreVentes': {
          'valeur': 0,
          'tendance': '0%',
          'tendancePositive': false,
        },
        'panierMoyen': {
          'valeur': 0,
          'tendance': '0%',
          'tendancePositive': false,
        },
        'ventesQuotidiennes': {
          'valeur': 0,
        },
        'valorisationStock': {
          'valeur': 0,
          'pourcentageCritique': '0%',
        },
        'tauxRotation': {
          'valeur': '0',
        },
        'transferts': {
          'entrants': 0,
          'sortants': 0,
          'balance': 0,
        },
        'ajustements': {
          'total': 0,
          'augmentations': 0,
          'diminutions': 0,
          'balance': 0,
        },
        'productivite': {
          'venteParProduit': '0',
          'nombreProduitsMoyenParVente': 0,
        },
      },
    };
  }

  /// Création d'un rapport global vide temporaire
  Map<String, dynamic> _createEmptyGlobalReport(String periodeType) {
    DateTime dateDebut, dateFin;

    // Dates standards selon le type de période (mêmes règles que _createEmptyReport)
    switch (periodeType) {
      case 'today':
        dateDebut = DateTime.now();
        dateFin = DateTime.now();
        break;
      case 'yesterday':
        dateDebut = DateTime.now().subtract(Duration(days: 1));
        dateFin = DateTime.now().subtract(Duration(days: 1));
        break;
      case 'last_7_days':
        dateDebut = DateTime.now().subtract(Duration(days: 7));
        dateFin = DateTime.now();
        break;
      case 'last_30_days':
        dateDebut = DateTime.now().subtract(Duration(days: 30));
        dateFin = DateTime.now();
        break;
      default:
        dateDebut = DateTime.now().subtract(Duration(days: 30));
        dateFin = DateTime.now();
    }

    return {
      'metadata': {
        'periodeType': periodeType,
        'dateDebut': dateDebut,
        'dateFin': dateFin,
        'derniereMiseAJour': DateTime.now(),
        'nombreMagasins': 0,
        'version': '3.0',
        'status': 'pending',
      },
      'totaux': {
        'ventes': {
          'montant': 0,
          'nombreVentes': 0,
          'nombreProduits': 0,
          'panierMoyen': 0,
        },
        'entrees': {'valeur': 0, 'quantite': 0, 'nombreBons': 0},
        'stock': {
          'valeur': 0,
          'nombreProduitsTotal': 0,
          'nombreProduitsStockCritique': 0,
          'nombreProduitsStockNul': 0,
        },
        'transferts': {
          'entrants': 0,
          'sortants': 0,
        },
        'ajustements': {
          'total': 0,
          'augmentations': 0,
          'diminutions': 0,
        },
      },
      'performances': [],
      'graphiques': {
        'evolutionVentesGlobale': [],
        'ventesParMagasin': [],
        'ventesParJourSemaine': [],
        'ventesParHeure': [],
        'stockParCategorie': [],
        'topProduitsGlobal': [],
        'topVendeursGlobal': [],
        'topFournisseursGlobal': [],
      },
      'detailsParMagasin': [],
    };
  }

  /// Création d'un objet détail d'entrées vide
  Map<String, dynamic> _createEmptyEntreesDetail() {
    return {
      'totaux': {
        'nombreBons': 0,
        'quantiteTotale': 0,
        'valeurTotale': 0,
        'moyenneParBon': 0
      },
      'graphiques': {
        'entreesParJour': [],
        'topProduits': [],
        'fournisseurs': [],
        'entreesParCategorie': []
      },
      'bons': []
    };
  }

  /// Récupère le ratio entrées/ventes pour le tableau de bord
  Future<double> getEntreesVentesRatio({
    required String magasinId,
    String periodeType = 'last_30_days',
  }) async {
    try {
      final rapport = await getRapportMagasin(
        magasinId: magasinId,
        periodeType: periodeType,
      );

      if (rapport.isEmpty ||
          rapport['kpi'] == null ||
          rapport['kpi']['entrees'] == null) {
        return 0.0;
      }

      // Tenter de récupérer le ratio depuis les KPIs
      final ratioStr =
          rapport['kpi']['entrees']['ratioEntreesVentes']?.toString() ?? '0';
      return double.tryParse(ratioStr) ?? 0.0;
    } catch (e) {
      _updateStatusController
          .add('Erreur récupération ratio entrées/ventes: $e');
      return 0.0;
    }
  }

  /// Nettoie le cache complet
  Future<void> clearCache() async {
    _memoryCache.clear();
    _cacheTimestamps.clear();
    _updateQueue.clear();

    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) => key.startsWith(_cachePrefix));
    for (final key in keys) {
      await prefs.remove(key);
    }

    _updateStatusController.add('Cache entièrement nettoyé');
  }

  /// Précharge les rapports essentiels pour plusieurs magasins
  Future<void> preloadEssentialReports(List<String> magasinIds) async {
    _updateStatusController.add(
        'Préchargement des rapports essentiels pour ${magasinIds.length} magasins');

    // Périodes importantes à précharger
    final periodes = [
      'today',
      'yesterday',
      'last_7_days',
      'last_30_days',
      'current_month'
    ];

    // Précharger le rapport global
    getRapportGlobal(periodeType: 'last_30_days').catchError((e) =>
        _updateStatusController.add('Erreur préchargement rapport global: $e'));

    // Précharger les rapports par magasin en parallèle avec concurrence limitée
    final futures = <Future>[];

    for (final magasinId in magasinIds) {
      for (final periode in periodes) {
        // Limiter à 3 requêtes en parallèle
        if (futures.length >= 3) {
          await Future.any(futures);
          futures.removeWhere((f) => f.isCompleted);
        }

        final future = getRapportMagasin(
          magasinId: magasinId,
          periodeType: periode,
        ).catchError((e) => _updateStatusController
            .add('Erreur préchargement $magasinId - $periode: $e'));

        futures.add(future);
      }
    }

    // Attendre que toutes les requêtes en cours se terminent
    await Future.wait(futures);
    _updateStatusController.add('Préchargement terminé');
  }

  /// Déclenche une mise à jour manuelle de tous les rapports
  Future<bool> triggerReportUpdate() async {
    try {
      _updateStatusController
          .add('Déclenchement mise à jour globale des rapports');

      final response = await http.post(
        Uri.parse('${_cloudFunctionUrl}generatePrecalculatedReports'),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final success = data['success'] ?? false;

        if (success) {
          _updateStatusController
              .add('Mise à jour globale déclenchée avec succès');

          // Vider le cache pour forcer le rechargement lors de la prochaine requête
          await clearCache();
        } else {
          _updateStatusController.add(
              'Échec mise à jour globale: ${data['error'] ?? 'Raison inconnue'}');
        }

        return success;
      }

      _updateStatusController
          .add('Échec mise à jour globale: Code ${response.statusCode}');
      return false;
    } catch (e) {
      _updateStatusController.add('Erreur déclenchement mise à jour: $e');
      return false;
    }
  }

  /// Déclenche une mise à jour des rapports de manière non-bloquante
  /// Cette méthode retourne immédiatement sans attendre la réponse
  void triggerReportUpdateNonBlocking() {
    // Lance la mise à jour en arrière-plan sans attendre la complétion
    Future<void>.microtask(() async {
      try {
        await triggerReportUpdate();
        _updateStatusController
            .add('Mise à jour des rapports lancée en arrière-plan');
      } catch (e) {
        _updateStatusController.add(
            'Erreur lors de la mise à jour des rapports en arrière-plan: $e');
        // L'erreur est capturée en arrière-plan et n'affecte pas l'interface utilisateur
      }
    });
  }

  /// Récupère les données d'entrées en stock détaillées
  /// Récupère les données d'entrées en stock détaillées
  Future<Map<String, dynamic>> getEntreesStockDetail({
    required String magasinId,
    required String periodeType,
    bool forceRefresh = false,
  }) async {
    final cacheKey = 'entrees-detail-$magasinId-$periodeType';

    // Vérifier le cache avec validité spécifique pour les entrées
    if (!forceRefresh && _isCacheValid(cacheKey, _cacheEntreesValidity)) {
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController
          .add('Récupération détails entrées: $magasinId - $periodeType');

      // Appel à la fonction Cloud dédiée
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getEntreesStockReport?magasinId=$magasinId&periodType=$periodeType'),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          final data = jsonResponse['result'] ?? {};
          await _updateCache(cacheKey, data);
          return data;
        }
      }

      throw Exception('Erreur ou format de réponse inattendu');
    } catch (e) {
      _updateStatusController.add('Erreur récupération détails entrées: $e');

      // Tenter de récupérer depuis le rapport complet si disponible
      try {
        final rapport = await getRapportMagasin(
          magasinId: magasinId,
          periodeType: periodeType,
        );

        if (rapport.isNotEmpty && rapport['entrees'] != null) {
          return rapport['entrees'];
        }
      } catch (_) {
        // Ignorer les erreurs de récupération de rapport
      }

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      // Retourner un objet vide par défaut
      return _createEmptyEntreesDetail();
    }
  }

  /// Récupère les statistiques des fournisseurs
  Future<Map<String, dynamic>> getFournisseursStats({
    required String magasinId,
    String? periodeType,
    bool forceRefresh = false,
  }) async {
    final period = periodeType ?? 'last_90_days';
    final cacheKey = 'fournisseurs-stats-$magasinId-$period';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey, Duration(hours: 6))) {
      return _memoryCache[cacheKey] ?? {};
    }

    try {
      _updateStatusController
          .add('Récupération stats fournisseurs: $magasinId - $period');

      // Appel à la fonction Cloud
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getFournisseursStats?magasinId=$magasinId&periodeType=$period'),
        headers: {'Authorization': 'Bearer $_securityToken'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['success'] == true) {
          final data = jsonResponse['fournisseurs'] ?? [];
          final result = {
            'fournisseurs': data,
            'metadata': jsonResponse['metadata'] ?? {},
          };
          await _updateCache(cacheKey, result);
          return result;
        }
      }

      throw Exception('Erreur ou format de réponse inattendu');
    } catch (e) {
      _updateStatusController.add('Erreur récupération stats fournisseurs: $e');

      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      // Ou retourner un objet vide par défaut
      return {
        'fournisseurs': [],
        'metadata': {
          'magasinId': magasinId,
          'nombreFournisseurs': 0,
        },
      };
    }
  }

  /// Ajouter le support pour la pagination des entrées de stock
  /// dans la fonction getDetailsPagines existante
}

/// Classe interne pour les requêtes de mise à jour
class _UpdateRequest {
  final String? magasinId;
  final String periodeType;
  final bool isGlobal;
  final int priority; // 0-10, 10 étant la plus haute priorité

  _UpdateRequest({
    this.magasinId,
    required this.periodeType,
    this.isGlobal = false,
    this.priority = 5,
  });
}

/// Extension pour vérifier si un Future est complété
extension FutureExtension<T> on Future<T> {
  bool get isCompleted {
    bool isCompleted = false;
    this.then((_) => isCompleted = true).catchError((_) => isCompleted = true);
    return isCompleted;
  }
}
