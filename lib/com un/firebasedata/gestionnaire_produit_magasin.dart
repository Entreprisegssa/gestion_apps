import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';


class GestionnaireProduitsMagasin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();

  // Instance du service de reporting
  final ServiceReportingOptimiseNew _reportingService =
      ServiceReportingOptimiseNew(); // Ajout du service
  /// Lance la mise à jour des rapports en arrière-plan sans bloquer l'exécution
  void _triggerReportUpdateInBackground(String operation) {
    // Utilise Future.microtask pour exécuter sur un autre isolate/thread
    Future.microtask(() async {
      try {
        _reportingService.triggerReportUpdateNonBlocking();
        print(
            'Mise à jour des rapports ($operation) exécutée avec succès en arrière-plan');
      } catch (e) {
        print(
            'Erreur lors de la mise à jour des rapports en arrière-plan ($operation): $e');
        // Pas besoin de gérer l'erreur davantage puisque c'est en arrière-plan
      }
    });
  }

  /// Récupérer la liste des produits actifs pour un magasin spécifique
  Future<List<ProduitMagasin>> getProduitsMagasin(String magasinId) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .where('isActif', isEqualTo: true)
          .get();

      final List<ProduitMagasin> produitsMagasin = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ProduitMagasin(
          idProduit: doc.id,
          nomProduit: data['nomProduit'] ?? '',
          categorie: data['categorie'] ?? '',
          categorieId: data['categorieId'] ?? '',
          unite: data['unite'] ?? 'Kg',
          isActif: data['isActif'] ?? true,
          qte: data['qte'] ?? 0,
          qteCritique: data['qteCritique'] ?? 10,
          reference: data['reference'] ?? '',
          prixVente: List<Map<String, dynamic>>.from(data['prixVente'] ?? []),
          prixAchat: List<Map<String, dynamic>>.from(data['prixAchat'] ?? []),
        );
      }).toList();

      return produitsMagasin;
    } catch (e) {
      print('Erreur lors de la récupération des produits du magasin: $e');
      return [];
    }
  }

  /// Récupérer la liste de tous les produits pour un magasin spécifique
  Future<List<ProduitMagasin>> getToutProduitsMagasin(String magasinId) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .get();

      final List<ProduitMagasin> produitsMagasin = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ProduitMagasin(
          idProduit: doc.id,
          nomProduit: data['nomProduit'] ?? '',
          categorie: data['categorie'] ?? '',
          categorieId: data['categorieId'] ?? '',
          unite: data['unite'] ?? 'Kg',
          isActif: data['isActif'] ?? true,
          qte: data['qte'] ?? 0,
          qteCritique: data['qteCritique'] ?? 10,
          reference: data['reference'] ?? '',
          prixVente: List<Map<String, dynamic>>.from(data['prixVente'] ?? []),
          prixAchat: List<Map<String, dynamic>>.from(data['prixAchat'] ?? []),
        );
      }).toList();

      return produitsMagasin;
    } catch (e) {
      print('Erreur lors de la récupération des produits du magasin: $e');
      return [];
    }
  }

  /// Récupérer la liste des produits actifs pour le magasin de l'utilisateur actuel
  Future<List<ProduitMagasin>> getProduitsMagasinUtilisateur(
      Map<String, dynamic> userData) async {
    final magasinStatus = Utils.checkUserMagasinStatus(userData);

    if (!magasinStatus['isInMagasin'] || magasinStatus['magasinId'] == null) {
      return [];
    }

    return getProduitsMagasin(magasinStatus['magasinId']);
  }

  /// Récupérer les informations d'un produit spécifique dans un magasin
  Future<ProduitMagasin?> getProduitMagasin(
      String magasinId, String produitId) async {
    try {
      final DocumentSnapshot doc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return ProduitMagasin(
          idProduit: doc.id,
          nomProduit: data['nomProduit'] ?? '',
          categorie: data['categorie'] ?? '',
          categorieId: data['categorieId'] ?? '',
          unite: data['unite'] ?? 'Kg',
          isActif: data['isActif'] ?? true,
          qte: data['qte'] ?? 0,
          qteCritique: data['qteCritique'] ?? 10,
          reference: data['reference'] ?? '',
          prixVente: List<Map<String, dynamic>>.from(data['prixVente'] ?? []),
          prixAchat: List<Map<String, dynamic>>.from(data['prixAchat'] ?? []),
        );
      }

      return null;
    } catch (e) {
      print('Erreur lors de la récupération du produit: $e');
      return null;
    }
  }

  /// Mettre à jour le stock d'un produit dans un magasin
  Future<bool> updateStockProduit(
      String magasinId, String produitId, num nouvQte,
      [String? userId, String? userName]) async {
    try {
      // Récupérer les données actuelles du produit
      DocumentSnapshot produitDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!produitDoc.exists) {
        return false;
      }

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      String nomProduit = produitData['nomProduit'] ?? 'Produit';
      num qteActuelle = produitData['qte'] ?? 0;
      num qteCritique = produitData['qteCritique'] ?? 0;

      // Mettre à jour le stock
      await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .update({
        'qte': nouvQte,
        'lastUpdate': Timestamp.now(),
      });

      // Récupérer le nom du magasin
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      String storeName = 'Magasin';
      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin';
      }
      // Après ligne 151-157 (updateStockProduit):
      _triggerReportUpdateInBackground('modification_stock');
      // Calculer la différence
      num difference = nouvQte - qteActuelle;

      // Notification de mise à jour du stock
      await _notificationService.createStockNotification(
        storeId: magasinId,
        storeName: storeName,
        productName: nomProduit,
        quantity: difference,
        operation: 'adjustment',
        userId: userId,
        userName: userName,
        additionalInfo: 'Stock mis à jour de $qteActuelle à $nouvQte',
      );

      // Vérifier si le stock critique est atteint
      if (nouvQte <= qteCritique) {
        await _notificationService.createStockNotification(
          storeId: magasinId,
          storeName: storeName,
          productName: nomProduit,
          quantity: nouvQte,
          operation: 'low_stock',
          userId: userId,
          userName: userName,
          additionalInfo: 'Stock critique atteint (seuil: $qteCritique)',
        );
      }
// Déclencher la mise à jour des rapports après modification du stock

      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour du stock: $e');
      return false;
    }
  }

  /// Mettre à jour la quantité critique d'un produit dans un magasin
  Future<bool> updateQteCritiqueProduit(
      String magasinId, String produitId, int nouvelleQteCritique,
      [String? userId, String? userName]) async {
    try {
      // Récupérer les données actuelles du produit
      DocumentSnapshot produitDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!produitDoc.exists) {
        return false;
      }

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      String nomProduit = produitData['nomProduit'] ?? 'Produit';
      int qteCritiqueActuelle = produitData['qteCritique'] ?? 0;
      num qteActuelle = produitData['qte'] ?? 0;

      // Mettre à jour la quantité critique
      await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .update({
        'qteCritique': nouvelleQteCritique,
        'lastUpdate': Timestamp.now(),
      });

      // Récupérer le nom du magasin
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      String storeName = 'Magasin';
      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin';
      }

      // Notification de mise à jour de la quantité critique
      await _notificationService.createInventoryNotification(
        storeId: magasinId,
        storeName: storeName,
        productName: nomProduit,
        action: 'threshold_change',
        oldValue: qteCritiqueActuelle,
        newValue: nouvelleQteCritique,
        userId: userId,
        userName: userName,
        productId: produitId,
      );

      // Si le stock actuel est déjà en dessous du nouveau seuil critique
      if (qteActuelle <= nouvelleQteCritique) {
        await _notificationService.createStockNotification(
          storeId: magasinId,
          storeName: storeName,
          productName: nomProduit,
          quantity: qteActuelle,
          operation: 'low_stock',
          userId: userId,
          userName: userName,
          additionalInfo:
              'Stock critique atteint avec le nouveau seuil ($nouvelleQteCritique)',
        );
      }

      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour de la quantité critique: $e');
      return false;
    }
  }

  /// Mettre à jour le prix de vente d'un produit avec date d'entrée en vigueur
  Future<bool> updatePrixVenteProduit(String magasinId, String produitId,
      num nouveauPrix, DateTime dateEntreeVigueur,
      [String? userId, String? userName]) async {
    try {
      // Récupérer le document pour obtenir la liste actuelle des prix
      DocumentSnapshot doc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!doc.exists) {
        return false;
      }

      // Obtenir les données actuelles
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      String nomProduit = data['nomProduit'] ?? 'Produit';

      // Récupérer la liste des prix ou créer une nouvelle liste si elle n'existe pas
      List<Map<String, dynamic>> prixVenteList =
          List<Map<String, dynamic>>.from(data['prixVente'] ?? []);

      // Trouver l'ancien prix de vente (le plus récent)
      num? ancienPrix;
      if (prixVenteList.isNotEmpty) {
        try {
          prixVenteList.sort((a, b) {
            Timestamp dateA =
                a['dateCreation'] ?? Timestamp.fromMillisecondsSinceEpoch(0);
            Timestamp dateB =
                b['dateCreation'] ?? Timestamp.fromMillisecondsSinceEpoch(0);
            return dateB.compareTo(dateA);
          });
          ancienPrix = prixVenteList.first['prixVente'];
        } catch (e) {
          print('Erreur lors du tri des prix: $e');
        }
      }

      // S'assurer que dateEntreeVigueur n'est jamais null
      final dateEffective = dateEntreeVigueur;

      // Convertir en Timestamp pour Firestore
      final dateTimestamp = Timestamp.fromDate(dateEffective);

      // Ajouter le nouveau prix avec date d'entrée en vigueur
      prixVenteList.add({
        'prixVente': nouveauPrix,
        'dateCreation': Timestamp.now(),
        'dateEntreeVigueur': dateTimestamp,
        'creePar': userName ?? 'Système',
        'creerParId': userId ?? '',
      });

      // Mettre à jour le document
      await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .update({
        'prixVente': prixVenteList,
        'lastUpdate': Timestamp.now(),
      });

      // Récupérer le nom du magasin
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      String storeName = 'Magasin';
      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin';
      }

      // Notification de changement de prix
      await _notificationService.createPriceAdjustmentNotification(
        storeId: magasinId,
        storeName: storeName,
        productName: nomProduit,
        oldPrice: ancienPrix?.toDouble() ?? 0.0,
        newPrice: nouveauPrix.toDouble(),
        userId: userId,
        userName: userName,
        productId: produitId,
      );

      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour du prix de vente: $e');
      return false;
    }
  }

  /// Ajouter un produit existant à un magasin
  Future<bool> ajouterProduitAuMagasin(
      String magasinId, String produitId, Map<String, dynamic> donneesProduit,
      [String? userId, String? userName]) async {
    try {
      // Vérifier si le produit existe déjà dans le magasin
      final DocumentSnapshot existingDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      String nomProduit = donneesProduit['nomProduit'] ?? 'Produit';
      bool productAlreadyExists = existingDoc.exists;
      bool wasInactive = false;

      if (existingDoc.exists) {
        // Mettre à jour si le produit existe mais est inactif
        Map<String, dynamic> existingData =
            existingDoc.data() as Map<String, dynamic>;
        if (!existingData['isActif']) {
          wasInactive = true;
          await _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .doc(produitId)
              .update({
            'isActif': true,
            'lastUpdate': Timestamp.now(),
          });
        }
      } else {
        // Créer le produit dans le magasin
        await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId)
            .set({
          ...donneesProduit,
          'idProduit': produitId,
          'qte': 0,
          'qteCritique': 10,
          'isActif': true,
          'dateCreation': Timestamp.now(),
          'lastUpdate': Timestamp.now(),
        });
      }

      // Récupérer le nom du magasin
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      // Déclencher la mise à jour des rapports suite à l'ajout d'un produi
// Après ligne 366 (ajouterProduitAuMagasin):
      _triggerReportUpdateInBackground('ajout_produit');

      String storeName = 'Magasin';
      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin';
      }

      // Créer la notification appropriée
      if (productAlreadyExists && wasInactive) {
        // Le produit existait mais était inactif, il a été réactivé
        await _notificationService.createProductNotification(
          storeId: magasinId,
          storeName: storeName,
          productName: nomProduit,
          action: 'update',
          userId: userId,
          userName: userName,
          additionalData: {
            'action': 'Produit réactivé',
            'productId': produitId,
          },
        );
      } else if (!productAlreadyExists) {
        // Le produit est vraiment nouveau
        await _notificationService.createProductNotification(
          storeId: magasinId,
          storeName: storeName,
          productName: nomProduit,
          action: 'create',
          userId: userId,
          userName: userName,
          additionalData: {
            'categorie': donneesProduit['categorie'] ?? '',
            'unite': donneesProduit['unite'] ?? '',
            'qteCritique': 10,
            'productId': produitId,
          },
        );
      }

      return true;
    } catch (e) {
      print('Erreur lors de l\'ajout du produit au magasin: $e');
      return false;
    }
  }

  /// Désactiver un produit dans un magasin
  Future<bool> desactiverProduitDansMagasin(String magasinId, String produitId,
      [String? userId, String? userName]) async {
    try {
      // Récupérer les données actuelles du produit
      DocumentSnapshot produitDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!produitDoc.exists) {
        return false;
      }

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      String nomProduit = produitData['nomProduit'] ?? 'Produit';

      // Désactiver le produit
      await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .update({
        'isActif': false,
        'lastUpdate': Timestamp.now(),
      });

      // Récupérer le nom du magasin
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      // Déclencher la mise à jour des rapports après désactivation du produit
      // Après ligne 426 (desactiverProduitDansMagasin):
      _triggerReportUpdateInBackground('desactivation_produit');

      String storeName = 'Magasin';
      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin';
      }

      // Notification de désactivation
      await _notificationService.createProductNotification(
        storeId: magasinId,
        storeName: storeName,
        productName: nomProduit,
        action: 'delete',
        userId: userId,
        userName: userName,
        additionalData: {
          'productId': produitId,
          'stockRemaining': produitData['qte'] ?? 0,
        },
      );

      return true;
    } catch (e) {
      print('Erreur lors de la désactivation du produit: $e');
      return false;
    }
  }

  /// Obtenir le dernier prix d'achat d'un produit
  Map<String, dynamic>? getDernierPrixAchat(ProduitMagasin produit) {
    if (produit.prixAchat.isEmpty) {
      return null;
    }

    try {
      final prixTriesParDate =
          List<Map<String, dynamic>>.from(produit.prixAchat)
            ..sort((a, b) {
              Timestamp? dateA;
              Timestamp? dateB;

              if (a['date'] != null) {
                dateA = a['date'] as Timestamp;
              } else {
                dateA = a['dateCreation'] != null
                    ? a['dateCreation'] as Timestamp
                    : Timestamp.fromMillisecondsSinceEpoch(0);
              }

              if (b['date'] != null) {
                dateB = b['date'] as Timestamp;
              } else {
                dateB = b['dateCreation'] != null
                    ? b['dateCreation'] as Timestamp
                    : Timestamp.fromMillisecondsSinceEpoch(0);
              }

              return dateB.compareTo(dateA);
            });

      return prixTriesParDate.first;
    } catch (e) {
      print('Erreur lors du tri des prix d\'achat: $e');
      return produit.prixAchat.first;
    }
  }

  /// Obtenir le prix de vente le plus récent d'un produit
  Map<String, dynamic>? getDernierPrixVente(ProduitMagasin produit) {
    if (produit.prixVente.isEmpty) {
      return null;
    }

    try {
      final prixTriesParDate =
          List<Map<String, dynamic>>.from(produit.prixVente)
            ..sort((a, b) {
              Timestamp dateA;
              Timestamp dateB;

              try {
                dateA = a['dateCreation'] != null
                    ? a['dateCreation'] as Timestamp
                    : Timestamp.fromMillisecondsSinceEpoch(0);
              } catch (e) {
                dateA = Timestamp.fromMillisecondsSinceEpoch(0);
              }

              try {
                dateB = b['dateCreation'] != null
                    ? b['dateCreation'] as Timestamp
                    : Timestamp.fromMillisecondsSinceEpoch(0);
              } catch (e) {
                dateB = Timestamp.fromMillisecondsSinceEpoch(0);
              }

              return dateB.compareTo(dateA);
            });

      return prixTriesParDate.first;
    } catch (e) {
      print('Erreur lors du tri des prix de vente: $e');
      return produit.prixVente.isNotEmpty ? produit.prixVente.first : null;
    }
  }
}
