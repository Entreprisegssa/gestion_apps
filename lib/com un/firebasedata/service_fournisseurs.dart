import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';

class FournisseurService {
  // Singleton pattern
  static final FournisseurService _instance = FournisseurService._internal();
  factory FournisseurService() => _instance;
  FournisseurService._internal();

  // Instance du FirebaseHelper et NotificationService
   final FirebaseHelper _firebaseHelper = FirebaseHelper();
   final NotificationService _notificationService = NotificationService();

  // Nom de la collection Firestore
  final String _collectionName = 'fournisseurs';

  // Ajouter un nouveau fournisseur
  Future<String> ajouterFournisseur(Fournisseur fournisseur,
      {String? storeId,
      String? storeName,
      String? userName,
      String? userId}) async {
    try {
      // Conversion du modèle en Map
      Map<String, dynamic> fournisseurData = {
        'nomFournisseur': fournisseur.nomFournisseur,
        'contact': fournisseur.contact,
        'pays': fournisseur.pays,
        'photoUrl': '', // Laissé vide intentionnellement
        'isActive': fournisseur.isActive,
        'dateCreation': FieldValue.serverTimestamp(),
      };

      String fournisseurId;
      // Si l'ID est vide, laissez Firestore générer un ID automatiquement
      if (fournisseur.idFournisseur.isEmpty) {
        fournisseurId = await _firebaseHelper.addDocument(
          collectionPath: _collectionName,
          data: fournisseurData,
        );
      } else {
        fournisseurId = await _firebaseHelper.addDocument(
          collectionPath: _collectionName,
          data: fournisseurData,
          documentId: fournisseur.idFournisseur,
        );
      }

      // Créer la notification si storeId et storeName sont fournis
      if (storeId != null && storeName != null) {
        await _notificationService.createSupplierNotification(
            storeId: storeId,
            storeName: storeName,
            supplierName: fournisseur.nomFournisseur,
            action: 'create',
            supplierId: fournisseurId,
            contact: fournisseur.contact,
            pays: fournisseur.pays,
            isActive: fournisseur.isActive,
            userName: userName,
            userId: userId);
      }

      return fournisseurId;
    } catch (e) {
      throw Exception("Erreur lors de l'ajout du fournisseur: $e");
    }
  }

  // Récupérer tous les fournisseurs
  Future<List<Fournisseur>> getTousLesFournisseurs() async {
    try {
      // Utiliser le FirebaseHelper pour récupérer les documents
      QuerySnapshot snapshot = await _firebaseHelper.getDocuments(
        collectionPath: _collectionName,
      );

      // Convertir les documents en modèles Fournisseur
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return Fournisseur(
          idFournisseur: doc.id,
          nomFournisseur: data['nomFournisseur'] ?? '',
          contact: data['contact'] ?? '',
          pays: data['pays'] ?? '',
          photoUrl: data['photoUrl'] ?? '',
          isActive: data['isActive'] ?? true,
        );
      }).toList();
    } catch (e) {
      throw Exception("Erreur lors de la récupération des fournisseurs: $e");
    }
  }

  // Rechercher un fournisseur par nom
  Future<List<Fournisseur>> rechercherFournisseur(String query) async {
    try {
      // Convertir la requête en minuscules pour une recherche insensible à la casse
      String queryLower = query.toLowerCase();

      // Récupérer tous les fournisseurs puis filtrer côté client
      // Une approche plus efficace serait d'utiliser des index Firebase pour la recherche
      List<Fournisseur> tousFournisseurs = await getTousLesFournisseurs();

      return tousFournisseurs.where((fournisseur) {
        return fournisseur.nomFournisseur.toLowerCase().contains(queryLower) ||
            fournisseur.contact.toLowerCase().contains(queryLower) ||
            fournisseur.pays.toLowerCase().contains(queryLower);
      }).toList();
    } catch (e) {
      throw Exception("Erreur lors de la recherche de fournisseurs: $e");
    }
  }

  // Mettre à jour un fournisseur
  Future<void> mettreAJourFournisseur(Fournisseur fournisseur,
      {String? storeId,
      String? storeName,
      String? userName,
      String? userId}) async {
    try {
      // Conversion du modèle en Map
      Map<String, dynamic> fournisseurData = {
        'nomFournisseur': fournisseur.nomFournisseur,
        'contact': fournisseur.contact,
        'pays': fournisseur.pays,
        'photoUrl': fournisseur.photoUrl,
        'isActive': fournisseur.isActive,
        'dateModification': FieldValue.serverTimestamp(),
      };

      // Utiliser le FirebaseHelper pour mettre à jour le document
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionName,
        documentId: fournisseur.idFournisseur,
        data: fournisseurData,
        merge:
            true, // Utiliser merge pour ne mettre à jour que les champs fournis
      );

      // Créer la notification si storeId et storeName sont fournis
      if (storeId != null && storeName != null) {
        await _notificationService.createSupplierNotification(
            storeId: storeId,
            storeName: storeName,
            supplierName: fournisseur.nomFournisseur,
            action: 'update',
            supplierId: fournisseur.idFournisseur,
            contact: fournisseur.contact,
            pays: fournisseur.pays,
            isActive: fournisseur.isActive,
            userName: userName,
            userId: userId);
      }
    } catch (e) {
      throw Exception("Erreur lors de la mise à jour du fournisseur: $e");
    }
  }

  // Supprimer un fournisseur
  Future<bool> supprimerFournisseur(String idFournisseur, String nomFournisseur,
      {String? storeId,
      String? storeName,
      String? userName,
      String? userId}) async {
    try {
      // Utiliser le FirebaseHelper pour supprimer le document
      await _firebaseHelper.deleteDocument(
        collectionPath: _collectionName,
        documentId: idFournisseur,
      );

      // Créer la notification si storeId et storeName sont fournis
      if (storeId != null && storeName != null) {
        await _notificationService.createSupplierNotification(
            storeId: storeId,
            storeName: storeName,
            supplierName: nomFournisseur,
            action: 'delete',
            supplierId: idFournisseur,
            userId: userId,
            userName: userName);
      }

      return true;
    } catch (e) {
      print("Erreur lors de la suppression du fournisseur: $e");
      return false;
    }
  }

  // Changer le statut actif/inactif d'un fournisseur
  Future<void> changerStatutFournisseur(
      String idFournisseur, bool nouveauStatut,
      {String? storeId,
      String? storeName,
      String? nomFournisseur,
      String? userName,
      String? userId}) async {
    try {
      // Utiliser le FirebaseHelper pour mettre à jour uniquement le champ isActive
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionName,
        documentId: idFournisseur,
        data: {
          'isActive': nouveauStatut,
          'dateModification': FieldValue.serverTimestamp(),
        },
        merge: true,
      );

      // Si le nomFournisseur n'est pas fourni, essayer de le récupérer
      String fournisseurNom = nomFournisseur ?? '';
      if (fournisseurNom.isEmpty) {
        DocumentSnapshot doc = await _firebaseHelper.getDocument(
          collectionPath: _collectionName,
          documentId: idFournisseur,
        );
        if (doc.exists) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          fournisseurNom = data['nomFournisseur'] ?? 'Fournisseur inconnu';
        }
      }

      // Créer la notification si storeId et storeName sont fournis
      if (storeId != null && storeName != null && fournisseurNom.isNotEmpty) {
        await _notificationService.createSupplierNotification(
            storeId: storeId,
            storeName: storeName,
            supplierName: fournisseurNom,
            action: 'status_change',
            supplierId: idFournisseur,
            isActive: nouveauStatut,
            userId: userId,
            userName: userName);
      }
    } catch (e) {
      throw Exception("Erreur lors du changement de statut du fournisseur: $e");
    }
  }

  // Écouter les changements sur la collection des fournisseurs
  Stream<List<Fournisseur>> ecouterFournisseurs() {
    try {
      // Utiliser le FirebaseHelper pour écouter la collection
      return _firebaseHelper
          .listenToCollection(collectionPath: _collectionName)
          .map((QuerySnapshot snapshot) {
        return snapshot.docs.map((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          return Fournisseur(
            idFournisseur: doc.id,
            nomFournisseur: data['nomFournisseur'] ?? '',
            contact: data['contact'] ?? '',
            pays: data['pays'] ?? '',
            photoUrl: data['photoUrl'] ?? '',
            isActive: data['isActive'] ?? true,
          );
        }).toList();
      });
    } catch (e) {
      throw Exception("Erreur lors de l'écoute des fournisseurs: $e");
    }
  }
}
