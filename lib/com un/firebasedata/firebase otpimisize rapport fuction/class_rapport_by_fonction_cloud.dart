// service_reporting_optimise.dart - Version complète
// avec support pour toutes les fonctions cloud Firebase

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ServiceReportingOptimise {
  static final ServiceReportingOptimise _instance =
      ServiceReportingOptimise._internal();
  factory ServiceReportingOptimise() => _instance;
  ServiceReportingOptimise._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // URL de votre fonction Cloud (à remplacer par votre URL)
  static const String _cloudFunctionUrl =
      'https://us-central1-gestion_apps-4e637.cloudfunctions.net/';
  static const String _securityToken =
      'e56f375a943f114a0b0297f7c6ad066c0fe958bec02c815342d872fc113d834d'; // À remplacer par votre token

  // Cache avec persistance
  Map<String, Map<String, dynamic>> _memoryCache = {};
  Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheValidity = Duration(minutes: 15);
  static const String _cachePrefix = 'rapport_cache_';

  // File d'attente pour les mises à jour en arrière-plan
  final List<String> _updateQueue = [];
  bool _isUpdating = false;

  /// Initialise le service et charge le cache persistant
  Future<void> initialize() async {
    await _loadPersistedCache();
  }

  /// Charge le cache persistant depuis SharedPreferences
  Future<void> _loadPersistedCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys().where((key) => key.startsWith(_cachePrefix));

      for (final key in keys) {
        final jsonString = prefs.getString(key);
        if (jsonString != null) {
          final data = json.decode(jsonString);
          final cacheKey = key.replaceFirst(_cachePrefix, '');
          _memoryCache[cacheKey] = Map<String, dynamic>.from(data['data']);
          _cacheTimestamps[cacheKey] = DateTime.parse(data['timestamp']);
        }
      }
      print('Cache persistant chargé: ${_memoryCache.length} entrées');
    } catch (e) {
      print('Erreur chargement cache persistant: $e');
    }
  }

  /// Persiste une entrée de cache
  Future<void> _persistCacheEntry(String key, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheData = {
        'data': data,
        'timestamp': DateTime.now().toIso8601String(),
      };
      await prefs.setString('$_cachePrefix$key', json.encode(cacheData));
    } catch (e) {
      print('Erreur persistance cache: $e');
    }
  }

  /// Récupère un rapport précalculé pour un magasin avec gestion améliorée
  Future<Map<String, dynamic>> getRapportMagasin({
    required String magasinId,
    String periodeType = 'last_30_days',
    bool forceRefresh = false,
  }) async {
    final cacheKey = '$magasinId-$periodeType';

    // Vérifier le cache mémoire et persistant
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Déterminer si c'est une période personnalisée
      final bool isPeriodePersonnalisee = periodeType.startsWith('custom_');
      final String collectionPath =
          isPeriodePersonnalisee ? 'periodes_personnalisees' : 'periodes';

      // Récupérer le rapport précalculé
      final docSnapshot = await _firestore
          .collection('rapports_magasins')
          .doc(magasinId)
          .collection(collectionPath)
          .doc(periodeType)
          .get();

      if (!docSnapshot.exists) {
        // Ajouter à la file d'attente pour génération
        _enqueueReportGeneration(magasinId, periodeType);

        // Retourner un rapport vide temporaire
        return _createEmptyReport(magasinId, periodeType);
      }

      final data = docSnapshot.data()!;

      // Vérifier l'âge du rapport
      final lastUpdate = data['metadata']?['derniereMiseAJour'] as Timestamp?;
      if (lastUpdate != null) {
        final age = DateTime.now().difference(lastUpdate.toDate());
        if (age.inHours > 6) {
          // Ajouter à la file d'attente pour mise à jour
          _enqueueReportGeneration(magasinId, periodeType);
        }
      }

      await _updateCache(cacheKey, data);
      return data;
    } catch (e) {
      print('Erreur récupération rapport magasin: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      rethrow;
    }
  }

  /// Génère un rapport personnalisé pour une période spécifique
  Future<Map<String, dynamic>> genererRapportPersonnalise({
    required String magasinId,
    required DateTime dateDebut,
    required DateTime dateFin,
    bool forceRefresh = false,
  }) async {
    final startDate = dateDebut.toIso8601String().split('T')[0];
    final endDate = dateFin.toIso8601String().split('T')[0];
    final periodeType = 'custom_${startDate}_${endDate}';
    final cacheKey = '$magasinId-$periodeType';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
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

      print(
          'Génération d\'un nouveau rapport personnalisé: $periodeType pour $magasinId');

      // Si le rapport n'existe pas, déclencher la génération
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}generateCustomPeriodReport?magasinId=$magasinId&startDate=$startDate&endDate=$endDate'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la génération du rapport personnalisé: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);

      if (jsonResponse['success'] == true) {
        // Si le rapport est inclus directement dans la réponse
        if (jsonResponse['rapport'] != null) {
          final rapport = Map<String, dynamic>.from(jsonResponse['rapport']);
          await _updateCache(cacheKey, rapport);
          return rapport;
        }

        // Sinon, récupérer le rapport depuis Firestore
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

      // En cas d'échec, retourner un rapport vide
      return _createEmptyReport(magasinId, periodeType);
    } catch (e) {
      print('Erreur génération rapport personnalisé: $e');
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }

      return _createEmptyReport(magasinId, periodeType);
    }
  }

  /// Ajoute une génération de rapport à la file d'attente
  void _enqueueReportGeneration(String magasinId, String periodeType) {
    final key = '$magasinId-$periodeType';
    if (!_updateQueue.contains(key)) {
      _updateQueue.add(key);
      _processUpdateQueue();
    }
  }

  /// Traite la file d'attente des mises à jour
  Future<void> _processUpdateQueue() async {
    if (_isUpdating || _updateQueue.isEmpty) return;

    _isUpdating = true;
    try {
      while (_updateQueue.isNotEmpty) {
        final key = _updateQueue.removeAt(0);
        final parts = key.split('-');
        if (parts.length >= 2) {
          final magasinId = parts[0];
          final periodeType = parts.sublist(1).join('-');

          // Vérifier si c'est une période personnalisée
          if (periodeType.startsWith('custom_')) {
            final periodeParts =
                periodeType.replaceFirst('custom_', '').split('_');
            if (periodeParts.length == 2) {
              final startDate = periodeParts[0];
              final endDate = periodeParts[1];
              await _callGenerateCustomReport(magasinId, startDate, endDate);
            }
          } else {
            await _callGenerateReport(magasinId, periodeType);
          }
        }
        // Attendre un peu entre chaque mise à jour
        await Future.delayed(Duration(seconds: 2));
      }
    } finally {
      _isUpdating = false;
    }
  }

  /// Récupère les détails paginés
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
        case 'transferts':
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
        default:
          throw Exception('Type de détail non supporté pour la pagination');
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
      print('Erreur récupération détails paginés: $e');
      rethrow;
    }
  }

  /// Création d'un rapport vide temporaire
  Map<String, dynamic> _createEmptyReport(
      String magasinId, String periodeType) {
    return {
      'metadata': {
        'magasinId': magasinId,
        'periodeType': periodeType,
        'dateDebut': DateTime.now().subtract(Duration(days: 30)),
        'dateFin': DateTime.now(),
        'derniereMiseAJour': DateTime.now(),
        'status': 'pending',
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
        },
        'sortants': {
          'total': 0,
          'produits': [],
          'transferts': [],
        },
      },
      'ajustements': {
        'total': 0,
        'parProduit': [],
        'parMotif': [],
        'ajustements': [],
      },
      'vendeurs': [],
      'kpi': {
        'chiffreAffaires': {
          'valeur': 0,
          'tendance': '0%',
          'tendancePositive': false,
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
      },
    };
  }

  /// Appelle la Cloud Function HTTPS pour rapport standard
  Future<void> _callGenerateReport(String magasinId, String periodeType) async {
    try {
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}generateReportForPeriod?periodType=$periodeType'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la génération du rapport: ${response.body}');
      }
    } catch (e) {
      print('Erreur appel Cloud Function: $e');
    }
  }

  /// Appelle la Cloud Function HTTPS pour rapport personnalisé
  Future<void> _callGenerateCustomReport(
      String magasinId, String startDate, String endDate) async {
    try {
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}generateCustomPeriodReport?magasinId=$magasinId&startDate=$startDate&endDate=$endDate'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la génération du rapport personnalisé: ${response.body}');
      }
    } catch (e) {
      print('Erreur appel Cloud Function pour rapport personnalisé: $e');
    }
  }

  /// Gestion du cache améliorée
  bool _isCacheValid(String key, [Duration? validityDuration]) {
    final timestamp = _cacheTimestamps[key];
    if (timestamp == null) return false;
    final duration = validityDuration ?? _cacheValidity;
    return DateTime.now().difference(timestamp) < duration;
  }

  Future<void> _updateCache(String key, Map<String, dynamic> data) async {
    _memoryCache[key] = data;
    _cacheTimestamps[key] = DateTime.now();
    await _persistCacheEntry(key, data);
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
    print('Cache nettoyé');
  }

  /// Déclenche une mise à jour manuelle de tous les rapports
  Future<bool> triggerReportUpdate() async {
    try {
      final response = await http.post(
        Uri.parse('${_cloudFunctionUrl}generatePrecalculatedReports'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] ?? false;
      }
      return false;
    } catch (e) {
      print('Erreur déclenchement mise à jour: $e');
      return false;
    }
  }

  /// Écoute les mises à jour en temps réel pour périodes standard
  Stream<Map<String, dynamic>> watchRapport({
    required String magasinId,
    required String periodeType,
  }) {
    // Déterminer la collection à utiliser
    final bool isPeriodePersonnalisee = periodeType.startsWith('custom_');
    final String collectionPath =
        isPeriodePersonnalisee ? 'periodes_personnalisees' : 'periodes';

    return _firestore
        .collection('rapports_magasins')
        .doc(magasinId)
        .collection(collectionPath)
        .doc(periodeType)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        final cacheKey = '$magasinId-$periodeType';
        _updateCache(cacheKey, data);
        return data;
      } else {
        return _createEmptyReport(magasinId, periodeType);
      }
    });
  }

  /// Précharge les rapports essentiels
  Future<void> preloadEssentialReports(List<String> magasinIds) async {
    final periodes = ['last_7_days', 'last_30_days'];

    for (final magasinId in magasinIds) {
      for (final periode in periodes) {
        // Lance en parallèle
        getRapportMagasin(magasinId: magasinId, periodeType: periode)
            .catchError((e) => print('Erreur préchargement: $e'));
      }
    }
  }

  /// Récupère le rapport global
  Future<Map<String, dynamic>> getRapportGlobal({
    String periodeType = 'last_30_days',
    bool forceRefresh = false,
  }) async {
    final cacheKey = 'global-$periodeType';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Récupérer le rapport global précalculé
      final docSnapshot = await _firestore
          .collection('rapports_globaux')
          .doc(periodeType)
          .get();

      if (!docSnapshot.exists) {
        // Déclencher la génération si nécessaire
        await triggerReportUpdate();
        return {};
      }

      final data = docSnapshot.data()!;
      await _updateCache(cacheKey, data);
      return data;
    } catch (e) {
      print('Erreur récupération rapport global: $e');
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      rethrow;
    }
  }

  /// Récupère les ventes pour une période prédéfinie (today, yesterday, last_7_days, etc.)
  Future<Map<String, dynamic>> getVentesPourPeriodePredefined({
    required String magasinId,
    required String periodType,
    bool forceRefresh = false,
  }) async {
    final cacheKey = '$magasinId-$periodType-predefined';

    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getDailySales?magasinId=$magasinId&periodType=$periodType'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération des ventes pour $periodType: ${response.body}');
      }

      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération ventes pour période prédéfinie: $e');
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère les ventes pour une plage de dates spécifique
  Future<Map<String, dynamic>> getVentesPourPeriode({
    required String magasinId,
    required DateTime dateDebut,
    required DateTime dateFin,
    bool forceRefresh = false,
  }) async {
    final startDate = dateDebut.toIso8601String().split('T')[0];
    final endDate = dateFin.toIso8601String().split('T')[0];
    final cacheKey = '$magasinId-period-$startDate-$endDate';

    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getDailySales?magasinId=$magasinId&startDate=$startDate&endDate=$endDate'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération des ventes pour la période: ${response.body}');
      }

      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération ventes pour période: $e');
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère la liste des rapports personnalisés pour un magasin
  Future<List<Map<String, dynamic>>> getListeRapportsPersonnalises({
    required String magasinId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('rapports_magasins')
          .doc(magasinId)
          .collection('periodes_personnalisees')
          .get();

      final listeRapports = snapshot.docs.map((doc) {
        final data = doc.data();
        final metadata = data['metadata'] ?? {};
        return {
          'id': doc.id,
          'nom':
              'Rapport du ${_formatDateForDisplay(metadata['dateDebut'])} au ${_formatDateForDisplay(metadata['dateFin'])}',
          'dateDebut': metadata['dateDebut'],
          'dateFin': metadata['dateFin'],
          'dateCreation': metadata['derniereMiseAJour'],
        };
      }).toList();

      // Trier par date de création décroissante
      listeRapports.sort((a, b) {
        final dateA = a['dateCreation'] as Timestamp?;
        final dateB = b['dateCreation'] as Timestamp?;
        if (dateA == null || dateB == null) return 0;
        return dateB.compareTo(dateA);
      });

      return listeRapports;
    } catch (e) {
      print('Erreur récupération liste des rapports personnalisés: $e');
      return [];
    }
  }

  /// Utilitaire pour formater une date Timestamp pour l'affichage
  String _formatDateForDisplay(dynamic date) {
    if (date == null) return 'N/A';

    DateTime dateTime;
    if (date is Timestamp) {
      dateTime = date.toDate();
    } else if (date is DateTime) {
      dateTime = date;
    } else {
      return 'N/A';
    }

    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  /// Supprime un rapport personnalisé
  Future<bool> supprimerRapportPersonnalise({
    required String magasinId,
    required String rapportId,
  }) async {
    try {
      // Supprimer de Firestore
      await _firestore
          .collection('rapports_magasins')
          .doc(magasinId)
          .collection('periodes_personnalisees')
          .doc(rapportId)
          .delete();

      // Supprimer du cache
      final cacheKey = '$magasinId-$rapportId';
      _memoryCache.remove(cacheKey);
      _cacheTimestamps.remove(cacheKey);

      // Supprimer de la file d'attente si présent
      _updateQueue.remove(cacheKey);

      // Supprimer du cache persistant
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_cachePrefix$cacheKey');

      return true;
    } catch (e) {
      print('Erreur suppression rapport personnalisé: $e');
      return false;
    }
  }

  /// Récupère les ventes journalières en temps réel pour un magasin
  Future<Map<String, dynamic>> getVentesJournalieres({
    required String magasinId,
    bool forceRefresh = false,
  }) async {
    final cacheKey = '$magasinId-today';

    // Vérifier le cache avec une durée de validité plus courte pour les données journalières
    if (!forceRefresh && _isCacheValid(cacheKey, Duration(minutes: 5))) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Appel à la fonction Cloud pour les données en temps réel
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getRealtimeDailySales?magasinId=$magasinId'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération des ventes journalières: ${response.body}');
      }

      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération ventes journalières: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère la comparaison des ventes entre aujourd'hui et hier
  Future<Map<String, dynamic>> getComparaisonVentesJournalieres({
    required String magasinId,
    bool forceRefresh = false,
  }) async {
    final cacheKey = '$magasinId-today-vs-yesterday';

    // Vérifier le cache avec une durée de validité courte
    if (!forceRefresh && _isCacheValid(cacheKey, Duration(minutes: 5))) {
      return _memoryCache[cacheKey]!;
    }

    try {
      final response = await http.get(
        Uri.parse(
            '${_cloudFunctionUrl}getDailySalesComparison?magasinId=$magasinId'),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la comparaison des ventes: ${response.body}');
      }

      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur comparaison ventes journalières: $e');
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère les mouvements de produits pour un magasin sur une période
  Future<Map<String, dynamic>> getProductMovements({
    required String magasinId,
    String? productId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String periodeType = 'last_30_days',
    int page = 1,
    int limit = 100,
    bool forceRefresh = false,
  }) async {
    // Construire la clé de cache
    final String produitPart = productId != null ? '-$productId' : '-all';
    final String periodePart;

    if (dateDebut != null && dateFin != null) {
      final startDate = dateDebut.toIso8601String().split('T')[0];
      final endDate = dateFin.toIso8601String().split('T')[0];
      periodePart = 'custom_${startDate}_${endDate}';
    } else {
      periodePart = periodeType;
    }

    final String paginationPart = '-p${page}-l${limit}';
    final cacheKey =
        '$magasinId-mouvements$produitPart-$periodePart$paginationPart';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}getProductMovements?magasinId=$magasinId&page=$page&limit=$limit';

      // Ajouter l'ID du produit s'il est spécifié
      if (productId != null) {
        url += '&productId=$productId';
      }

      // Ajouter soit les dates, soit le type de période
      if (dateDebut != null && dateFin != null) {
        final startDate = dateDebut.toIso8601String().split('T')[0];
        final endDate = dateFin.toIso8601String().split('T')[0];
        url += '&startDate=$startDate&endDate=$endDate';
      } else {
        url += '&periodType=$periodeType';
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération des mouvements de produits: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération mouvements de produits: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Version améliorée qui utilise la nouvelle fonction getProductMovementsWithStock
  /// pour récupérer non seulement les mouvements mais aussi les données précises de stock
  Future<Map<String, dynamic>> getProductMovementsWithStock({
    required String magasinId,
    String? productId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String periodeType = 'last_30_days',
    bool forceRefresh = false,
  }) async {
    // Construire la clé de cache
    final String produitPart = productId != null ? '-$productId' : '-all';
    final String periodePart;

    if (dateDebut != null && dateFin != null) {
      final startDate = dateDebut.toIso8601String().split('T')[0];
      final endDate = dateFin.toIso8601String().split('T')[0];
      periodePart = 'custom_${startDate}_${endDate}';
    } else {
      periodePart = periodeType;
    }

    final cacheKey = '$magasinId-mouvements-stock$produitPart-$periodePart';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}getProductMovementsWithStock?magasinId=$magasinId';

      // Ajouter l'ID du produit s'il est spécifié
      if (productId != null) {
        url += '&productId=$productId';
      }

      // Ajouter soit les dates, soit le type de période
      if (dateDebut != null && dateFin != null) {
        final startDate = dateDebut.toIso8601String().split('T')[0];
        final endDate = dateFin.toIso8601String().split('T')[0];
        url += '&startDate=$startDate&endDate=$endDate';
      } else {
        url += '&periodType=$periodeType';
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération des mouvements avec stock: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération mouvements avec stock: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère les mouvements de produits pour l'ensemble de l'entreprise
  Future<Map<String, dynamic>> getCompanyProductMovements({
    String? productId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String periodeType = 'last_30_days',
    int page = 1,
    int limit = 100,
    bool forceRefresh = false,
  }) async {
    // Construire la clé de cache
    final String produitPart = productId != null ? '-$productId' : '-all';
    final String periodePart;

    if (dateDebut != null && dateFin != null) {
      final startDate = dateDebut.toIso8601String().split('T')[0];
      final endDate = dateFin.toIso8601String().split('T')[0];
      periodePart = 'custom_${startDate}_${endDate}';
    } else {
      periodePart = periodeType;
    }

    final String paginationPart = '-p${page}-l${limit}';
    final cacheKey =
        'global-mouvements$produitPart-$periodePart$paginationPart';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}getCompanyProductMovements?page=$page&limit=$limit';

      // Ajouter l'ID du produit s'il est spécifié
      if (productId != null) {
        url += '&productId=$productId';
      }

      // Ajouter soit les dates, soit le type de période
      if (dateDebut != null && dateFin != null) {
        final startDate = dateDebut.toIso8601String().split('T')[0];
        final endDate = dateFin.toIso8601String().split('T')[0];
        url += '&startDate=$startDate&endDate=$endDate';
      } else {
        url += '&periodType=$periodeType';
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération des mouvements globaux: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération mouvements globaux: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère un résumé des mouvements de stock global pour tous les magasins
  /// Cette méthode est optimisée pour les tableaux de bord
  Future<Map<String, dynamic>> getProductMovementsSummary({
    String periodeType = 'last_30_days',
    bool forceRefresh = false,
  }) async {
    final cacheKey = 'mouvements-summary-$periodeType';

    // Vérifier le cache avec une durée de validité plus courte pour les données de tableau de bord
    if (!forceRefresh && _isCacheValid(cacheKey, Duration(minutes: 30))) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Récupérer le rapport complet mais avec une taille de page minimale pour économiser de la bande passante
      final result = await getCompanyProductMovements(
        periodeType: periodeType,
        limit: 1, // Nous ne sommes intéressés que par les totaux et résumés
      );

      // Extraire seulement les données nécessaires pour le résumé
      final summary = {
        'totals': result['data']['totals'],
        'produits': result['data']['produits'],
        'parMagasin': result['data']['parMagasin'],
        'metadata': result['metadata'],
      };

      await _updateCache(cacheKey, summary);
      return summary;
    } catch (e) {
      print('Erreur récupération résumé des mouvements: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère les mouvements spécifiques à un produit à travers tous les magasins
  Future<Map<String, dynamic>> getSpecificProductMovements({
    required String productId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String periodeType = 'last_30_days',
    int page = 1,
    int limit = 50,
    bool forceRefresh = false,
  }) async {
    // Cette méthode est un wrapper autour de getCompanyProductMovements avec un productId spécifique
    return getCompanyProductMovements(
      productId: productId,
      dateDebut: dateDebut,
      dateFin: dateFin,
      periodeType: periodeType,
      page: page,
      limit: limit,
      forceRefresh: forceRefresh,
    );
  }

  /// Récupère uniquement les entrées en stock pour un magasin
  Future<List<Map<String, dynamic>>> getEntreesStockMagasin({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String periodeType = 'last_30_days',
    bool forceRefresh = false,
  }) async {
    try {
      // Utiliser la fonction générale pour récupérer tous les mouvements
      final mouvements = await getProductMovements(
        magasinId: magasinId,
        dateDebut: dateDebut,
        dateFin: dateFin,
        periodeType: periodeType,
        limit: 1000, // Récupérer un grand nombre pour filtrer ensuite
        forceRefresh: forceRefresh,
      );

      // Filtrer uniquement les entrées en stock
      final List<dynamic> allMovements = mouvements['data']['mouvements'];
      final List<Map<String, dynamic>> entreesStock = [];

      for (final mouvement in allMovements) {
        if (mouvement['type'] == 'entree-stock') {
          entreesStock.add(Map<String, dynamic>.from(mouvement));
        }
      }

      return entreesStock;
    } catch (e) {
      print('Erreur récupération entrées stock: $e');
      return [];
    }
  }

  /// Récupère le stock d'un produit à une date spécifique
  Future<Map<String, dynamic>> getStockProduitADate({
    required String magasinId,
    required String produitId,
    required DateTime dateReference,
    DateTime? dateDebut,
    bool forceRefresh = false,
  }) async {
    // Construire la clé de cache
    final String dateStr = dateReference.toIso8601String().split('T')[0];
    final String dateDebutStr =
        dateDebut != null ? dateDebut.toIso8601String().split('T')[0] : '';
    final cacheKey =
        '$magasinId-produit-$produitId-stock-date-$dateStr-depuis-$dateDebutStr';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}getStockAtDate?magasinId=$magasinId&productId=$produitId&date=$dateStr';

      // Ajouter la date de début si spécifiée
      if (dateDebut != null) {
        final startDateStr = dateDebut.toIso8601String().split('T')[0];
        url += '&startDate=$startDateStr';
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération du stock à date: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération stock à date: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère le stock de tous les produits d'un magasin à une date spécifique
  Future<Map<String, dynamic>> getStockMagasinADate({
    required String magasinId,
    required DateTime dateReference,
    DateTime? dateDebut,
    List<String>? produitIds,
    bool forceRefresh = false,
  }) async {
    // Construire la clé de cache
    final String dateStr = dateReference.toIso8601String().split('T')[0];
    final String dateDebutStr =
        dateDebut != null ? dateDebut.toIso8601String().split('T')[0] : '';
    final String produitsPart =
        produitIds != null ? '-prod-${produitIds.length}' : '';
    final cacheKey =
        '$magasinId-stock-date-$dateStr-depuis-$dateDebutStr$produitsPart';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}getMagasinStockAtDate?magasinId=$magasinId&date=$dateStr';

      // Ajouter la date de début si spécifiée
      if (dateDebut != null) {
        final startDateStr = dateDebut.toIso8601String().split('T')[0];
        url += '&startDate=$startDateStr';
      }

      // Ajouter les IDs de produits si spécifiés
      if (produitIds != null && produitIds.isNotEmpty) {
        for (final id in produitIds) {
          url += '&productIds=$id';
        }
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération du stock magasin à date: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération stock magasin à date: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère l'état complet d'un produit, d'un magasin ou de l'entreprise à une date donnée
  /// Cette fonction utilise l'endpoint getCompleteStateAtDate pour une analyse complète
  Future<Map<String, dynamic>> getCompleteStateAtDate({
    String? magasinId,
    String? productId,
    required DateTime dateReference,
    DateTime? dateDebut,
    String reportType = 'store', // 'product', 'store', 'enterprise'
    bool forceRefresh = false,
  }) async {
    // Valider les paramètres
    if (reportType == 'product' && (magasinId == null || productId == null)) {
      throw Exception(
          'magasinId et productId sont requis pour le type de rapport "product"');
    }

    if (reportType == 'store' && magasinId == null) {
      throw Exception('magasinId est requis pour le type de rapport "store"');
    }

    // Construire la clé de cache
    final String dateStr = dateReference.toIso8601String().split('T')[0];
    final String dateDebutStr =
        dateDebut != null ? dateDebut.toIso8601String().split('T')[0] : '';
    final String magasinPart = magasinId != null ? '-magasin-$magasinId' : '';
    final String produitPart = productId != null ? '-produit-$productId' : '';

    final cacheKey =
        'complete-state-$reportType$magasinPart$produitPart-$dateStr-depuis-$dateDebutStr';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Construire l'URL
      String url =
          '${_cloudFunctionUrl}getCompleteStateAtDate?date=$dateStr&reportType=$reportType';

      // Ajouter les paramètres spécifiques
      if (magasinId != null) {
        url += '&magasinId=$magasinId';
      }

      if (productId != null) {
        url += '&productId=$productId';
      }

      // Ajouter la date de début si spécifiée
      if (dateDebut != null) {
        final startDateStr = dateDebut.toIso8601String().split('T')[0];
        url += '&startDate=$startDateStr';
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération de l\'état complet: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération état complet à date: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }

  /// Récupère l'état consolidé du stock de l'entreprise
  Future<Map<String, dynamic>> getConsolidatedCompanyStock({
    DateTime? dateReference,
    bool forceRefresh = false,
  }) async {
    final date = dateReference ?? DateTime.now();
    final dateStr = date.toIso8601String().split('T')[0];
    final cacheKey = 'global-stock-consolide-$dateStr';

    // Vérifier le cache
    if (!forceRefresh && _isCacheValid(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }

    try {
      // Construire l'URL avec date optionnelle
      String url = '${_cloudFunctionUrl}getConsolidatedCompanyStock';
      if (dateReference != null) {
        url += '?date=$dateStr';
      }

      // Effectuer la requête
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_securityToken',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération du stock consolidé: ${response.body}');
      }

      // Analyser la réponse
      final jsonResponse = json.decode(response.body);
      if (jsonResponse['success'] == true) {
        final data = Map<String, dynamic>.from(jsonResponse['data']);
        await _updateCache(cacheKey, data);
        return data;
      }

      throw Exception('Format de réponse inattendu');
    } catch (e) {
      print('Erreur récupération stock consolidé: $e');
      // Retourner le cache même expiré s'il existe
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey]!;
      }
      return {'error': e.toString()};
    }
  }
  /// Récupère les performances des vendeurs pour toute l'entreprise
Future<Map<String, dynamic>> getCompanyVendeursPerformance({
  DateTime? dateDebut,
  DateTime? dateFin,
  String periodeType = 'last_30_days',
  bool forceRefresh = false,
}) async {
  // Construire la clé de cache
  final String periodePart;
  if (dateDebut != null && dateFin != null) {
    final startDate = dateDebut.toIso8601String().split('T')[0];
    final endDate = dateFin.toIso8601String().split('T')[0];
    periodePart = 'custom_${startDate}_${endDate}';
  } else {
    periodePart = periodeType;
  }

  final cacheKey = 'global-vendeurs-$periodePart';

  // Vérifier le cache
  if (!forceRefresh && _isCacheValid(cacheKey)) {
    return _memoryCache[cacheKey]!;
  }

  try {
    // Construire l'URL
    String url = '${_cloudFunctionUrl}getCompanyVendeursPerformance?';

    // Ajouter soit les dates, soit le type de période
    if (dateDebut != null && dateFin != null) {
      final startDate = dateDebut.toIso8601String().split('T')[0];
      final endDate = dateFin.toIso8601String().split('T')[0];
      url += 'startDate=$startDate&endDate=$endDate';
    } else {
      url += 'periodType=$periodeType';
    }

    // Effectuer la requête
    final response = await http.get(
      Uri.parse(url),
      headers: {
        'Authorization': 'Bearer $_securityToken',
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
          'Erreur lors de la récupération des performances des vendeurs: ${response.body}');
    }

    // Analyser la réponse
    final jsonResponse = json.decode(response.body);
    if (jsonResponse['success'] == true) {
      final data = Map<String, dynamic>.from(jsonResponse);
      await _updateCache(cacheKey, data);
      return data;
    }

    throw Exception('Format de réponse inattendu');
  } catch (e) {
    print('Erreur récupération performances vendeurs: $e');
    // Retourner le cache même expiré s'il existe
    if (_memoryCache.containsKey(cacheKey)) {
      return _memoryCache[cacheKey]!;
    }
    return {
      'success': false,
      'error': e.toString(),
      'data': {'vendeurs': []}
    };
  }
}
}
