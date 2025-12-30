import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';

/// Service pour la gestion des catégories Yedie
/// Fournit toutes les opérations CRUD et la gestion du cache
class YedieCategoriesService extends ChangeNotifier {
  static final YedieCategoriesService _instance =
      YedieCategoriesService._internal();
  factory YedieCategoriesService() => _instance;
  YedieCategoriesService._internal();

  // ===== CONFIGURATION =====
  static const String _collectionName = 'categories_yedie';
  static const Duration _cacheTimeout = Duration(minutes: 5);

  // ===== DONNÉES ET CACHE =====
  List<CategorieProduitYedie> _categories = [];
  Map<String, CategorieProduitYedie> _categoriesMap = {};
  DateTime? _lastFetchTime;
  bool _isLoading = false;
  StreamSubscription<QuerySnapshot>? _categoriesSubscription;
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  // ===== GETTERS =====

  /// Liste de toutes les catégories
  List<CategorieProduitYedie> get categories => List.unmodifiable(_categories);

  /// Map des catégories par ID pour un accès rapide
  Map<String, CategorieProduitYedie> get categoriesMap =>
      Map.unmodifiable(_categoriesMap);

  /// Statut de chargement
  bool get isLoading => _isLoading;

  /// Nombre total de catégories
  int get totalCount => _categories.length;

  /// Nombre de catégories actives
  int get activeCount => _categories.where((c) => c.isActif).length;

  /// Nombre de catégories inactives
  int get inactiveCount => _categories.where((c) => !c.isActif).length;

  // ===== MÉTHODES PRINCIPALES =====

  /// Récupérer toutes les catégories
  /// [forceRefresh] : Force le rechargement depuis Firebase
  /// [useCache] : Utilise le cache si disponible
  Future<List<CategorieProduitYedie>> getCategories({
    bool forceRefresh = false,
    bool useCache = true,
  }) async {
    try {
      // Vérifier le cache
      if (!forceRefresh && useCache && _isCacheValid()) {
        return categories;
      }

      _setLoading(true);

      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection(_collectionName)
          .orderBy('dateCreation', descending: true)
          .get();

      _processSnapshot(snapshot);
      _lastFetchTime = DateTime.now();

      return categories;
    } catch (e) {
      debugPrint('❌ Erreur lors de la récupération des catégories: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Récupérer une catégorie par son ID
  Future<CategorieProduitYedie?> getCategoryById(String id) async {
    try {
      // Vérifier le cache d'abord
      if (_categoriesMap.containsKey(id)) {
        return _categoriesMap[id];
      }

      // Récupérer depuis Firebase
      final DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection(_collectionName)
          .doc(id)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        data['idCategorie'] = doc.id;
        return CategorieProduitYedie.fromMap(data);
      }

      return null;
    } catch (e) {
      debugPrint('❌ Erreur lors de la récupération de la catégorie $id: $e');
      return null;
    }
  }

  /// Récupérer les catégories actives uniquement
  Future<List<CategorieProduitYedie>> getActiveCategories({
    bool forceRefresh = false,
  }) async {
    final allCategories = await getCategories(forceRefresh: forceRefresh);
    return allCategories.where((c) => c.isActif).toList();
  }

  /// Récupérer les catégories par type d'icône
  Future<List<CategorieProduitYedie>> getCategoriesByIconType(
      String iconType) async {
    final allCategories = await getCategories();
    return allCategories.where((category) {
      if (category.iconName != null) {
        final iconModel = _iconesData.icones.firstWhere(
       (icon) => (icon as IconModel).nom == category.iconName,
          orElse: () => _iconesData.icones.first,
        );
        return iconModel.categorie.toLowerCase() == iconType.toLowerCase();
      }
      return false;
    }).toList();
  }

  /// Rechercher des catégories
  Future<List<CategorieProduitYedie>> searchCategories(String query) async {
    final allCategories = await getCategories();
    if (query.isEmpty) return allCategories;

    final searchLower = query.toLowerCase();
    return allCategories.where((category) {
      return category.nomCategorie.toLowerCase().contains(searchLower) ||
          (category.description?.toLowerCase().contains(searchLower) ?? false);
    }).toList();
  }

  /// Créer une nouvelle catégorie
  Future<String> createCategory(Map<String, dynamic> categoryData) async {
    try {
      categoryData['dateCreation'] = FieldValue.serverTimestamp();
      categoryData['nombreProduits'] = 0;
      categoryData['isActif'] = true;

      final DocumentReference docRef = await FirebaseFirestore.instance
          .collection(_collectionName)
          .add(categoryData);

      // Ajouter au cache local
      categoryData['idCategorie'] = docRef.id;
      categoryData['dateCreation'] = Timestamp.now(); // Pour le cache local
      final newCategory = CategorieProduitYedie.fromMap(categoryData);

      _categories.insert(0, newCategory);
      _categoriesMap[docRef.id] = newCategory;
      notifyListeners();

      debugPrint('✅ Catégorie créée avec succès: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      debugPrint('❌ Erreur lors de la création de la catégorie: $e');
      rethrow;
    }
  }

  /// Mettre à jour une catégorie
  Future<void> updateCategory(
      String categoryId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = FieldValue.serverTimestamp();

      await FirebaseFirestore.instance
          .collection(_collectionName)
          .doc(categoryId)
          .update(updates);

      // Mettre à jour le cache local
      if (_categoriesMap.containsKey(categoryId)) {
        final currentData = _categoriesMap[categoryId]!.toMap();
        currentData.addAll(updates);
        currentData['updatedAt'] = Timestamp.now(); // Pour le cache local

        final updatedCategory = CategorieProduitYedie.fromMap(currentData);

        // Mettre à jour dans la liste
        final index =
            _categories.indexWhere((c) => c.idCategorie == categoryId);
        if (index != -1) {
          _categories[index] = updatedCategory;
        }

        // Mettre à jour dans la map
        _categoriesMap[categoryId] = updatedCategory;
        notifyListeners();
      }

      debugPrint('✅ Catégorie mise à jour avec succès: $categoryId');
    } catch (e) {
      debugPrint('❌ Erreur lors de la mise à jour de la catégorie: $e');
      rethrow;
    }
  }

  /// Activer/Désactiver une catégorie
  Future<void> toggleCategoryStatus(String categoryId) async {
    try {
      final category = _categoriesMap[categoryId];
      if (category == null) {
        throw Exception('Catégorie non trouvée: $categoryId');
      }

      final newStatus = !category.isActif;
      await updateCategory(categoryId, {'isActif': newStatus});

      debugPrint('✅ Statut de la catégorie modifié: $categoryId -> $newStatus');
    } catch (e) {
      debugPrint('❌ Erreur lors de la modification du statut: $e');
      rethrow;
    }
  }

  /// Supprimer une catégorie
  Future<void> deleteCategory(String categoryId) async {
    try {
      await FirebaseFirestore.instance
          .collection(_collectionName)
          .doc(categoryId)
          .delete();

      // Supprimer du cache local
      _categories.removeWhere((c) => c.idCategorie == categoryId);
      _categoriesMap.remove(categoryId);
      notifyListeners();

      debugPrint('✅ Catégorie supprimée avec succès: $categoryId');
    } catch (e) {
      debugPrint('❌ Erreur lors de la suppression de la catégorie: $e');
      rethrow;
    }
  }

  /// Mettre à jour le nombre de produits d'une catégorie
  Future<void> updateProductCount(String categoryId, int newCount) async {
    try {
      await updateCategory(categoryId, {'nombreProduits': newCount});
      debugPrint('✅ Nombre de produits mis à jour pour $categoryId: $newCount');
    } catch (e) {
      debugPrint('❌ Erreur lors de la mise à jour du nombre de produits: $e');
      rethrow;
    }
  }

  // ===== STREAM ET ÉCOUTE TEMPS RÉEL =====

  /// Écouter les changements en temps réel
  Stream<List<CategorieProduitYedie>> getCategoriesStream() {
    return FirebaseFirestore.instance
        .collection(_collectionName)
        .orderBy('dateCreation', descending: true)
        .snapshots()
        .map((snapshot) {
      _processSnapshot(snapshot);
      return categories;
    });
  }

  /// Démarrer l'écoute en temps réel
  void startListening() {
    _categoriesSubscription?.cancel();

    _categoriesSubscription = FirebaseFirestore.instance
        .collection(_collectionName)
        .orderBy('dateCreation', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _processSnapshot(snapshot);
        notifyListeners();
      },
      onError: (error) {
        debugPrint('❌ Erreur dans l\'écoute des catégories: $error');
      },
    );
  }

  /// Arrêter l'écoute en temps réel
  void stopListening() {
    _categoriesSubscription?.cancel();
    _categoriesSubscription = null;
  }

  // ===== STATISTIQUES =====

  /// Obtenir les statistiques des catégories
  Map<String, dynamic> getStatistics() {
    final stats = <String, dynamic>{
      'total': totalCount,
      'actives': activeCount,
      'inactives': inactiveCount,
      'byIconType': <String, int>{},
      'lastUpdated': _lastFetchTime?.toIso8601String(),
    };

    // Statistiques par type d'icône
    final Map<String, int> byType = {};
    for (final category in _categories) {
      if (category.iconName != null) {
        final iconModel = _iconesData.icones.firstWhere(
           (icon) => (icon as IconModel).nom == category.iconName,
          orElse: () => _iconesData.icones.first,
        );
        final type = iconModel.categorie;
        byType[type] = (byType[type] ?? 0) + 1;
      }
    }
    stats['byIconType'] = byType;

    return stats;
  }

  // ===== MÉTHODES UTILITAIRES =====

  /// Vérifier si le cache est valide
  bool _isCacheValid() {
    if (_lastFetchTime == null || _categories.isEmpty) return false;
    return DateTime.now().difference(_lastFetchTime!) < _cacheTimeout;
  }

  /// Traiter un snapshot de Firebase
  void _processSnapshot(QuerySnapshot snapshot) {
    final List<CategorieProduitYedie> newCategories = [];
    final Map<String, CategorieProduitYedie> newMap = {};

    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      data['idCategorie'] = doc.id;

      final category = CategorieProduitYedie.fromMap(data);
      newCategories.add(category);
      newMap[category.idCategorie] = category;
    }

    _categories = newCategories;
    _categoriesMap = newMap;
  }

  /// Définir l'état de chargement
  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  /// Vider le cache
  void clearCache() {
    _categories.clear();
    _categoriesMap.clear();
    _lastFetchTime = null;
    notifyListeners();
    debugPrint('🗑️ Cache des catégories vidé');
  }

  /// Rafraîchir les données
  Future<void> refresh() async {
    await getCategories(forceRefresh: true);
  }

  // ===== NETTOYAGE =====
  @override
  void dispose() {
    stopListening();
    super.dispose();
  }
}

/// Extension pour faciliter l'utilisation du service
extension CategoriesServiceExtension on YedieCategoriesService {
  /// Obtenir une catégorie par nom
  CategorieProduitYedie? getCategoryByName(String name) {
    try {
      return _categories.firstWhere(
        (c) => c.nomCategorie.toLowerCase() == name.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  /// Vérifier si une catégorie existe
  bool categoryExists(String name) {
    return getCategoryByName(name) != null;
  }

  /// Obtenir les catégories les plus récentes
  List<CategorieProduitYedie> getRecentCategories([int limit = 5]) {
    return _categories.take(limit).toList();
  }
}
