import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';


class GestionnaireAjustementBon {
  // Instance singleton
  static final GestionnaireAjustementBon _instance =
      GestionnaireAjustementBon._internal();

  factory GestionnaireAjustementBon() {
    return _instance;
  }

  GestionnaireAjustementBon._internal();

  // Instance du service de notification
  final NotificationService _notificationService = NotificationService();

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

  // Récupérer les détails d'un bon d'entrée en stock avec ses produits
  Future<Map<String, dynamic>?> recupererDetailsBon(
      String magasinId, String bonId) async {
    try {
      // Vérification des paramètres
      if (magasinId.isEmpty || bonId.isEmpty) {
        print('Erreur: magasinId ou bonId vide');
        return null;
      }

      DocumentSnapshot bonSnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .doc(bonId)
          .get();

      if (!bonSnapshot.exists) {
        print('Le bon n\'existe pas');
        return null;
      }

      Map<String, dynamic> bonData = bonSnapshot.data() as Map<String, dynamic>;

      // Ajouter l'ID du document
      bonData['id'] = bonId;

      return bonData;
    } catch (e) {
      print('Erreur lors de la récupération des détails du bon: $e');
      return null;
    }
  }

  // Ajuster la quantité d'un produit dans le stock global (sans modifier le bon d'entrée)
  Future<bool> ajusterProduitBon(
      String magasinId,
      String bonId,
      String produitId,
      double
          nouvelleQuantite, // Cette quantité est utilisée uniquement pour calculer la différence
      String motif,
      String userId,
      {String? userName,
      String? storeName}) async {
    // Vérification des paramètres
    if (magasinId.isEmpty ||
        bonId.isEmpty ||
        produitId.isEmpty ||
        userId.isEmpty) {
      print('Erreur: paramètres manquants');
      return false;
    }

    if (nouvelleQuantite < 0) {
      print('Erreur: quantité négative non autorisée');
      return false;
    }

    if (motif.trim().isEmpty) {
      print('Erreur: motif d\'ajustement vide');
      return false;
    }

    try {
      // 1. Récupérer le bon pour obtenir les informations actuelles du produit
      DocumentSnapshot bonSnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .doc(bonId)
          .get();

      if (!bonSnapshot.exists) {
        print('Le bon n\'existe pas');
        return false;
      }

      Map<String, dynamic> bonData = bonSnapshot.data() as Map<String, dynamic>;

      // Récupérer le nom du magasin s'il n'est pas fourni
      if (storeName == null || storeName.isEmpty) {
        DocumentSnapshot magasinSnapshot = await FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .get();

        if (magasinSnapshot.exists) {
          Map<String, dynamic> magasinData =
              magasinSnapshot.data() as Map<String, dynamic>;
          storeName = magasinData['nom'] ?? 'Magasin inconnu';
        } else {
          storeName = 'Magasin inconnu';
        }
      }

      // Vérifier que le bon contient des produits
      if (!bonData.containsKey('produits') || bonData['produits'] == null) {
        print('Le bon ne contient pas de produits');
        return false;
      }

      List<dynamic> produits = List<dynamic>.from(bonData['produits']);

      // 2. Trouver le produit dans la liste des produits du bon
      Map<String, dynamic>? produitInfo;

      for (var produit in produits) {
        if (produit['id'] == produitId) {
          produitInfo = Map<String, dynamic>.from(produit);
          break;
        }
      }

      if (produitInfo == null) {
        print('Produit non trouvé dans le bon');
        return false;
      }

      // 3. Calculer la différence pour l'ajustement du stock global
      double quantiteInitiale = (produitInfo['qte'] as num).toDouble();
      double difference = nouvelleQuantite - quantiteInitiale;

      // 4. Étape par étape, sans transaction Firestore
      try {
        // Références aux documents
        DocumentReference bonRef = FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .collection('entrees_stock')
            .doc(bonId);

        DocumentReference produitRef = FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId);

        DocumentReference tracesRef =
            bonRef.collection('traces_ajustements').doc('historique');

        // Étape 1: Vérifier le stock global du produit
        DocumentSnapshot produitSnapshot = await produitRef.get();

        if (!produitSnapshot.exists) {
          print('Le produit n\'existe pas dans le stock global');
          return false;
        }

        Map<String, dynamic> produitData =
            produitSnapshot.data() as Map<String, dynamic>;
        double stockActuel =
            produitData.containsKey('qte') && produitData['qte'] != null
                ? (produitData['qte'] as num).toDouble()
                : 0.0;

        double nouveauStock = stockActuel + difference;

        if (nouveauStock < 0) {
          print('L\'ajustement rendrait le stock négatif');
          return false;
        }

        // Créer les données d'ajustement
        Map<String, dynamic> ajustementData = {
          'produitId': produitId,
          'nomProduit': produitInfo['nom'],
          'unite': produitInfo['unite'] ?? '',
          'quantiteAvant': stockActuel,
          'quantiteApres': nouveauStock,
          'difference': difference,
          'quantiteInitialeBon':
              quantiteInitiale, // Quantité d'origine dans le bon
          'typeAjustement': difference >= 0 ? 'augmentation' : 'diminution',
          'motif': motif,
          'userId': userId,
          'dateAjustement': Timestamp.now(),
          'bonId': bonId, // Ajouter l'ID du bon pour traçabilité
          'numBon': bonData["numBon"],
        };

        // Étape 2: Mise à jour du stock global
        await produitRef.update({'qte': nouveauStock});

        // Déclencher la mise à jour des rapports
        // Après la ligne 161 (mise à jour du stock global):
        _triggerReportUpdateInBackground('ajustement');
        // Étape 3: Enregistrer l'ajustement dans l'historique
        DocumentSnapshot tracesSnapshot = await tracesRef.get();

        if (tracesSnapshot.exists) {
          // Ajouter à la liste existante
          await tracesRef.update({
            'ajustements': FieldValue.arrayUnion([ajustementData])
          });
        } else {
          // Créer un nouveau document
          await tracesRef.set({
            'ajustements': [ajustementData]
          });
        }

        // ======== NOTIFICATION ========
        // Créer une notification pour l'ajustement
        await _notificationService.createStockNotification(
          storeId: magasinId,
          storeName: storeName ?? 'Magasin',
          productName: produitInfo['nom'] ?? 'Produit inconnu',
          quantity: difference,
          operation: 'adjustment',
          userId: userId,
          userName: userName,
          additionalInfo:
              'Ajustement sur le bon ${bonData["numBon"]} - Motif: $motif',
        );

        // Si le nouveau stock est inférieur au seuil d'alerte (si défini)
        if (produitData.containsKey('seuil_alerte') &&
            produitData['seuil_alerte'] != null &&
            nouveauStock <= (produitData['seuil_alerte'] as num).toDouble()) {
          await _notificationService.createStockNotification(
            storeId: magasinId,
            storeName: storeName ?? 'Magasin',
            productName: produitInfo['nom'] ?? 'Produi',
            quantity: nouveauStock,
            operation: 'low_stock',
            userId: userId,
            userName: userName,
            additionalInfo: 'Seuil d\'alerte atteint après ajustement',
          );
        }
        // ======== FIN NOTIFICATION ========

        print('Ajustement réussi pour le produit $produitId');
        return true;
      } catch (e) {
        print('Erreur lors de la mise à jour des documents: $e');
        return false;
      }
    } catch (e) {
      print('Erreur générale lors de l\'ajustement du produit: $e');
      return false;
    }
  }

  // Récupérer l'historique des ajustements pour un bon spécifique
  Future<List<Map<String, dynamic>>> recupererHistoriqueAjustements(
      String magasinId, String bonId) async {
    try {
      // Vérification des paramètres
      if (magasinId.isEmpty || bonId.isEmpty) {
        print('Erreur: magasinId ou bonId vide');
        return [];
      }

      // Référence au document d'historique
      DocumentSnapshot tracesSnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .doc(bonId)
          .collection('traces_ajustements')
          .doc('historique')
          .get();

      if (!tracesSnapshot.exists) {
        // Aucun historique trouvé
        return [];
      }

      // Récupérer la liste des ajustements
      Map<String, dynamic> data = tracesSnapshot.data() as Map<String, dynamic>;
      if (!data.containsKey('ajustements')) {
        return [];
      }

      List<dynamic> ajustements = data['ajustements'];

      // Convertir et trier les ajustements par date (du plus récent au plus ancien)
      List<Map<String, dynamic>> ajustementsListe = ajustements
          .map((ajustement) => Map<String, dynamic>.from(ajustement))
          .toList();

      ajustementsListe.sort((a, b) {
        if (!a.containsKey('dateAjustement') ||
            !b.containsKey('dateAjustement')) {
          return 0;
        }
        Timestamp dateA = a['dateAjustement'] as Timestamp;
        Timestamp dateB = b['dateAjustement'] as Timestamp;
        return dateB.compareTo(dateA); // Tri décroissant (plus récent d'abord)
      });

      return ajustementsListe;
    } catch (e) {
      print(
          'Erreur lors de la récupération de l\'historique des ajustements: $e');
      return [];
    }
  }

  // Nouvelle méthode pour ajuster plusieurs produits d'un bon en une fois
  Future<bool> ajusterMultiplesProduits(
      String magasinId,
      String bonId,
      Map<String, double> produitsAjustements, // produitId -> nouvelleQuantite
      String motif,
      String userId,
      {String? userName,
      String? storeName}) async {
    if (magasinId.isEmpty || bonId.isEmpty || userId.isEmpty) {
      print('Erreur: paramètres manquants');
      return false;
    }

    if (produitsAjustements.isEmpty) {
      print('Erreur: aucun produit à ajuster');
      return false;
    }

    if (motif.trim().isEmpty) {
      print('Erreur: motif d\'ajustement vide');
      return false;
    }

    bool tousAjustements = true;
    List<String> produitsAjustes = [];
    List<String> produitsEchoues = [];

    for (var entry in produitsAjustements.entries) {
      String produitId = entry.key;
      double nouvelleQuantite = entry.value;

      bool resultat = await ajusterProduitBon(
        magasinId,
        bonId,
        produitId,
        nouvelleQuantite,
        motif,
        userId,
        userName: userName,
        storeName: storeName,
      );

      if (resultat) {
        produitsAjustes.add(produitId);
      } else {
        produitsEchoues.add(produitId);
        tousAjustements = false;
      }
    }

    // Notification de résumé pour les ajustements multiples
    if (storeName == null || storeName.isEmpty) {
      DocumentSnapshot magasinSnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .get();

      if (magasinSnapshot.exists) {
        Map<String, dynamic> magasinData =
            magasinSnapshot.data() as Map<String, dynamic>;
        storeName = magasinData['nom'] ?? 'Magasin inconnu';
      } else {
        storeName = 'Magasin inconnu';
      }
    }

    // Créer une notification de résumé
    String notificationBody = 'Ajustement multiple sur le bon $bonId:\n';
    notificationBody +=
        '• ${produitsAjustes.length} produit(s) ajusté(s) avec succès\n';
    if (produitsEchoues.isNotEmpty) {
      notificationBody += '• ${produitsEchoues.length} produit(s) échoué(s)';
    }

    await _notificationService.createStockNotification(
      storeId: magasinId,
      storeName: storeName ?? 'Magasin',
      productName: '${produitsAjustements.length} produits',
      quantity: produitsAjustes.length,
      operation: 'adjustment',
      userId: userId,
      userName: userName,
      additionalInfo: '$notificationBody\nMotif: $motif',
    );

    // Déclencher la mise à jour des rapports après ajustements multiples
    _triggerReportUpdateInBackground('ajustements_multiples');

    return tousAjustements;
  }

  // Nouvelle méthode pour obtenir des statistiques d'ajustements
  Future<Map<String, dynamic>> obtenirStatistiquesAjustements(String magasinId,
      {DateTime? dateDebut, DateTime? dateFin, String? produitId}) async {
    if (magasinId.isEmpty) {
      print('Erreur: magasinId vide');
      return {};
    }

    try {
      // Récupérer tous les bons d'entrée du magasin
      Query query = FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock');

      if (dateDebut != null) {
        query = query.where('date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
      }

      if (dateFin != null) {
        query = query.where('date',
            isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
      }

      QuerySnapshot bonsSnapshot = await query.get();

      // Variables pour les statistiques
      int totalAjustements = 0;
      double totalAugmentations = 0;
      double totalDiminutions = 0;
      Map<String, int> ajustementsParProduit = {};
      Map<String, int> ajustementsParMotif = {};
      Map<String, int> ajustementsParUtilisateur = {};

      // Parcourir tous les bons
      for (var bonDoc in bonsSnapshot.docs) {
        // Récupérer l'historique des ajustements pour ce bon
        DocumentSnapshot tracesSnapshot = await bonDoc.reference
            .collection('traces_ajustements')
            .doc('historique')
            .get();

        if (tracesSnapshot.exists) {
          Map<String, dynamic> data =
              tracesSnapshot.data() as Map<String, dynamic>;
          if (data.containsKey('ajustements')) {
            List<dynamic> ajustements = data['ajustements'];

            for (var ajustement in ajustements) {
              Map<String, dynamic> ajustementData =
                  Map<String, dynamic>.from(ajustement);

              // Filtrer par produit si spécifié
              if (produitId != null &&
                  ajustementData['produitId'] != produitId) {
                continue;
              }

              totalAjustements++;

              // Comptabiliser les augmentations et diminutions
              double difference =
                  (ajustementData['difference'] as num).toDouble();
              if (difference > 0) {
                totalAugmentations += difference;
              } else {
                totalDiminutions += difference.abs();
              }

              // Statistiques par produit
              String produitNom = ajustementData['nomProduit'] ?? 'Inconnu';
              ajustementsParProduit[produitNom] =
                  (ajustementsParProduit[produitNom] ?? 0) + 1;

              // Statistiques par motif
              String motif = ajustementData['motif'] ?? 'Non spécifié';
              ajustementsParMotif[motif] =
                  (ajustementsParMotif[motif] ?? 0) + 1;

              // Statistiques par utilisateur
              String userId = ajustementData['userId'] ?? 'Anonyme';
              ajustementsParUtilisateur[userId] =
                  (ajustementsParUtilisateur[userId] ?? 0) + 1;
            }
          }
        }
      }

      // Organiser les résultats
      return {
        'totalAjustements': totalAjustements,
        'totalAugmentations': totalAugmentations,
        'totalDiminutions': totalDiminutions,
        'soldeNet': totalAugmentations - totalDiminutions,
        'topProduits': ajustementsParProduit.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)),
        'topMotifs': ajustementsParMotif.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)),
        'topUtilisateurs': ajustementsParUtilisateur.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)),
      };
    } catch (e) {
      print('Erreur lors du calcul des statistiques: $e');
      return {};
    }
  }

  // Nouvelle méthode pour annuler un ajustement
  Future<bool> annulerAjustement(String magasinId, String bonId,
      String produitId, DateTime dateAjustement, String userId,
      {String? userName, String? storeName, String? raisonAnnulation}) async {
    if (magasinId.isEmpty ||
        bonId.isEmpty ||
        produitId.isEmpty ||
        userId.isEmpty) {
      print('Erreur: paramètres manquants');
      return false;
    }

    try {
      // Récupérer l'historique des ajustements
      List<Map<String, dynamic>> historique =
          await recupererHistoriqueAjustements(magasinId, bonId);

      // Trouver l'ajustement à annuler
      Map<String, dynamic>? ajustementAnnuler;
      int indexAnnuler = -1;

      for (int i = 0; i < historique.length; i++) {
        var ajustement = historique[i];
        if (ajustement['produitId'] == produitId &&
            ajustement['dateAjustement'] != null) {
          Timestamp timestamp = ajustement['dateAjustement'] as Timestamp;
          if (timestamp.toDate() == dateAjustement) {
            ajustementAnnuler = ajustement;
            indexAnnuler = i;
            break;
          }
        }
      }

      if (ajustementAnnuler == null) {
        print('Ajustement non trouvé');
        return false;
      }

      // Récupérer le stock actuel du produit
      DocumentSnapshot produitSnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!produitSnapshot.exists) {
        print('Produit non trouvé');
        return false;
      }

      Map<String, dynamic> produitData =
          produitSnapshot.data() as Map<String, dynamic>;
      double stockActuel = (produitData['qte'] as num).toDouble();
      double differenceAnnulee =
          (ajustementAnnuler['difference'] as num).toDouble();
      double nouveauStock = stockActuel - differenceAnnulee;

      if (nouveauStock < 0) {
        print('L\'annulation rendrait le stock négatif');
        return false;
      }

      // Mettre à jour le stock
      await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .update({'qte': nouveauStock});

      // Marquer l'ajustement comme annulé dans l'historique
      ajustementAnnuler['annule'] = true;
      ajustementAnnuler['dateAnnulation'] = Timestamp.now();
      ajustementAnnuler['userIdAnnulation'] = userId;
      ajustementAnnuler['raisonAnnulation'] =
          raisonAnnulation ?? 'Non spécifiée';

      // Mettre à jour l'historique
      historique[indexAnnuler] = ajustementAnnuler;

      await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .doc(bonId)
          .collection('traces_ajustements')
          .doc('historique')
          .update({
        'ajustements': historique,
      });

      // Notification d'annulation
      if (storeName == null || storeName.isEmpty) {
        DocumentSnapshot magasinSnapshot = await FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .get();

        if (magasinSnapshot.exists) {
          Map<String, dynamic> magasinData =
              magasinSnapshot.data() as Map<String, dynamic>;
          storeName = magasinData['nom'] ?? 'Magasin inconnu';
        } else {
          storeName = 'Magasin inconnu';
        }
      }

      await _notificationService.createStockNotification(
        storeId: magasinId,
        storeName: storeName ?? 'Magasin',
        productName: ajustementAnnuler['nomProduit'] ?? 'Produit inconnu',
        quantity: differenceAnnulee.abs(),
        operation: 'adjustment',
        userId: userId,
        userName: userName,
        additionalInfo:
            'Annulation d\'un ajustement sur le bon $bonId\nRaison: ${raisonAnnulation ?? "Non spécifiée"}',
      );
// Déclencher la mise à jour des rapports après annulation d'ajustement
      _triggerReportUpdateInBackground('annulation_ajustement');
      print('Ajustement annulé avec succès');
      return true;
    } catch (e) {
      print('Erreur lors de l\'annulation de l\'ajustement: $e');
      return false;
    }
  }
}
