import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Singleton pattern
  static final FirebaseHelper _instance = FirebaseHelper._internal();
  factory FirebaseHelper() => _instance;
  FirebaseHelper._internal();

  /// Ajoute un document à une collection
  /// [collectionPath] : Chemin de la collection (peut contenir des sous-collections, ex: 'users/user123/posts')
  /// [data] : Données à ajouter
  /// [documentId] : ID personnalisé du document (optionnel)
  /// Retourne l'ID du document créé
  Future<String> addDocument({
    required String collectionPath,
    required Map<String, dynamic> data,
    String? documentId,
  }) async {
    try {
      DocumentReference docRef;
      if (documentId != null) {
        docRef = _firestore.collection(collectionPath).doc(documentId);
        await docRef.set(data);
      } else {
        docRef = await _firestore.collection(collectionPath).add(data);
      }
      return docRef.id;
    } catch (e) {
      throw Exception("Erreur lors de l'ajout du document: $e");
    }
  }

  /// Met à jour un document
  /// [collectionPath] : Chemin de la collection
  /// [documentId] : ID du document à mettre à jour
  /// [data] : Données à mettre à jour
  /// [merge] : Si true, fusionne les données au lieu de les remplacer
  Future<void> updateDocument({
    required String collectionPath,
    required String documentId,
    required Map<String, dynamic> data,
    bool merge = false,
  }) async {
    try {
      await _firestore
          .collection(collectionPath)
          .doc(documentId)
          .set(data, SetOptions(merge: merge));
    } catch (e) {
      throw Exception("Erreur lors de la mise à jour du document: $e");
    }
  }

  /// Supprime un document
  /// [collectionPath] : Chemin de la collection
  /// [documentId] : ID du document à supprimer
  Future<void> deleteDocument({
    required String collectionPath,
    required String documentId,
  }) async {
    try {
      await _firestore.collection(collectionPath).doc(documentId).delete();
    } catch (e) {
      throw Exception("Erreur lors de la suppression du document: $e");
    }
  }

  /// Récupère un document unique
  /// [collectionPath] : Chemin de la collection
  /// [documentId] : ID du document à récupérer
  Future<DocumentSnapshot> getDocument({
    required String collectionPath,
    required String documentId,
  }) async {
    try {
      return await _firestore.collection(collectionPath).doc(documentId).get();
    } catch (e) {
      throw Exception("Erreur lors de la récupération du document: $e");
    }
  }

  /// Récupère tous les documents d'une collection
  /// [collectionPath] : Chemin de la collection
  /// [queryBuilder] : Fonction optionnelle pour construire une requête personnalisée
  Future<QuerySnapshot> getDocuments({
    required String collectionPath,
    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> query)? queryBuilder,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore.collection(collectionPath);
      if (queryBuilder != null) {
        query = queryBuilder(query);
      }
      return await query.get();
    } catch (e) {
      throw Exception("Erreur lors de la récupération des documents: $e");
    }
  }

  /// Écoute les changements d'un document unique
  /// [collectionPath] : Chemin de la collection
  /// [documentId] : ID du document à écouter
  Stream<DocumentSnapshot> listenToDocument({
    required String collectionPath,
    required String documentId,
  }) {
    return _firestore
        .collection(collectionPath)
        .doc(documentId)
        .snapshots()
        .handleError((e) {
      throw Exception("Erreur lors de l'écoute du document: $e");
    });
  }

  /// Écoute les changements d'une collection
  /// [collectionPath] : Chemin de la collection
  /// [queryBuilder] : Fonction optionnelle pour construire une requête personnalisée
  Stream<QuerySnapshot> listenToCollection({
    required String collectionPath,
    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> query)? queryBuilder,
  }) {
    Query<Map<String, dynamic>> query = _firestore.collection(collectionPath);
    if (queryBuilder != null) {
      query = queryBuilder(query);
    }
    return query.snapshots().handleError((e) {
      throw Exception("Erreur lors de l'écoute de la collection: $e");
    });
  }

  /// Ajoute un document à une sous-collection
  /// [parentCollection] : Chemin de la collection parente
  /// [parentDocumentId] : ID du document parent
  /// [subCollection] : Nom de la sous-collection
  /// [data] : Données à ajouter
  /// [subDocumentId] : ID personnalisé du sous-document (optionnel)
  Future<String> addToSubCollection({
    required String parentCollection,
    required String parentDocumentId,
    required String subCollection,
    required Map<String, dynamic> data,
    String? subDocumentId,
  }) async {
    try {
      DocumentReference docRef;
      if (subDocumentId != null) {
        docRef = _firestore
            .collection(parentCollection)
            .doc(parentDocumentId)
            .collection(subCollection)
            .doc(subDocumentId);
        await docRef.set(data);
      } else {
        docRef = await _firestore
            .collection(parentCollection)
            .doc(parentDocumentId)
            .collection(subCollection)
            .add(data);
      }
      return docRef.id;
    } catch (e) {
      throw Exception("Erreur lors de l'ajout à la sous-collection: $e");
    }
  }

  /// Récupère tous les documents d'une sous-collection
  /// [parentCollection] : Chemin de la collection parente
  /// [parentDocumentId] : ID du document parent
  /// [subCollection] : Nom de la sous-collection
  /// [queryBuilder] : Fonction optionnelle pour construire une requête personnalisée
  Future<QuerySnapshot> getSubCollectionDocuments({
    required String parentCollection,
    required String parentDocumentId,
    required String subCollection,
    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> query)? queryBuilder,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(parentCollection)
          .doc(parentDocumentId)
          .collection(subCollection);
      if (queryBuilder != null) {
        query = queryBuilder(query);
      }
      return await query.get();
    } catch (e) {
      throw Exception("Erreur lors de la récupération des sous-documents: $e");
    }
  }
// Ajouter cette méthode à votre classe FirebaseHelper
FirebaseFirestore getFirestore() {
  return _firestore;
}
  /// Exécute une transaction batch
  /// [operations] : Liste d'opérations à exécuter dans la batch
  Future<void> executeBatch(List<BatchOperation> operations) async {
    final batch = _firestore.batch();
    
    try {
      for (final operation in operations) {
        switch (operation.type) {
          case BatchOperationType.set:
            final docRef = _firestore
                .collection(operation.collectionPath)
                .doc(operation.documentId);
            batch.set(docRef, operation.data!, SetOptions(merge: operation.merge));
            break;
          case BatchOperationType.update:
            final docRef = _firestore
                .collection(operation.collectionPath)
                .doc(operation.documentId);
            batch.update(docRef, operation.data!);
            break;
          case BatchOperationType.delete:
            final docRef = _firestore
                .collection(operation.collectionPath)
                .doc(operation.documentId);
            batch.delete(docRef);
            break;
        }
      }
      
      await batch.commit();
    } catch (e) {
      throw Exception("Erreur lors de l'exécution de la batch: $e");
    }
  }
}
/// Extension recommandée pour la classe FirebaseHelper
extension FirebaseHelperMethods on FirebaseHelper {
  /// Définir les méthodes manquantes de FirebaseHelper si nécessaire
  /// Exemple de méthode addDocument si elle n'existe pas déjà
  Future<DocumentReference> addDocument({
    required String collectionPath,
    required Map<String, dynamic> data,
    String? documentId,
  }) async {
    final CollectionReference collection = FirebaseFirestore.instance.collection(collectionPath);
    
    if (documentId != null) {
      await collection.doc(documentId).set(data);
      return collection.doc(documentId);
    } else {
      return await collection.add(data);
    }
  }
}
/// Enum pour les types d'opérations batch
enum BatchOperationType { set, update, delete }

/// Classe pour représenter une opération batch
class BatchOperation {
  final BatchOperationType type;
  final String collectionPath;
  final String documentId;
  final Map<String, dynamic>? data;
  final bool merge;

  BatchOperation({
    required this.type,
    required this.collectionPath,
    required this.documentId,
    this.data,
    this.merge = false,
  });
  
}

