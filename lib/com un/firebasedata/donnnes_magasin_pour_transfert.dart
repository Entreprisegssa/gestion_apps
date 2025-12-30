import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_produit_magasin.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';

/// Classe pour gérer les données nécessaires aux transferts de produits entre magasins
class DonneesPourTransfert {
  // Instance singleton
  static final DonneesPourTransfert _instance =
      DonneesPourTransfert._internal();

  factory DonneesPourTransfert() {
    return _instance;
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GestionnaireProduitsMagasin _gestionnaireProduits =
      GestionnaireProduitsMagasin();

  // Instance du service de notification
  final NotificationService _notificationService = NotificationService();

  DonneesPourTransfert._internal();

  /// Récupère la liste des magasins disponibles pour le transfert
  /// (uniquement les 3 types de magasins de vente, sauf celui où l'utilisateur est connecté)
  Future<List<Magasin>> getMagasinsDisponiblesPourTransfert(
      Map<String, dynamic> userData) async {
    try {
      // Vérifier si l'utilisateur est dans un magasin
      final magasinStatus = Utils.checkUserMagasinStatus(userData);

      if (!magasinStatus['isInMagasin'] || magasinStatus['magasinId'] == null) {
        // L'utilisateur n'est pas dans un magasin, retourner une liste vide
        return [];
      }

      // Récupérer l'ID du magasin courant
      final String magasinCourantId = magasinStatus['magasinId'];

      // Définir les 3 types de magasins de vente autorisés
      final List<String> typesMagasinsVente = [
        'Magasin Principal',
        'Magasin Central',
        'Sous magasin'
      ];

      // Récupérer uniquement les magasins de vente depuis Firestore
      QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .where('typeMagasin', whereIn: typesMagasinsVente)
          .where('actif',
              isEqualTo: true) // Optionnel: filtrer les magasins actifs
          .get();

      List<Magasin> magasinsVente = snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return Magasin(
          id: doc.id,
          nom: data['nom'] ?? 'Sans nom',
          ville: data['ville'] ?? '',
          type: data['typeMagasin'] ?? 'Standard',
          photo: data['image'] ?? '',
        );
      }).toList();

      // Filtrer pour exclure le magasin courant
      return magasinsVente
          .where((magasin) => magasin.id != magasinCourantId)
          .toList();
    } catch (e) {
      print(
          'Erreur lors de la récupération des magasins de vente disponibles pour transfert: $e');
      return [];
    }
  }

  /// Récupère la liste des produits disponibles dans le magasin courant pour le transfert
  Future<List<ProduitCentreDeContole>> getProduitsDuMagasinCourant(
      Map<String, dynamic> userData) async {
    try {
      // Vérifier si l'utilisateur est dans un magasin
      final magasinStatus = Utils.checkUserMagasinStatus(userData);

      if (!magasinStatus['isInMagasin'] || magasinStatus['magasinId'] == null) {
        print('Utilisateur non dans un magasin');
        return [];
      }

      // Récupérer l'ID du magasin courant
      final String magasinCourantId = magasinStatus['magasinId'];
      print('ID du magasin courant: $magasinCourantId');

      // Utiliser GestionnaireProduitsMagasin pour récupérer les produits
      final produitsMagasin =
          await _gestionnaireProduits.getProduitsMagasin(magasinCourantId);

      if (produitsMagasin.isEmpty) {
        print('Aucun produit trouvé dans le magasin');
        return [];
      }

      print('Nombre de produits récupérés: ${produitsMagasin.length}');

      // Convertir les ProduitMagasin en ProduitCentreDeContole
      List<ProduitCentreDeContole> produits = produitsMagasin.map((produit) {
        // Récupérer le dernier prix de vente en utilisant la méthode du gestionnaire
        var dernierPrixVenteMap =
            _gestionnaireProduits.getDernierPrixVente(produit);
        num prixVente = dernierPrixVenteMap != null
            ? (dernierPrixVenteMap['prixVente'] ?? 0)
            : 0;

        // Récupérer le dernier prix d'achat en utilisant la méthode du gestionnaire
        var dernierPrixAchatMap =
            _gestionnaireProduits.getDernierPrixAchat(produit);
        num prixAchat = dernierPrixAchatMap != null
            ? (dernierPrixAchatMap['prixAchat'] ?? 0)
            : 0;

        print(
            'Produit converti: ${produit.nomProduit}, Prix achat: $prixAchat, Prix vente: $prixVente');

        return ProduitCentreDeContole(
          idProduit: produit.idProduit,
          nomProduit: produit.nomProduit,
          categorie: produit.categorie,
          unite: produit.unite,
          isActif: produit.isActif,
          qte: produit.qte,
          prixAchat: prixAchat,
          prixVente: prixVente,
        );
      }).toList();

      return produits;
    } catch (e) {
      print(
          'Erreur lors de la récupération des produits du magasin courant: $e');
      return [];
    }
  }

  /// Récupère le magasin courant où l'utilisateur est connecté
  Future<Magasin?> getMagasinCourant(Map<String, dynamic> userData) async {
    try {
      // Vérifier si l'utilisateur est dans un magasin
      final magasinStatus = Utils.checkUserMagasinStatus(userData);

      if (!magasinStatus['isInMagasin'] || magasinStatus['magasinId'] == null) {
        // L'utilisateur n'est pas dans un magasin
        return null;
      }

      // Récupérer l'ID du magasin courant
      final String magasinCourantId = magasinStatus['magasinId'];

      // Récupérer le magasin courant directement depuis Firestore
      DocumentSnapshot doc =
          await _firestore.collection('magasins').doc(magasinCourantId).get();

      if (!doc.exists) {
        return null;
      }

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      return Magasin(
        id: doc.id,
        nom: data['nom'] ?? 'Sans nom',
        ville: data['ville'] ?? '',
        type: data['typeMagasin'] ?? 'Standard',
        photo: data['image'] ?? '',
      );
    } catch (e) {
      print('Erreur lors de la récupération du magasin courant: $e');
      return null;
    }
  }

  /// Vérifie si un produit a suffisamment de stock dans le magasin courant pour le transfert
  Future<bool> verifierDisponibiliteStock(String produitId,
      double quantiteATransferer, Map<String, dynamic> userData,
      {String? destMagasinId,
      String? destMagasinNom,
      String? userId,
      String? userName}) async {
    try {
      // Vérifier si l'utilisateur est dans un magasin
      final magasinStatus = Utils.checkUserMagasinStatus(userData);

      if (!magasinStatus['isInMagasin'] || magasinStatus['magasinId'] == null) {
        return false;
      }

      // Récupérer l'ID du magasin courant
      final String magasinCourantId = magasinStatus['magasinId'];

      // Récupérer le nom du magasin courant
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinCourantId).get();

      String sourceMagasinNom = 'Magasin';
      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        sourceMagasinNom = magasinData['nom'] ?? 'Magasin';
      }

      // Récupérer le document du produit
      final docProduit = await _firestore
          .collection('magasins')
          .doc(magasinCourantId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!docProduit.exists) {
        return false;
      }

      final data = docProduit.data() as Map<String, dynamic>;
      final String nomProduit = data['nomProduit'] ?? 'Produit';
      final String unite = data['unite'] ?? '';

      // Utiliser la clé 'qte' comme dans les autres classes du codebase
      final double stockDisponible = (data['qte'] ?? 0).toDouble();

      // Vérifier si le stock est suffisant
      bool stockSuffisant = stockDisponible >= quantiteATransferer;

      // ======== NOTIFICATION SI STOCK INSUFFISANT ========
      if (!stockSuffisant) {
        // Notification pour l'utilisateur qui tente le transfert
        await _notificationService.createStockNotification(
          storeId: magasinCourantId,
          storeName: sourceMagasinNom,
          productName: nomProduit,
          quantity: stockDisponible,
          operation: 'transfer',
          userId: userId,
          userName: userName,
          additionalInfo:
              'Stock insuffisant pour transfert : demandé $quantiteATransferer $unite, disponible $stockDisponible $unite vers $destMagasinNom',
        );

        // Notification système d'alerte pour l'équipe
        await _notificationService.createSystemNotification(
          title: 'Tentative de transfert échouée',
          body:
              'Stock insuffisant de $nomProduit pour transfert vers $destMagasinNom',
          storeId: magasinCourantId,
          storeName: sourceMagasinNom,
          userId: userId,
          userName: userName,
          type: 'warning',
          additionalData: {
            'productId': produitId,
            'productName': nomProduit,
            'demandee': quantiteATransferer,
            'disponible': stockDisponible,
            'unite': unite,
            'sourceStoreId': magasinCourantId,
            'sourceStoreName': sourceMagasinNom,
            'destStoreId': destMagasinId,
            'destStoreName': destMagasinNom,
          },
        );
      }

      return stockSuffisant;
    } catch (e) {
      print('Erreur lors de la vérification du stock disponible: $e');
      return false;
    }
  }

  /// Récupère les noms des produits disponibles dans le magasin courant
  Future<List<String>> getNomsProduitsDuMagasinCourant(
      Map<String, dynamic> userData) async {
    final produits = await getProduitsDuMagasinCourant(userData);
    return produits.map((produit) => produit.nomProduit).toList();
  }

  /// Vérifier si un produit existe dans le magasin de destination
  Future<bool> verifierExistenceProduitDestination(
      String produitId, String destMagasinId) async {
    try {
      DocumentSnapshot produitDoc = await _firestore
          .collection('magasins')
          .doc(destMagasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      return produitDoc.exists;
    } catch (e) {
      print(
          'Erreur lors de la vérification de l\'existence du produit en destination: $e');
      return false;
    }
  }

  /// Préparer les données pour l'historique du transfert
  Map<String, dynamic> prepareDataForTransfertHistory({
    required String sourceMagasinId,
    required String sourceMagasinNom,
    required String destMagasinId,
    required String destMagasinNom,
    required List<Map<String, dynamic>> produits,
    required String userId,
    required String userName,
  }) {
    return {
      'sourceStoreId': sourceMagasinId,
      'sourceStoreName': sourceMagasinNom,
      'destStoreId': destMagasinId,
      'destStoreName': destMagasinNom,
      'products': produits,
      'transferId': Timestamp.now().millisecondsSinceEpoch.toString(),
      'createdBy': userId,
      'createdByName': userName,
      'createdAt': Timestamp.now(),
      'status': 'pending',
    };
  }

  /// Créer une notification pour le transfert initié
  Future<void> createTransferInitiatedNotification({
    required String sourceMagasinId,
    required String sourceMagasinNom,
    required String destMagasinId,
    required String destMagasinNom,
    required List<Map<String, dynamic>> produits,
    required String userId,
    required String userName,
    required String transferId,
  }) async {
    try {
      // Créer une notification pour la source
      await _notificationService.createTransferNotification(
        sourceStoreId: sourceMagasinId,
        sourceStoreName: sourceMagasinNom,
        destStoreId: destMagasinId,
        destStoreName: destMagasinNom,
        products: produits,
        userId: userId,
        userName: userName,
        transferId: transferId,
      );

      // Notification additionnelle pour l'administrateur du magasin de destination
      final int productCount = produits.length;
      String productsInfo = '';

      if (productCount > 0) {
        Map<String, dynamic> firstProduct = produits.first;
        String firstName = firstProduct['nomProduit'] ?? 'Produit';
        double firstQty = (firstProduct['quantite'] ?? 0).toDouble();

        if (productCount == 1) {
          productsInfo = '$firstName (${firstQty.toString()})';
        } else {
          productsInfo =
              '$firstName (${firstQty.toString()}) et ${productCount - 1} autre(s) produit(s)';
        }
      }

      await _notificationService.createSystemNotification(
        title: 'Nouveau transfert à recevoir',
        body: 'Transfert de $productsInfo de $sourceMagasinNom',
        storeId: destMagasinId,
        storeName: destMagasinNom,
        userId: userId,
        userName: userName,
        type: 'info',
        additionalData: {
          'transferId': transferId,
          'productCount': productCount,
          'sourceStoreId': sourceMagasinId,
          'sourceStoreName': sourceMagasinNom,
        },
      );
    } catch (e) {
      print('Erreur lors de la création des notifications de transfert: $e');
    }
  }
}
