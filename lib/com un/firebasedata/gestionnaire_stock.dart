import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';

class GestionnaireStock {
  // Instance singleton
  static final GestionnaireStock _instance = GestionnaireStock._internal();

  factory GestionnaireStock() {
    return _instance;
  }

  GestionnaireStock._internal();

  // Instance du service de notification
  final NotificationService _notificationService = NotificationService();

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

  // Instance du service de reporting
  final ServiceReportingOptimiseNew _reportingService =
      ServiceReportingOptimiseNew(); // Ajout du service

  // Récupérer tous les bons d'entrée en stock pour un magasin spécifique
  Future<List<EntreeEnStock>> recupererEntreesEnStockParMagasin(
      String magasinId) async {
    try {
      // Référence à la collection des entrées de stock pour ce magasin
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .orderBy('dateCreation',
              descending: true) // Trier par date de création
          .get();

      // Convertir les documents Firestore en objets EntreeEnStock
      List<EntreeEnStock> entreesEnStock = querySnapshot.docs.map((doc) {
        // Convertir les données du document en Map
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Convertir les produits
        List<ModelProduitBon> produits = (data['produits'] as List)
            .map((produitData) => ModelProduitBon(
                  id: produitData['id'],
                  nom: produitData['nom'],
                  unite: produitData['unite'],
                  qte: produitData['qte'] as num,
                  prixAchat: produitData['prixAchat'] as num,
                ))
            .toList();

        // Créer l'objet EntreeEnStock
        return EntreeEnStock(
          id: doc.id,
          numBon: data['numBon'],
          fournisseur: data['fournisseur'],
          fournisseurId: data['fournisseurId'],
          dateLivraison: data['dateLivraison'],
          produits: produits,
          magasinId: data['magasinId'],
          userId: data['userId'],
          dateCreation: data['dateCreation'],
        );
      }).toList();

      return entreesEnStock;
    } catch (e) {
      print('Erreur lors de la récupération des entrées en stock: $e');
      return [];
    }
  }

  // Supprimer un bon d'entrée en stock par son ID de document
  Future<bool> supprimerEntreeEnStock(String magasinId, String documentId,
      {String? userId, String? userName}) async {
    try {
      // Récupérer d'abord les données du bon avant suppression
      DocumentSnapshot bonSnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .doc(documentId)
          .get();

      // Vérifier si le bon existe
      if (!bonSnapshot.exists) {
        print(
            'Le bon avec l\'ID $documentId n\'existe pas dans le magasin $magasinId');
        return false;
      }

      // Extraire les données du bon
      Map<String, dynamic> bonData = bonSnapshot.data() as Map<String, dynamic>;

      // Récupérer le nom du magasin
      DocumentSnapshot magasinDoc = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .get();

      String storeName = 'Magasin';
      if (magasinDoc.exists) {
        final magasinData = magasinDoc.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin';
      }

      // Annuler la mise à jour du stock (soustraire les quantités)
      await _annulerMiseAJourStock(magasinId, bonData,
          userId: userId, userName: userName);

      // Supprimer le document après avoir annulé les mises à jour de stock
      await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .doc(documentId)
          .delete();

      // ======== NOTIFICATION POUR LA SUPPRESSION DU BON ========
      // Préparer les informations sur les produits pour la notification
      int nombreProduits = 0;
      String produitsInfo = '';
      num valeurTotale = 0;

      if (bonData.containsKey('produits') && bonData['produits'] != null) {
        List<dynamic> produits = bonData['produits'];
        nombreProduits = produits.length;

        // Calculer la valeur totale
        for (var produit in produits) {
          num qte = produit['qte'];
          num prixAchat = produit['prixAchat'];
          valeurTotale += qte * prixAchat;
        }

        // Préparer un résumé des produits (max 3)
        List<String> produitsNoms = [];
        for (int i = 0; i < produits.length && i < 3; i++) {
          String nom = produits[i]['nom'] ?? 'Produit';
          num qte = produits[i]['qte'];
          String unite = produits[i]['unite'] ?? '';
          produitsNoms.add('$nom ($qte $unite)');
        }

        produitsInfo = produitsNoms.join(', ');
        if (produits.length > 3) {
          produitsInfo += ' et ${produits.length - 3} autre(s) produit(s)';
        }
      }

      await _notificationService.createStockNotification(
        storeId: magasinId,
        storeName: storeName,
        productName: '$nombreProduits produits',
        quantity: nombreProduits,
        operation: 'entry',
        userId: userId,
        userName: userName,
        additionalInfo:
            'Suppression du bon ${bonData['numBon'] ?? documentId} - Fournisseur: ${bonData['fournisseur'] ?? 'Non spécifié'}\nProduits: $produitsInfo\nValeur: ${valeurTotale.toStringAsFixed(2)} FCFA',
      );
// AJOUTEZ CECI:
// Déclencher la mise à jour des rapports après modification des stocks
      try {
        _triggerReportUpdateInBackground('suppression_bon_entree');
      } catch (e) {
        print('Erreur lors de la mise à jour des rapports: $e');
        // Ne pas bloquer le processus si la mise à jour des rapports échoue
      }
      print(
          'Bon avec l\'ID $documentId supprimé avec succès du magasin $magasinId');
      return true;
    } catch (e) {
      print('Erreur lors de la suppression de l\'entrée en stock: $e');
      return false;
    }
  }

  // Méthode pour annuler la mise à jour des stocks lors de la suppression d'un bon
  Future<void> _annulerMiseAJourStock(
      String magasinId, Map<String, dynamic> bonData,
      {String? userId, String? userName}) async {
    try {
      // Vérifier que le bon contient des produits
      if (!bonData.containsKey('produits') || bonData['produits'] == null) {
        print('Le bon ne contient pas de produits');
        return;
      }

      // Récupérer les produits du bon
      List<dynamic> produits = bonData['produits'];

      // Batch pour effectuer toutes les mises à jour en une seule transaction
      WriteBatch batch = FirebaseFirestore.instance.batch();

      // Pour chaque produit du bon, mettre à jour le stock
      for (var produit in produits) {
        String produitId = produit['id'];
        num quantite = produit['qte'];

        // Référence au document du produit
        DocumentReference produitRef = FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId);

        // Récupérer le produit pour avoir la quantité actuelle
        DocumentSnapshot produitSnapshot = await produitRef.get();

        if (produitSnapshot.exists) {
          Map<String, dynamic> produitData =
              produitSnapshot.data() as Map<String, dynamic>;
          num stockActuel = produitData['qte'] ?? 0;

          // Calculer le nouveau stock (soustraire la quantité)
          // Utiliser max pour éviter d'avoir un stock négatif
          num nouveauStock =
              (stockActuel - quantite) < 0 ? 0 : (stockActuel - quantite);

          // Ajouter l'opération au batch
          batch.update(produitRef, {'qte': nouveauStock});
        }
      }

      // Exécuter le batch pour toutes les mises à jour en une seule transaction
      await batch.commit();
// AJOUTEZ CECI:
// Déclencher la mise à jour des rapports après modification des stocks
      _triggerReportUpdateInBackground('suppression_bon_entree');
      // ======== NOTIFICATION POUR L'ANNULATION DES MISES À JOUR DE STOCK ========
      // Récupérer le nom du magasin
      DocumentSnapshot magasinDoc = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .get();

      String storeName = 'Magasin';
      if (magasinDoc.exists) {
        final magasinData = magasinDoc.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin';
      }

      // Notifier pour chaque produit dont le stock a été modifié
      for (var produit in produits) {
        String produitId = produit['id'];
        String produitNom = produit['nom'] ?? 'Produit';
        num quantite = produit['qte'];

        // Récupérer le stock actuel après modification
        DocumentSnapshot produitSnapshot = await FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId)
            .get();

        num stockFinal = 0;
        if (produitSnapshot.exists) {
          Map<String, dynamic> produitData =
              produitSnapshot.data() as Map<String, dynamic>;
          stockFinal = produitData['qte'] as num? ?? 0;
        }

        await _notificationService.createStockNotification(
          storeId: magasinId,
          storeName: storeName,
          productName: produitNom,
          quantity: -quantite, // Quantité négative pour indiquer la diminution
          operation: 'adjustment',
          userId: userId,
          userName: userName,
          additionalInfo:
              'Annulation due à la suppression du bon ${bonData['numBon'] ?? ''} - Stock actuel: $stockFinal ${produit['unite'] ?? ''}',
        );

        // Vérifier si le produit est maintenant en dessous du seuil critique
        if (produitSnapshot.exists) {
          Map<String, dynamic> produitData =
              produitSnapshot.data() as Map<String, dynamic>;
          if (produitData.containsKey('qteCritique') &&
              produitData['qteCritique'] != null &&
              stockFinal <= produitData['qteCritique']) {
            await _notificationService.createStockNotification(
              storeId: magasinId,
              storeName: storeName,
              productName: produitNom,
              quantity: stockFinal,
              operation: 'low_stock',
              userId: userId,
              userName: userName,
              additionalInfo:
                  'Stock critique atteint après annulation (seuil: ${produitData['qteCritique']})',
            );
          }
        }
      }

      print('Stock mis à jour après suppression du bon');
    } catch (e) {
      print('Erreur lors de l\'annulation de la mise à jour du stock: $e');
      throw e; // Propager l'erreur pour que la fonction appelante puisse la gérer
    }
  }
}
