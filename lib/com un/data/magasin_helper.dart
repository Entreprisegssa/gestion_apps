import 'package:cloud_firestore/cloud_firestore.dart';

class MagasinHelper {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Cache pour éviter les requêtes répétées
  static final Map<String, String> _magasinCache = {};
  
  /// Récupère le nom du magasin à partir de son ID
  /// Retourne le nom du magasin ou 'Magasin Inconnu' si non trouvé
  static Future<String> getNomMagasin(String magasinId) async {
    try {
      // Vérifier le cache d'abord
      if (_magasinCache.containsKey(magasinId)) {
        return _magasinCache[magasinId]!;
      }
      
      // Requête Firestore
      final DocumentSnapshot doc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .get();
      
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        final nom = data?['nom'] as String? ?? 'Magasin Inconnu';
        
        // Mettre en cache
        _magasinCache[magasinId] = nom;
        
        return nom;
      } else {
        print('⚠️ Magasin non trouvé pour ID: $magasinId');
        return 'Magasin Inconnu';
      }
    } catch (e) {
      print('❌ Erreur lors de la récupération du nom du magasin $magasinId: $e');
      return 'Magasin Inconnu';
    }
  }
  
  /// Récupère les noms de plusieurs magasins en une seule fois
  /// Optimisé pour les listes
  static Future<Map<String, String>> getNomsMagasins(List<String> magasinIds) async {
    final Map<String, String> results = {};
    final List<String> idsToFetch = [];
    
    // Vérifier le cache
    for (String id in magasinIds) {
      if (_magasinCache.containsKey(id)) {
        results[id] = _magasinCache[id]!;
      } else {
        idsToFetch.add(id);
      }
    }
    
    // Récupérer les IDs manquants
    if (idsToFetch.isNotEmpty) {
      try {
        final QuerySnapshot snapshot = await _firestore
            .collection('magasins')
            .where(FieldPath.documentId, whereIn: idsToFetch)
            .get();
        
        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>?;
          final nom = data?['nom'] as String? ?? 'Magasin Inconnu';
          
          results[doc.id] = nom;
          _magasinCache[doc.id] = nom;
        }
        
        // Ajouter les IDs non trouvés
        for (String id in idsToFetch) {
          if (!results.containsKey(id)) {
            results[id] = 'Magasin Inconnu';
            _magasinCache[id] = 'Magasin Inconnu';
          }
        }
      } catch (e) {
        print('❌ Erreur lors de la récupération des noms de magasins: $e');
        // Remplir avec des valeurs par défaut
        for (String id in idsToFetch) {
          results[id] = 'Magasin Inconnu';
        }
      }
    }
    
    return results;
  }
  
  /// Vide le cache (utile lors de la déconnexion ou changement d'utilisateur)
  static void clearCache() {
    _magasinCache.clear();
  }
  
  /// Récupère tous les magasins actifs
  static Future<List<Map<String, dynamic>>> getAllMagasins() async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .where('isActif', isEqualTo: true)
          .orderBy('nom')
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'nom': data['nom'] ?? 'Magasin Inconnu',
          ...data,
        };
      }).toList();
    } catch (e) {
      print('❌ Erreur lors de la récupération de tous les magasins: $e');
      return [];
    }
  }
}