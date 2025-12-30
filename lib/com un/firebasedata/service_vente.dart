import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:uuid/uuid.dart';

class ServiceVente {
  // Singleton pattern
  static final ServiceVente _instance = ServiceVente._internal();
  factory ServiceVente() => _instance;
  ServiceVente._internal();

  // Instance of FirebaseFirestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = Uuid();

  // Instance du service de notification
  final NotificationService _notificationService = NotificationService();

  // Instance du service de reporting
  final ServiceReportingOptimiseNew _reportingService =
      ServiceReportingOptimiseNew();

  // Instance du service client
  final ClientService _clientService = ClientService();

  /// Lance la mise à jour des rapports en arrière-plan sans bloquer l'exécution
  void _triggerReportUpdateInBackground(String operation) {
    Future.microtask(() async {
      try {
        _reportingService.triggerReportUpdateNonBlocking();
        print(
          'Mise à jour des rapports ($operation) exécutée avec succès en arrière-plan',
        );
      } catch (e) {
        print(
          'Erreur lors de la mise à jour des rapports en arrière-plan ($operation): $e',
        );
      }
    });
  }

  /// Réaliser une nouvelle vente avec option d'associer un client
  Future<Map<String, dynamic>> realiserVente({
    required String magasinId,
    required List<ModelProduitVentes> produits,
    required num montantVerse,
    required Map<String, dynamic> userData,
    String? idClient,
    String? nomClient,
    String? contactClient,
  }) async {
    try {
      // Version modifiée de la vérification
      bool isInMagasin = true;
      String? userMagasinId = magasinId;

      if (magasinId.isEmpty) {
        final magasinStatus = Utils.checkUserMagasinStatus(userData);
        isInMagasin = magasinStatus['isInMagasin'] ?? false;
        userMagasinId = magasinStatus['magasinId'];
      }

      if (!isInMagasin || userMagasinId == null || userMagasinId.isEmpty) {
        return {
          'success': false,
          'message': 'Vous devez être dans un magasin pour effectuer une vente',
        };
      }

      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';
      final Timestamp dateVente = Timestamp.now();

      // Utiliser un WriteBatch pour regrouper les opérations Firebase
      final WriteBatch batch = _firestore.batch();

      // Vérifier la disponibilité des stocks et calculer le total
      List<ModelProduitVentes> produitsValides = [];
      num totalVente = 0;

      print(
        "Vérification de la disponibilité des stocks pour ${produits.length} produits",
      );

      for (var produit in produits) {
        // Vérifier que les champs numériques ne sont pas null
        if (produit.prixVente == null) {
          print("ATTENTION: prixVente est null pour ${produit.nomProduit}");
          await _notificationService.createSystemNotification(
            title: 'Erreur de vente',
            body: 'Prix de vente non défini pour ${produit.nomProduit}',
            storeId: magasinId,
            userId: userId,
            userName: userName,
            type: 'error',
            additionalData: {
              'productId': produit.idProduit,
              'error': 'missing_price',
            },
          );
          return {
            'success': false,
            'message': 'Prix de vente non défini pour ${produit.nomProduit}',
          };
        }

        if (produit.prixTotalProduit == null) {
          print(
            "ATTENTION: prixTotalProduit est null pour ${produit.nomProduit}",
          );
          return {
            'success': false,
            'message': 'Prix total non défini pour ${produit.nomProduit}',
          };
        }

        if (produit.qteProduit == null) {
          print("ATTENTION: qteProduit est null pour ${produit.nomProduit}");
          return {
            'success': false,
            'message': 'Quantité non définie pour ${produit.nomProduit}',
          };
        }

        String produitId = produit.idProduit;
        num quantite = produit.qteProduit;

        // Vérifier le stock
        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId)
            .get();

        if (!produitDoc.exists) {
          print("Produit non trouvé dans le magasin: $produitId");
          return {
            'success': false,
            'message':
                'Produit ${produit.nomProduit} non trouvé dans le magasin',
          };
        }

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        num stockActuel = (produitData['qte'] ?? 0);

        if (stockActuel < quantite) {
          print(
            "Stock insuffisant pour ${produit.nomProduit} (disponible: $stockActuel, demandé: $quantite)",
          );

          await _notificationService.createStockNotification(
            storeId: magasinId,
            storeName: await _getMagasinName(magasinId),
            productName: produit.nomProduit,
            quantity: stockActuel,
            operation: 'low_stock',
            userId: userId,
            userName: userName,
            additionalInfo: 'Vente impossible: quantité demandée ($quantite)',
          );

          return {
            'success': false,
            'message':
                'Stock insuffisant pour ${produit.nomProduit} (disponible: $stockActuel, demandé: $quantite)',
          };
        }

        // Vérifier si le stock devient faible après la vente
        num seuilAlerte = produitData['seuilAlerte'] ?? 0;
        num stockApresVente = stockActuel - quantite;
        if (stockApresVente <= seuilAlerte && seuilAlerte > 0) {
          await _notificationService.createStockNotification(
            storeId: magasinId,
            storeName: await _getMagasinName(magasinId),
            productName: produit.nomProduit,
            quantity: stockApresVente,
            operation: 'low_stock',
            userId: userId,
            userName: userName,
            additionalInfo: 'Stock sous le seuil d\'alerte ($seuilAlerte)',
          );
        }

        // Récupérer le prix d'achat actuel (le plus récent)
        num prixAchat = 0;
        if (produitData['prixAchat'] != null &&
            produitData['prixAchat'] is List &&
            (produitData['prixAchat'] as List).isNotEmpty) {
          List<dynamic> prixAchatList = produitData['prixAchat'];
          prixAchatList.sort((a, b) {
            final dateA = a['dateEntreeVigueur'];
            final dateB = b['dateEntreeVigueur'];

            if (dateA == null && dateB == null) return 0;
            if (dateA == null) return 1;
            if (dateB == null) return -1;

            return (dateB as Timestamp).compareTo(dateA as Timestamp);
          });
          prixAchat = prixAchatList.first['prix'] ?? 0;
        }

        // Mettre à jour le produit avec le prix d'achat
        ModelProduitVentes produitMisAJour = produit.copyWith();
        produitMisAJour.prixAchat = prixAchat;

        if (produitMisAJour.prixTotalProduit == null) {
          produitMisAJour.prixTotalProduit =
              produitMisAJour.prixVente * produitMisAJour.qteProduit;
        }

        produitsValides.add(produitMisAJour);
        totalVente += produitMisAJour.prixTotalProduit;

        print(
          "Ajout du produit: ${produitMisAJour.nomProduit}, Prix unitaire: ${produitMisAJour.prixVente}, Quantité: ${produitMisAJour.qteProduit}, Total: ${produitMisAJour.prixTotalProduit}",
        );
      }

      if (produitsValides.isEmpty) {
        return {'success': false, 'message': 'Aucun produit valide à vendre'};
      }

      print("Total de la vente: $totalVente, Montant versé: $montantVerse");

      // Calculer la monnaie
      num monnaie = montantVerse - totalVente;
      if (monnaie < 0) {
        return {
          'success': false,
          'message': 'Le montant versé est insuffisant',
        };
      }

      // Générer un ID pour la vente
      final String venteId = _uuid.v4();
      print("ID de vente généré: $venteId");

      // Convertir ModelProduitVentes en Map pour stockage Firestore
      List<Map<String, dynamic>> produitsMap = produitsValides
          .map(
            (p) => {
              'idProduit': p.idProduit,
              'nomProduit': p.nomProduit,
              'unite': p.unite,
              'qteProduit': p.qteProduit,
              'prixVente': p.prixVente,
              'prixAchat': p.prixAchat,
              'prixTotalProduit': p.prixTotalProduit,
            },
          )
          .toList();

      // Créer le document de vente avec les informations du client
      final Map<String, dynamic> venteData = {
        'idVente': venteId,
        'idMagasin': magasinId,
        'idVendeur': userId,
        'nomVendeur': userName,
        'date': dateVente,
        'totalVente': totalVente,
        'montantVerse': montantVerse,
        'monnaie': monnaie,
        'produits': produitsMap,
        'createdAt': dateVente,
        'updatedAt': dateVente,
        'annule': false,
        // Nouveaux champs pour le client
        'idClient': idClient,
        'nomClient': nomClient,
        'contactClient': contactClient,
        'avecClient': idClient != null && idClient.isNotEmpty,
      };

      // Ajouter le document de vente
      batch.set(
        _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('ventes')
            .doc(venteId),
        venteData,
      );

      // Mise à jour des stocks
      print("Mise à jour des stocks pour ${produitsValides.length} produits");
      for (var produit in produitsValides) {
        String produitId = produit.idProduit;
        num quantite = produit.qteProduit;

        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId)
            .get();

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        num stockActuel = (produitData['qte'] ?? 0);
        num nouveauStock = stockActuel - quantite;
        if (nouveauStock < 0) nouveauStock = 0;

        batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .doc(produitId),
          {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()},
        );
      }

      // Exécuter le batch
      await batch.commit();

      // Si un client est associé, mettre à jour ses statistiques
      if (idClient != null && idClient.isNotEmpty) {
        try {
          await _clientService.enregistrerAchat(
            magasinId,
            idClient,
            totalVente.toDouble(),
          );
          print("Statistiques du client $nomClient mises à jour avec succès");
        } catch (e) {
          print("Erreur lors de la mise à jour des statistiques du client: $e");
          // Ne pas bloquer la vente si la mise à jour du client échoue
        }
      }

      _triggerReportUpdateInBackground('vente');

      // Créer l'objet Ventes pour retourner au client
      Ventes nouvelleVente = Ventes(
        idVente: venteId,
        totalVente: totalVente,
        date: dateVente.toDate(),
        idMagasin: magasinId,
        idVendeur: userId,
        nomVendeur: userName,
        produits: produitsValides,
        monnaie: monnaie,
        montantVerse: montantVerse,
        idClient: idClient,
        nomClient: nomClient,
        contactClient: contactClient,
        avecClient: idClient != null && idClient.isNotEmpty,
      );

      String magasinNom = await _getMagasinName(magasinId);

      // Notification avec mention du client si présent
      String notificationBody = idClient != null && idClient.isNotEmpty
          ? 'Vente de ${totalVente.toStringAsFixed(2)} FCFA pour le client $nomClient dans $magasinNom'
          : 'Vente de ${totalVente.toStringAsFixed(2)} FCFA dans $magasinNom';

      await _notificationService.createSystemNotification(
        title: 'Vente réalisée',
        body: notificationBody,
        storeId: magasinId,
        storeName: magasinNom,
        userId: userId,
        userName: userName,
        type: 'sale',
        additionalData: {
          'venteId': venteId,
          'montant': totalVente,
          'avecClient': idClient != null && idClient.isNotEmpty,
          if (idClient != null) 'clientId': idClient,
          if (nomClient != null) 'clientNom': nomClient,
        },
      );

      return {
        'success': true,
        'message': 'Vente réalisée avec succès',
        'vente': nouvelleVente,
        'venteData': venteData,
      };
    } catch (e, stack) {
      print('Erreur lors de la réalisation de la vente: $e');
      print('Stack trace: $stack');

      await _notificationService.createSystemNotification(
        title: 'Erreur de vente',
        body: 'Une erreur est survenue: ${e.toString()}',
        storeId: magasinId,
        type: 'error',
      );

      return {
        'success': false,
        'message': 'Erreur lors de la réalisation de la vente: ${e.toString()}',
      };
    }
  }

  Future<List<Map<String, dynamic>>> getHistoriqueVentes(
    String magasinId, {
    DateTime? dateDebut,
    DateTime? dateFin,
    String? vendeurId,
    String? clientId, // Nouveau paramètre pour filtrer par client
    int limit = 50,
    bool inclureAnnulees = false,
  }) async {
    try {
      Query query = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .orderBy('date', descending: true);

      if (!inclureAnnulees) {
        query = query.where('annule', isEqualTo: false);
      }

      if (dateDebut != null) {
        query = query.where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut),
        );
      }

      if (dateFin != null) {
        query = query.where(
          'date',
          isLessThanOrEqualTo: Timestamp.fromDate(dateFin),
        );
      }

      if (vendeurId != null) {
        query = query.where('idVendeur', isEqualTo: vendeurId);
      }

      // Nouveau filtre par client
      if (clientId != null) {
        query = query.where('idClient', isEqualTo: clientId);
      }

      query = query.limit(limit);

      QuerySnapshot snapshot = await query.get();

      List<Map<String, dynamic>> ventes = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        ventes.add({...data, 'id': doc.id});
      }

      return ventes;
    } catch (e, stack) {
      print('Erreur lors de la récupération de l\'historique des ventes: $e');
      print('Stack trace: $stack');
      return [
        {
          'error': true,
          'message':
              'Erreur lors de la récupération des ventes: ${e.toString()}',
        },
      ];
    }
  }

  /// Récupérer les détails d'une vente spécifique
  Future<Map<String, dynamic>> getDetailVente(
    String venteId,
    String magasinId,
  ) async {
    try {
      DocumentSnapshot venteDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .doc(venteId)
          .get();

      if (!venteDoc.exists) {
        return {'success': false, 'message': 'Vente non trouvée'};
      }

      Map<String, dynamic> venteData = venteDoc.data() as Map<String, dynamic>;

      return {'success': true, 'data': venteData};
    } catch (e) {
      print('Erreur lors de la récupération des détails de la vente: $e');
      return {'success': false, 'message': 'Erreur: ${e.toString()}'};
    }
  }

  /// Annuler une vente (si possible)
  Future<Map<String, dynamic>> annulerVente(
    String venteId,
    String magasinId,
    Map<String, dynamic> userData,
  ) async {
    try {
      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';

      DocumentSnapshot venteDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .doc(venteId)
          .get();

      if (!venteDoc.exists) {
        return {'success': false, 'message': 'Vente non trouvée'};
      }

      Map<String, dynamic> venteData = venteDoc.data() as Map<String, dynamic>;

      if (venteData['annule'] == true) {
        return {'success': false, 'message': 'Cette vente a déjà été annulée'};
      }

      Timestamp dateVente = venteData['date'];
      Timestamp maintenant = Timestamp.now();

      int differenceHeures = (maintenant.seconds - dateVente.seconds) ~/ 3600;

      if (differenceHeures > 24) {
        return {
          'success': false,
          'message': 'Impossible d\'annuler une vente après 24 heures',
        };
      }

      WriteBatch batch = _firestore.batch();

      List<dynamic> produits = venteData['produits'] ?? [];

      for (var produit in produits) {
        String produitId = produit['idProduit'] ?? '';
        if (produitId.isEmpty) {
          continue;
        }

        num quantite = 0;
        if (produit['qteProduit'] != null) {
          quantite = num.tryParse(produit['qteProduit'].toString()) ?? 0;
        }

        if (quantite <= 0) {
          continue;
        }

        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId)
            .get();

        if (produitDoc.exists) {
          Map<String, dynamic> produitData =
              produitDoc.data() as Map<String, dynamic>;
          num stockActuel = 0;
          if (produitData['qte'] != null) {
            stockActuel = num.tryParse(produitData['qte'].toString()) ?? 0;
          }

          num nouveauStock = stockActuel + quantite;

          batch.update(
            _firestore
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(produitId),
            {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()},
          );
        }
      }

      batch.update(
        _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('ventes')
            .doc(venteId),
        {'annule': true, 'dateAnnulation': maintenant, 'updatedAt': maintenant},
      );

      await batch.commit();

      // Si un client était associé, ajuster ses statistiques
      String? idClient = venteData['idClient'];
      if (idClient != null && idClient.isNotEmpty) {
        try {
          // Soustraire le montant de la vente des statistiques du client
          num totalVente = venteData['totalVente'] ?? 0;
          // Note: Il faudrait créer une méthode dans ClientService pour gérer l'annulation
          // Pour l'instant, on log juste l'information
          print(
            "Vente annulée pour le client $idClient - Montant: $totalVente",
          );
        } catch (e) {
          print(
            "Erreur lors de la mise à jour des statistiques du client après annulation: $e",
          );
        }
      }

      _triggerReportUpdateInBackground('annulation_vente');

      String magasinNom = await _getMagasinName(magasinId);
      num totalVente = venteData['totalVente'] ?? 0;

      await _notificationService.createSystemNotification(
        title: 'Vente annulée',
        body:
            'Vente de ${totalVente.toStringAsFixed(2)} FCFA annulée dans $magasinNom',
        storeId: magasinId,
        storeName: magasinNom,
        userId: userId,
        userName: userName,
        type: 'sale',
        additionalData: {
          'venteId': venteId,
          'montant': totalVente,
          'produits': produits,
          'action': 'deleted',
        },
      );

      return {'success': true, 'message': 'La vente a été annulée avec succès'};
    } catch (e, stack) {
      print('Erreur lors de l\'annulation de la vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message': 'Erreur lors de l\'annulation de la vente: ${e.toString()}',
      };
    }
  }

  /// Restaurer le stock d'un produit après annulation d'une vente
  Future<void> _restaurerStock(
    WriteBatch batch,
    String magasinId,
    String produitId,
    num quantite,
  ) async {
    DocumentSnapshot produitDoc = await _firestore
        .collection('magasins')
        .doc(magasinId)
        .collection('produits')
        .doc(produitId)
        .get();

    if (produitDoc.exists) {
      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      num stockActuel = (produitData['qte'] ?? 0);

      num nouveauStock = stockActuel + quantite;

      batch.update(
        _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId),
        {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()},
      );
    }
  }

  /// Modifier une vente existante (avec gestion du client)
  Future<Map<String, dynamic>> modifierVente({
    required String venteId,
    required String magasinId,
    required List<ModelProduitVentes> nouveauxProduits,
    required num montantVerse,
    required Map<String, dynamic> userData,
    String? idClient,
    String? nomClient,
    String? contactClient,
  }) async {
    try {
      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';

      if (montantVerse == null) {
        return {
          'success': false,
          'message': 'Le montant versé ne peut pas être nul',
        };
      }

      bool isInMagasin = true;
      String? userMagasinId = magasinId;

      if (magasinId.isEmpty) {
        final magasinStatus = Utils.checkUserMagasinStatus(userData);
        isInMagasin = magasinStatus['isInMagasin'] ?? false;
        userMagasinId = magasinStatus['magasinId'];
      }

      if (!isInMagasin || userMagasinId == null || userMagasinId.isEmpty) {
        return {
          'success': false,
          'message': 'Vous devez être dans un magasin pour effectuer une vente',
        };
      }

      DocumentSnapshot venteDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .doc(venteId)
          .get();

      if (!venteDoc.exists) {
        return {'success': false, 'message': 'Vente non trouvée'};
      }

      Map<String, dynamic> venteData = venteDoc.data() as Map<String, dynamic>;

      num ancienTotalVente = venteData['totalVente'] ?? 0;
      String? ancienIdClient = venteData['idClient'];

      if (venteData['annule'] == true) {
        return {
          'success': false,
          'message': 'Impossible de modifier une vente annulée',
        };
      }

      Timestamp dateVente = venteData['date'];
      Timestamp maintenant = Timestamp.now();
      int differenceHeures = (maintenant.seconds - dateVente.seconds) ~/ 3600;

      if (differenceHeures > 24) {
        return {
          'success': false,
          'message': 'Impossible de modifier une vente après 24 heures',
        };
      }

      final WriteBatch batch = _firestore.batch();

      List<dynamic> anciensProduits = venteData['produits'] ?? [];

      // Restaurer les stocks des produits de la vente originale
      for (var produit in anciensProduits) {
        String produitId = produit['idProduit'] ?? '';
        if (produitId.isEmpty) {
          continue;
        }

        num quantite = 0;
        if (produit['qteProduit'] != null) {
          quantite = num.tryParse(produit['qteProduit'].toString()) ?? 0;
        }

        if (quantite <= 0) {
          continue;
        }

        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId)
            .get();

        if (produitDoc.exists) {
          Map<String, dynamic> produitData =
              produitDoc.data() as Map<String, dynamic>;
          num stockActuel = 0;
          if (produitData['qte'] != null) {
            stockActuel = num.tryParse(produitData['qte'].toString()) ?? 0;
          }

          num nouveauStock = stockActuel + quantite;

          batch.update(
            _firestore
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(produitId),
            {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()},
          );
        }
      }

      // Vérifier et préparer les nouveaux produits
      List<ModelProduitVentes> produitsValides = [];
      num totalVente = 0;

      for (var produit in nouveauxProduits) {
        if (produit.prixVente == null) {
          return {
            'success': false,
            'message': 'Prix de vente non défini pour ${produit.nomProduit}',
          };
        }

        if (produit.qteProduit == null) {
          return {
            'success': false,
            'message': 'Quantité non définie pour ${produit.nomProduit}',
          };
        }

        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produit.idProduit)
            .get();

        if (!produitDoc.exists) {
          return {
            'success': false,
            'message':
                'Produit ${produit.nomProduit} non trouvé dans le magasin',
          };
        }

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        num stockActuel = 0;
        if (produitData['qte'] != null) {
          stockActuel = num.tryParse(produitData['qte'].toString()) ?? 0;
        }

        if (stockActuel < produit.qteProduit) {
          await _notificationService.createStockNotification(
            storeId: magasinId,
            storeName: await _getMagasinName(magasinId),
            productName: produit.nomProduit,
            quantity: stockActuel,
            operation: 'low_stock',
            userId: userId,
            userName: userName,
            additionalInfo:
                'Modification de vente impossible: stock insuffisant',
          );

          return {
            'success': false,
            'message':
                'Stock insuffisant pour ${produit.nomProduit} (disponible: $stockActuel, demandé: ${produit.qteProduit})',
          };
        }

        num seuilAlerte = produitData['seuilAlerte'] ?? 0;
        num stockApresVente = stockActuel - produit.qteProduit;
        if (stockApresVente <= seuilAlerte && seuilAlerte > 0) {
          await _notificationService.createStockNotification(
            storeId: magasinId,
            storeName: await _getMagasinName(magasinId),
            productName: produit.nomProduit,
            quantity: stockApresVente,
            operation: 'low_stock',
            userId: userId,
            userName: userName,
            additionalInfo:
                'Stock sous le seuil d\'alerte après modification de vente',
          );
        }

        num prixAchat = 0;
        if (produitData['prixAchat'] != null &&
            produitData['prixAchat'] is List &&
            (produitData['prixAchat'] as List).isNotEmpty) {
          List<dynamic> prixAchatList = produitData['prixAchat'];
          prixAchatList.sort((a, b) {
            Timestamp dateA = a['dateEntreeVigueur'];
            Timestamp dateB = b['dateEntreeVigueur'];
            return dateB.compareTo(dateA);
          });

          if (prixAchatList.first['prix'] != null) {
            prixAchat =
                num.tryParse(prixAchatList.first['prix'].toString()) ?? 0;
          }
        }

        ModelProduitVentes produitMisAJour = produit.copyWith();
        produitMisAJour.prixAchat = prixAchat;

        if (produitMisAJour.prixTotalProduit == null) {
          produitMisAJour.prixTotalProduit =
              produitMisAJour.prixVente * produitMisAJour.qteProduit;
        }

        produitsValides.add(produitMisAJour);
        totalVente += produitMisAJour.prixTotalProduit;
      }

      if (produitsValides.isEmpty) {
        return {'success': false, 'message': 'Aucun produit valide à vendre'};
      }

      num monnaie = montantVerse - totalVente;
      if (monnaie < 0) {
        return {
          'success': false,
          'message': 'Le montant versé est insuffisant',
        };
      }

      List<Map<String, dynamic>> produitsMap = produitsValides
          .map(
            (p) => {
              'idProduit': p.idProduit,
              'nomProduit': p.nomProduit,
              'unite': p.unite ?? '',
              'qteProduit': p.qteProduit,
              'prixVente': p.prixVente,
              'prixAchat': p.prixAchat ?? 0,
              'prixTotalProduit': p.prixTotalProduit,
            },
          )
          .toList();

      // Mettre à jour le document de vente avec les nouvelles infos du client
      batch.update(
        _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('ventes')
            .doc(venteId),
        {
          'totalVente': totalVente,
          'montantVerse': montantVerse,
          'monnaie': monnaie,
          'produits': produitsMap,
          'updatedAt': maintenant,
          'modifie': true,
          'dateModification': maintenant,
          'idClient': idClient,
          'nomClient': nomClient,
          'contactClient': contactClient,
          'avecClient': idClient != null && idClient.isNotEmpty,
        },
      );

      // Mettre à jour les stocks pour les nouveaux produits
      for (var produit in produitsValides) {
        String produitId = produit.idProduit;
        num quantite = produit.qteProduit;

        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId)
            .get();

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        num stockActuel = 0;
        if (produitData['qte'] != null) {
          stockActuel = num.tryParse(produitData['qte'].toString()) ?? 0;
        }

        num nouveauStock = stockActuel - quantite;
        if (nouveauStock < 0) nouveauStock = 0;

        batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .doc(produitId),
          {
            'qte': nouveauStock,
            'notificationEnvoyee': true,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      }

      await batch.commit();

      // Gérer le changement de client
      if (ancienIdClient != null &&
          ancienIdClient.isNotEmpty &&
          ancienIdClient != idClient) {
        // L'ancien client perd cette vente
        // Note: Il faudrait créer une méthode dans ClientService pour gérer cela
        print(
          "Vente retirée du client $ancienIdClient - Montant: $ancienTotalVente",
        );
      }

      // Si un nouveau client est associé
      if (idClient != null && idClient.isNotEmpty) {
        try {
          if (idClient == ancienIdClient) {
            // Même client, mais montant différent - ajuster la différence
            num difference = totalVente - ancienTotalVente;
            if (difference != 0) {
              // Note: Il faudrait une méthode pour ajuster le montant
              print(
                "Ajustement du montant pour le client $idClient: $difference",
              );
            }
          } else {
            // Nouveau client - enregistrer la vente complète
            await _clientService.enregistrerAchat(
              magasinId,
              idClient,
              totalVente.toDouble(),
            );
          }
        } catch (e) {
          print("Erreur lors de la mise à jour des statistiques du client: $e");
        }
      }

      _triggerReportUpdateInBackground('modification_vente');

      String magasinNom = await _getMagasinName(magasinId);

      await _notificationService.createSystemNotification(
        title: 'Vente modifiée',
        body:
            'Vente de ${totalVente.toStringAsFixed(2)} FCFA modifiée dans $magasinNom',
        storeId: magasinId,
        storeName: magasinNom,
        userId: userId,
        userName: userName,
        type: 'sale_modified',
        additionalData: {
          'venteId': venteId,
          'ancienneValeur': ancienTotalVente,
          'nouvelleValeur': totalVente,
          'action': 'modified',
          'avecClient': idClient != null && idClient.isNotEmpty,
          if (idClient != null) 'clientId': idClient,
          if (nomClient != null) 'clientNom': nomClient,
          'produits': produitsValides
              .map(
                (p) => {
                  'idProduit': p.idProduit,
                  'nomProduit': p.nomProduit,
                  'quantite': p.qteProduit,
                },
              )
              .toList(),
          'dateModification': maintenant.millisecondsSinceEpoch,
          'modificationId': '${venteId}_${maintenant.millisecondsSinceEpoch}',
        },
      );

      return {
        'success': true,
        'message': 'Vente modifiée avec succès',
        'vente': {
          'idVente': venteId,
          'totalVente': totalVente,
          'montantVerse': montantVerse,
          'monnaie': monnaie,
          'produits': produitsMap,
          'modifie': true,
          'dateModification': maintenant.millisecondsSinceEpoch,
          'idClient': idClient,
          'nomClient': nomClient,
          'avecClient': idClient != null && idClient.isNotEmpty,
        },
      };
    } catch (e, stack) {
      print('Erreur lors de la modification de la vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message':
            'Erreur lors de la modification de la vente: ${e.toString()}',
      };
    }
  }

  /// Obtenir les statistiques de vente pour un magasin (avec stats clients)
  Future<Map<String, dynamic>> getStatistiquesVentes(
    String magasinId, {
    DateTime? dateDebut,
    DateTime? dateFin,
    String? vendeurId,
  }) async {
    try {
      Query query = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .where('annule', isEqualTo: false);

      if (dateDebut != null) {
        query = query.where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut),
        );
      }

      if (dateFin != null) {
        query = query.where(
          'date',
          isLessThanOrEqualTo: Timestamp.fromDate(dateFin),
        );
      }

      if (vendeurId != null) {
        query = query.where('idVendeur', isEqualTo: vendeurId);
      }

      QuerySnapshot snapshot = await query.get();

      num totalVentes = 0;
      int nombreVentes = 0;
      int ventesAvecClient = 0;
      num montantVentesAvecClient = 0;
      Map<String, num> ventesParProduit = {};
      Map<String, num> ventesParVendeur = {};
      Map<String, Map<String, dynamic>> ventesParClient = {};

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        totalVentes += data['totalVente'];
        nombreVentes++;

        // Statistiques clients
        bool avecClient = data['avecClient'] ?? false;
        if (avecClient) {
          ventesAvecClient++;
          montantVentesAvecClient += data['totalVente'];

          String? clientId = data['idClient'];
          String? clientNom = data['nomClient'];

          if (clientId != null && clientId.isNotEmpty) {
            if (!ventesParClient.containsKey(clientId)) {
              ventesParClient[clientId] = {
                'id': clientId,
                'nom': clientNom ?? 'Client inconnu',
                'nombreAchats': 0,
                'montantTotal': 0,
              };
            }

            ventesParClient[clientId]!['nombreAchats'] =
                (ventesParClient[clientId]!['nombreAchats'] as int) + 1;
            ventesParClient[clientId]!['montantTotal'] =
                (ventesParClient[clientId]!['montantTotal'] as num) +
                data['totalVente'];
          }
        }

        // Compter les ventes par vendeur
        String vendeurId = data['idVendeur'];
        String vendeurNom = data['nomVendeur'];
        String vendeurKey = '$vendeurId:$vendeurNom';
        ventesParVendeur[vendeurKey] =
            (ventesParVendeur[vendeurKey] ?? 0) + data['totalVente'];

        // Compter les ventes par produit
        List<dynamic> produits = data['produits'];
        for (var produit in produits) {
          String produitId = produit['idProduit'];
          String produitNom = produit['nomProduit'];
          String produitKey = '$produitId:$produitNom';
          ventesParProduit[produitKey] =
              (ventesParProduit[produitKey] ?? 0) + produit['prixTotalProduit'];
        }
      }

      List<Map<String, dynamic>> topProduits = ventesParProduit.entries.map((
        entry,
      ) {
        List<String> keyParts = entry.key.split(':');
        return {
          'id': keyParts[0],
          'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
          'total': entry.value,
        };
      }).toList();

      topProduits.sort(
        (a, b) => (b['total'] as num).compareTo(a['total'] as num),
      );

      List<Map<String, dynamic>> topVendeurs = ventesParVendeur.entries.map((
        entry,
      ) {
        List<String> keyParts = entry.key.split(':');
        return {
          'id': keyParts[0],
          'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
          'total': entry.value,
        };
      }).toList();

      topVendeurs.sort(
        (a, b) => (b['total'] as num).compareTo(a['total'] as num),
      );

      // Trier les clients par montant total
      List<Map<String, dynamic>> topClients = ventesParClient.values.toList();
      topClients.sort(
        (a, b) =>
            (b['montantTotal'] as num).compareTo(a['montantTotal'] as num),
      );

      return {
        'success': true,
        'totalVentes': totalVentes,
        'nombreVentes': nombreVentes,
        'moyenneParVente': nombreVentes > 0 ? totalVentes / nombreVentes : 0,
        'topProduits': topProduits.take(10).toList(),
        'topVendeurs': topVendeurs,
        // Nouvelles statistiques clients
        'ventesAvecClient': ventesAvecClient,
        'tauxVentesAvecClient': nombreVentes > 0
            ? (ventesAvecClient / nombreVentes * 100)
            : 0,
        'montantVentesAvecClient': montantVentesAvecClient,
        'topClients': topClients.take(10).toList(),
        'panierMoyenAvecClient': ventesAvecClient > 0
            ? montantVentesAvecClient / ventesAvecClient
            : 0,
      };
    } catch (e, stack) {
      print('Erreur lors du calcul des statistiques de vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message': 'Erreur lors du calcul des statistiques: ${e.toString()}',
      };
    }
  }

  Future<Map<String, dynamic>> supprimerVente(
    String venteId,
    String magasinId,
    Map<String, dynamic> userData,
  ) async {
    try {
      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';

      if (venteId.isEmpty || magasinId.isEmpty) {
        return {'success': false, 'message': 'Paramètres invalides'};
      }

      final DocumentReference venteRef = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .doc(venteId);

      DocumentSnapshot venteDoc = await venteRef.get();
      if (!venteDoc.exists) {
        return {'success': false, 'message': 'Vente non trouvée'};
      }

      Map<String, dynamic> venteData = venteDoc.data() as Map<String, dynamic>;

      WriteBatch batch = _firestore.batch();
      List<dynamic> produits = venteData['produits'] ?? [];

      for (var produit in produits) {
        String produitId = produit['idProduit'] ?? '';
        if (produitId.isEmpty) continue;

        num quantite = 0;
        if (produit['qteProduit'] != null) {
          quantite = num.tryParse(produit['qteProduit'].toString()) ?? 0;
        }

        if (quantite <= 0) continue;

        await _restaurerStock(batch, magasinId, produitId, quantite);
      }

      batch.update(venteRef, {
        'annule': true,
        'dateAnnulation': Timestamp.now(),
        'updatedAt': Timestamp.now(),
        'suppressionManuelle': true,
      });

      await batch.commit();

      // Si un client était associé, ajuster ses statistiques
      String? idClient = venteData['idClient'];
      if (idClient != null && idClient.isNotEmpty) {
        try {
          print(
            "Vente supprimée pour le client $idClient - Il faudrait ajuster ses statistiques",
          );
          // Note: Il faudrait créer une méthode dans ClientService pour gérer la suppression
        } catch (e) {
          print(
            "Erreur lors de la mise à jour des statistiques du client après suppression: $e",
          );
        }
      }

      _triggerReportUpdateInBackground('suppression_vente');

      String magasinNom = await _getMagasinName(magasinId);
      num totalVente = venteData['totalVente'] ?? 0;

      await _notificationService.createSystemNotification(
        title: 'Vente supprimée',
        body:
            'Vente de ${totalVente.toStringAsFixed(2)} FCFA supprimée dans $magasinNom',
        storeId: magasinId,
        storeName: magasinNom,
        userId: userId,
        userName: userName,
        type: 'sale_deleted',
        additionalData: {'venteId': venteId, 'montant': totalVente},
      );

      return {
        'success': true,
        'message': 'La vente a été supprimée avec succès',
      };
    } catch (e, stack) {
      print('Erreur lors de la suppression de la vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message': 'Erreur lors de la suppression: ${e.toString()}',
      };
    }
  }

  /// Récupérer le nom d'un magasin à partir de son ID
  Future<String> _getMagasinName(String magasinId) async {
    try {
      DocumentSnapshot magasinDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .get();

      if (magasinDoc.exists) {
        Map<String, dynamic> data = magasinDoc.data() as Map<String, dynamic>;
        return data['nom'] ?? 'Magasin inconnu';
      }
      return 'Magasin inconnu';
    } catch (e) {
      print('Erreur lors de la récupération du nom du magasin: $e');
      return 'Magasin inconnu';
    }
  }

  /// Méthodes utilitaires pour les notifications de produits (inchangées)
  Future<void> notifierCreationProduit({
    required String magasinId,
    required String productName,
    required Map<String, dynamic> productData,
    required Map<String, dynamic> userData,
  }) async {
    final String userId = userData['userId'] ?? 'unknown';
    final String userName = userData['nom'] ?? 'Utilisateur inconnu';
    String magasinNom = await _getMagasinName(magasinId);

    await _notificationService.createProductNotification(
      storeId: magasinId,
      storeName: magasinNom,
      productName: productName,
      action: 'create',
      userId: userId,
      userName: userName,
      additionalData: {
        'productId': productData['id'],
        'prix': productData['prixVente'],
        'quantite': productData['qte'],
      },
    );
  }

  Future<void> notifierModificationProduit({
    required String magasinId,
    required String productName,
    required Map<String, dynamic> oldData,
    required Map<String, dynamic> newData,
    required Map<String, dynamic> userData,
  }) async {
    final String userId = userData['userId'] ?? 'unknown';
    final String userName = userData['nom'] ?? 'Utilisateur inconnu';
    String magasinNom = await _getMagasinName(magasinId);

    String action = 'update';
    if (oldData['prixVente'] != newData['prixVente']) {
      action = 'price_change';
    } else if (oldData['seuilAlerte'] != newData['seuilAlerte']) {
      action = 'stock_threshold';
    }

    await _notificationService.createProductNotification(
      storeId: magasinId,
      storeName: magasinNom,
      productName: productName,
      action: action,
      userId: userId,
      userName: userName,
      additionalData: {
        'productId': newData['id'],
        'oldPrice': oldData['prixVente'],
        'newPrice': newData['prixVente'],
        'oldQte': oldData['qte'],
        'newQte': newData['qte'],
        'oldSeuilAlerte': oldData['seuilAlerte'],
        'newSeuilAlerte': newData['seuilAlerte'],
      },
    );
  }

  Future<void> notifierSuppressionProduit({
    required String magasinId,
    required String productName,
    required String productId,
    required Map<String, dynamic> userData,
  }) async {
    final String userId = userData['userId'] ?? 'unknown';
    final String userName = userData['nom'] ?? 'Utilisateur inconnu';
    String magasinNom = await _getMagasinName(magasinId);

    await _notificationService.createProductNotification(
      storeId: magasinId,
      storeName: magasinNom,
      productName: productName,
      action: 'delete',
      userId: userId,
      userName: userName,
      additionalData: {'productId': productId},
    );
  }
}
