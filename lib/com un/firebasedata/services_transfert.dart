import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';

import 'package:uuid/uuid.dart';

class ServiceTransfert {
  // Singleton pattern
  static final ServiceTransfert _instance = ServiceTransfert._internal();
  factory ServiceTransfert() => _instance;
  ServiceTransfert._internal();

  // Instance du service de reporting
  final ServiceReportingOptimiseNew _reportingService =
      ServiceReportingOptimiseNew(); // Ajout du service

  // Instance of FirebaseFirestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

  Future<Map<String, dynamic>> realiserTransferts({
    required String magasinSourceId,
    required String magasinSourceNom,
    required Map<String, List<Map<String, dynamic>>> transfertsParMagasin,
    required Map<String, dynamic> userData,
    bool bypassMagasinCheck = false, // ⭐ NOUVEAU : Bypass pour les validations
  }) async {
    try {
      // Vérifications initiales
      final magasinStatus = Utils.checkUserMagasinStatus(userData);
      if (!magasinStatus['isInMagasin'] || magasinStatus['magasinId'] == null) {
        return {
          'success': false,
          'message':
              'Vous devez être dans un magasin pour effectuer un transfert'
        };
      }

      // ⭐ VÉRIFICATION CONDITIONNELLE : Bypass pour les validations depuis le destinataire
      if (!bypassMagasinCheck &&
          magasinStatus['magasinId'] != magasinSourceId) {
        return {
          'success': false,
          'message':
              'Vous ne pouvez transférer que des produits du magasin où vous êtes connecté'
        };
      }

      // Récupérer les informations de l'utilisateur
      final String userId = magasinStatus['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';
      final Timestamp dateTransfert = Timestamp.now();

      print('🔄 Début realiserTransferts - Source: $magasinSourceNom');
      print('👤 Utilisateur: $userName (ID: $userId)');
      print('🏪 Magasin utilisateur: ${magasinStatus['magasinId']}');
      print('📦 Magasin source: $magasinSourceId');
      print('🚫 Bypass check: $bypassMagasinCheck');

      // Résultats des transferts
      List<Map<String, dynamic>> resultatsTransferts = [];

      // Traiter chaque magasin destination dans un lot séparé
      for (String magasinDestId in transfertsParMagasin.keys) {
        // Utiliser un WriteBatch pour regrouper les opérations Firebase
        final WriteBatch batch = _firestore.batch();

        try {
          print('📍 Traitement transfert vers: $magasinDestId');

          // Traiter le transfert vers ce magasin destination
          Map<String, dynamic> resultat =
              await _traiterTransfertVersDestination(
                  magasinSourceId: magasinSourceId,
                  magasinSourceNom: magasinSourceNom,
                  magasinDestId: magasinDestId,
                  produitsATransferer:
                      transfertsParMagasin[magasinDestId] ?? [],
                  userId: userId,
                  userName: userName,
                  dateTransfert: dateTransfert,
                  batch: batch);

          // Si le traitement a réussi, committer le batch
          if (resultat['success']) {
            await batch.commit();
            resultatsTransferts.add(resultat);

            print(
                '✅ Transfert réussi vers ${resultat['magasinNom']} - ID: ${resultat['transfertId']}');

            // AJOUT: Créer une notification de transfert réussi
            if (resultat['transfertId'] != null) {
              await _notificationService.createTransferNotification(
                sourceStoreId: magasinSourceId,
                sourceStoreName: magasinSourceNom,
                destStoreId: magasinDestId,
                destStoreName: resultat['magasinNom'] ?? 'Magasin inconnu',
                products: transfertsParMagasin[magasinDestId] ?? [],
                userId: userId,
                userName: userName,
                transferId: resultat['transfertId'],
              );
            }
          } else {
            resultatsTransferts.add(resultat);
            print(
                '❌ Échec transfert vers $magasinDestId: ${resultat['message']}');

            // AJOUT: Notification d'échec si c'est un problème de stock
            if (resultat['message']?.toString().contains('Stock insuffisant') ??
                false) {
              await _notificationService.createSystemNotification(
                title: 'Échec de transfert',
                body: resultat['message'] ??
                    'Problème de stock lors du transfert',
                storeId: magasinSourceId,
                storeName: magasinSourceNom,
                userId: userId,
                userName: userName,
                type: 'stock',
                additionalData: {
                  'productId': resultat['produitId'],
                  'productName': resultat['produitNom'],
                  'operation': 'transfer_failed',
                  'magasinDestId': magasinDestId,
                  'bypassUsed': bypassMagasinCheck,
                },
              );
            }
          }
        } catch (e) {
          print(
              '💥 Erreur lors du transfert vers le magasin $magasinDestId: $e');
          resultatsTransferts.add({
            'magasinId': magasinDestId,
            'success': false,
            'message': 'Erreur: ${e.toString()}'
          });

          // AJOUT: Notification d'erreur générale
          await _notificationService.createSystemNotification(
            title: 'Erreur de transfert',
            body: 'Erreur technique lors du transfert vers un autre magasin',
            storeId: magasinSourceId,
            storeName: magasinSourceNom,
            userId: userId,
            userName: userName,
            type: 'system',
            additionalData: {
              'error': e.toString(),
              'magasinDestId': magasinDestId,
              'bypassUsed': bypassMagasinCheck,
            },
          );
        }
      }

      // Déclencher la mise à jour des rapports
      _triggerReportUpdateInBackground('transfert');

      print(
          '🎯 Opérations terminées - ${resultatsTransferts.length} résultats');

      return {
        'success': true,
        'message': 'Opérations de transfert terminées',
        'resultats': resultatsTransferts,
        'bypassUsed': bypassMagasinCheck, // Info pour debugging
      };
    } catch (e, stackTrace) {
      print('💥 Erreur générale lors de la réalisation des transferts: $e');
      print('📍 Stack trace: $stackTrace');

      return {
        'success': false,
        'message': 'Erreur lors de la réalisation des transferts: $e',
        'bypassUsed': bypassMagasinCheck,
      };
    }
  }

  Future<Map<String, dynamic>> _traiterTransfertVersDestination({
    required String magasinSourceId,
    required String magasinSourceNom,
    required String magasinDestId,
    required List<Map<String, dynamic>> produitsATransferer,
    required String userId,
    required String userName,
    required Timestamp dateTransfert,
    required WriteBatch batch,
  }) async {
    print(
        "Début _traiterTransfertVersDestination pour magasin destination: $magasinDestId");
    try {
      // Si aucun produit à transférer, ne rien faire
      if (produitsATransferer.isEmpty) {
        print("Aucun produit à transférer pour $magasinDestId");
        return {
          'magasinId': magasinDestId,
          'success': false,
          'message': 'Aucun produit à transférer'
        };
      }

      print("Récupération des données du magasin destination: $magasinDestId");
      // Récupérer les données du magasin de destination
      DocumentSnapshot docMagasinDest =
          await _firestore.collection('magasins').doc(magasinDestId).get();

      if (!docMagasinDest.exists) {
        print("Magasin destination non trouvé: $magasinDestId");

        // AJOUT: Notification de magasin non trouvé
        await _notificationService.createSystemNotification(
          title: 'Erreur de transfert',
          body: 'Le magasin de destination n\'existe pas',
          storeId: magasinSourceId,
          storeName: magasinSourceNom,
          userId: userId,
          userName: userName,
          type: 'system',
          additionalData: {
            'magasinDestId': magasinDestId,
          },
        );

        return {
          'magasinId': magasinDestId,
          'success': false,
          'message': 'Magasin de destination non trouvé'
        };
      }

      Map<String, dynamic> magasinDestData =
          docMagasinDest.data() as Map<String, dynamic>;
      String magasinDestNom = magasinDestData['nom'] ?? 'Magasin inconnu';
      print("Magasin destination trouvé: $magasinDestNom");

      // Convertir les produits pour le stockage
      List<Map<String, dynamic>> produitsValides = [];
      print(
          "Vérification de la disponibilité des stocks pour ${produitsATransferer.length} produits");

      // Vérifier la disponibilité des stocks
      for (var produit in produitsATransferer) {
        double quantite = produit['quantite'];
        String produitId = produit['produitId'];

        // Vérifier le stock
        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinSourceId)
            .collection('produits')
            .doc(produitId)
            .get();

        if (!produitDoc.exists) {
          print("Produit non trouvé dans le magasin source: $produitId");

          // AJOUT: Notification de produit non trouvé
          await _notificationService.createProductNotification(
            storeId: magasinSourceId,
            storeName: magasinSourceNom,
            productName: produit['produitNom'] ?? 'Produit inconnu',
            action: 'error',
            userId: userId,
            userName: userName,
            additionalData: {
              'error': 'Produit non trouvé lors d\'un transfert',
              'productId': produitId,
              'magasinDestId': magasinDestId,
            },
          );

          continue;
        }

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        double stockActuel = (produitData['qte'] ?? 0).toDouble();

        if (stockActuel < quantite) {
          print(
              "Stock insuffisant pour ${produit['produitNom']} (disponible: $stockActuel, demandé: $quantite)");

          // AJOUT: Notification de rupture de stock
          await _notificationService.createStockNotification(
            storeId: magasinSourceId,
            storeName: magasinSourceNom,
            productName: produit['produitNom'] ?? 'Produit inconnu',
            quantity: stockActuel,
            operation: 'low_stock',
            userId: userId,
            userName: userName,
            additionalInfo:
                'Stock insuffisant pour le transfert (demandé: $quantite)',
          );

          return {
            'magasinId': magasinDestId,
            'produitId': produitId,
            'produitNom': produit['produitNom'],
            'success': false,
            'message':
                'Stock insuffisant pour ${produit['produitNom']} (disponible: $stockActuel, demandé: $quantite)'
          };
        }

        produitsValides.add(produit);
      }

      if (produitsValides.isEmpty) {
        print(
            "Aucun produit valide à transférer après vérification des stocks");

        // AJOUT: Notification d'échec - aucun produit valide
        await _notificationService.createSystemNotification(
          title: 'Transfert annulé',
          body:
              'Aucun produit valide à transférer après vérification des stocks',
          storeId: magasinSourceId,
          storeName: magasinSourceNom,
          userId: userId,
          userName: userName,
          type: 'transfer_out',
        );

        return {
          'magasinId': magasinDestId,
          'success': false,
          'message': 'Aucun produit valide à transférer'
        };
      }

      // Calculer le total du transfert
      double totalTransfert = produitsValides.fold(
          0, (sum, item) => sum + (item['totalAchat'] ?? 0));
      print("Total du transfert: $totalTransfert");

      final Uuid _uuid = Uuid();
      final String transfertId = _uuid.v4();
      print("ID de transfert généré: $transfertId");

      // Créer le document de transfert
      final Map<String, dynamic> transfertData = {
        'id': transfertId,
        'dateTransfert': dateTransfert,
        'magasinSourceId': magasinSourceId,
        'magasinSourceNom': magasinSourceNom,
        'magasinDestinationId': magasinDestId,
        'magasinDestinationNom': magasinDestNom,
        'utilisateurId': userId,
        'utilisateurNom': userName,
        'produits': produitsValides,
        'annule': false, // Ajout explicite du champ avec false par défaut
        'totalTransfert': totalTransfert,
        'createdAt': dateTransfert,
        'updatedAt': dateTransfert,
      };

      // Ajouter les opérations au batch
      print("Ajout des documents de transfert au batch");
      batch.set(
          _firestore
              .collection('magasins')
              .doc(magasinSourceId)
              .collection('transferts_realises')
              .doc(transfertId),
          transfertData);

      batch.set(
          _firestore
              .collection('magasins')
              .doc(magasinDestId)
              .collection('transferts_recus')
              .doc(transfertId),
          transfertData);

      // Mise à jour des stocks
      print("Mise à jour des stocks pour ${produitsValides.length} produits");
      for (var produit in produitsValides) {
        String produitId = produit['produitId'];
        double quantite = produit['quantite'];

        // Ajouter les opérations de mise à jour de stock au batch
        await _ajouterMiseAJourStockAuBatch(
            batch: batch,
            magasinSourceId: magasinSourceId,
            magasinDestId: magasinDestId,
            produitId: produitId,
            quantite: quantite,
            produitNom: produit['produitNom'],
            unite: produit['unite'],
            prixAchat: produit['prixAchat'],
            prixVente: produit['prixVente']);
      }

      print("Traitement terminé avec succès pour le magasin: $magasinDestId");
      return {
        'transfertId': transfertId,
        'magasinId': magasinDestId,
        'magasinNom': magasinDestNom,
        'success': true,
        'message': 'Transfert préparé avec succès',
        'totalTransfert': totalTransfert,
        'nombreProduits': produitsValides.length
      };
    } catch (e, stack) {
      print('Erreur lors du traitement du transfert: $e');
      print('Stack trace: $stack');

      // AJOUT: Notification d'erreur technique
      try {
        await _notificationService.createSystemNotification(
          title: 'Erreur technique',
          body: 'Erreur lors du traitement du transfert',
          storeId: magasinSourceId,
          storeName: magasinSourceNom,
          userId: userId,
          userName: userName,
          type: 'system',
          additionalData: {
            'error': e.toString(),
            'magasinDestId': magasinDestId,
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création de la notification: $notifError');
      }

      return {
        'magasinId': magasinDestId,
        'success': false,
        'message': 'Erreur: ${e.toString()}'
      };
    }
  }

  Future<void> _ajouterMiseAJourStockAuBatch({
    required WriteBatch batch,
    required String magasinSourceId,
    required String magasinDestId,
    required String produitId,
    required double quantite,
    required String produitNom,
    required String unite,
    required double prixAchat,
    required double prixVente,
  }) async {
    print(
        "_ajouterMiseAJourStockAuBatch pour produit $produitId entre $magasinSourceId et $magasinDestId");

    try {
      // 1. Diminuer le stock dans le magasin source
      DocumentSnapshot produitSourceDoc = await _firestore
          .collection('magasins')
          .doc(magasinSourceId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (produitSourceDoc.exists) {
        print("Produit source trouvé, mise à jour du stock");
        Map<String, dynamic> produitData =
            produitSourceDoc.data() as Map<String, dynamic>;
        double stockActuel = (produitData['qte'] ?? 0).toDouble();
        print("Stock actuel dans source: $stockActuel, à déduire: $quantite");

        double nouveauStock = stockActuel - quantite;
        if (nouveauStock < 0) nouveauStock = 0;

        batch.update(
            _firestore
                .collection('magasins')
                .doc(magasinSourceId)
                .collection('produits')
                .doc(produitId),
            {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()});

        // AJOUT: Vérifier si le stock est faible après transfert
        double seuilAlerte = produitData['seuilAlerte'] ?? 0;
        if (nouveauStock <= seuilAlerte) {
          // Créer une notification de stock faible (asynchrone, n'attend pas la fin)
          _notificationService.createStockNotification(
            storeId: magasinSourceId,
            storeName: produitData['magasinNom'] ?? 'Magasin source',
            productName: produitNom,
            quantity: nouveauStock,
            operation: 'low_stock',
            additionalInfo:
                'Stock faible après transfert (seuil: $seuilAlerte)',
          );
        }
      }

      // 2. Augmenter le stock dans le magasin destination
      DocumentSnapshot produitDestDoc = await _firestore
          .collection('magasins')
          .doc(magasinDestId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (produitDestDoc.exists) {
        print("Produit destination trouvé, mise à jour du stock");
        Map<String, dynamic> produitDestData =
            produitDestDoc.data() as Map<String, dynamic>;
        double stockDestActuel = (produitDestData['qte'] ?? 0).toDouble();
        print(
            "Stock actuel dans destination: $stockDestActuel, à ajouter: $quantite");

        double nouveauStockDest = stockDestActuel + quantite;

        batch.update(
            _firestore
                .collection('magasins')
                .doc(magasinDestId)
                .collection('produits')
                .doc(produitId),
            {
              'qte': nouveauStockDest,
              'updatedAt': FieldValue.serverTimestamp()
            });
      }
    } catch (e, stack) {
      print("Erreur dans _ajouterMiseAJourStockAuBatch: $e");
      print("Stack trace: $stack");
      // Propagation de l'erreur pour qu'elle soit gérée plus haut
      throw e;
    }
  }

  Future<void> _ajouterMiseAJourPrixAuBatch(WriteBatch batch, String magasinId,
      String produitId, double prixAchat, double prixVente) async {
    print(
        "_ajouterMiseAJourPrixAuBatch pour produit $produitId dans $magasinId");
    try {
      DocumentSnapshot produitDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (produitDoc.exists) {
        print("Mise à jour des prix pour le produit $produitId");
        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;

        // Gérer le cas où prixAchat ou prixVente sont null
        List<Map<String, dynamic>> prixAchatList = [];
        if (produitData['prixAchat'] != null) {
          if (produitData['prixAchat'] is List) {
            prixAchatList =
                List<Map<String, dynamic>>.from(produitData['prixAchat']);
          } else {
            print(
                "Format inattendu pour prixAchat: ${produitData['prixAchat']}");
            // Initialiser comme une liste vide si le format n'est pas celui attendu
            prixAchatList = [];
          }
        }

        prixAchatList.add({
          'prix': prixAchat,
          'dateEntreeVigueur': FieldValue.serverTimestamp(),
          'source': 'transfert'
        });

        // Même traitement pour prixVente
        List<Map<String, dynamic>> prixVenteList = [];
        if (produitData['prixVente'] != null) {
          if (produitData['prixVente'] is List) {
            prixVenteList =
                List<Map<String, dynamic>>.from(produitData['prixVente']);
          } else {
            print(
                "Format inattendu pour prixVente: ${produitData['prixVente']}");
            prixVenteList = [];
          }
        }

        prixVenteList.add({
          'prix': prixVente,
          'dateEntreeVigueur': FieldValue.serverTimestamp(),
          'source': 'transfert'
        });

        // Ajouter l'opération de mise à jour au batch
        batch.update(
            _firestore
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(produitId),
            {
              'prixAchat': prixAchatList,
              'prixVente': prixVenteList,
              'updatedAt': FieldValue.serverTimestamp()
            });

        // AJOUT: Notification de changement de prix si c'est un changement significatif
        double ancienPrixVente = 0;
        if (prixVenteList.length > 1) {
          ancienPrixVente =
              prixVenteList[prixVenteList.length - 2]['prix'] ?? 0;

          // Si le prix a changé de plus de 5%, envoyer une notification
          double pourcentageChangement =
              ((prixVente - ancienPrixVente) / ancienPrixVente) * 100;
          if (pourcentageChangement.abs() >= 5) {
            // Récupérer le nom du magasin
            DocumentSnapshot magasinDoc =
                await _firestore.collection('magasins').doc(magasinId).get();

            String magasinNom = 'Magasin inconnu';
            if (magasinDoc.exists) {
              magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
                  'Magasin inconnu';
            }

            // Créer une notification de changement de prix
            _notificationService.createPriceAdjustmentNotification(
              storeId: magasinId,
              storeName: magasinNom,
              productName: produitData['nom'] ?? 'Produit',
              oldPrice: ancienPrixVente,
              newPrice: prixVente,
              productId: produitId,
            );
          }
        }
      } else {
        print("Produit non trouvé pour la mise à jour des prix: $produitId");
      }
    } catch (e, stack) {
      print("Erreur dans _ajouterMiseAJourPrixAuBatch: $e");
      print("Stack trace: $stack");
      throw e;
    }
  }

  /// Annuler un transfert (si possible)
  Future<Map<String, dynamic>> annulerTransfert(String transfertId,
      String magasinId, Map<String, dynamic> userData) async {
    try {
      // Récupérer les données du transfert
      DocumentSnapshot transfertDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('transferts_realises')
          .doc(transfertId)
          .get();

      if (!transfertDoc.exists) {
        return {'success': false, 'message': 'Transfert non trouvé'};
      }

      Map<String, dynamic> transfertData =
          transfertDoc.data() as Map<String, dynamic>;

      // Vérifier si le transfert est récent (moins de 24h par exemple)
      Timestamp dateTransfert = transfertData['dateTransfert'];
      Timestamp maintenant = Timestamp.now();

      // Calcul de la différence en heures
      int differenceHeures =
          (maintenant.seconds - dateTransfert.seconds) ~/ 3600;

      if (differenceHeures > 24) {
        // AJOUT: Notification de refus d'annulation
        await _notificationService.createSystemNotification(
          title: 'Annulation refusée',
          body: 'Impossible d\'annuler un transfert après 24 heures',
          storeId: magasinId,
          storeName: transfertData['magasinSourceNom'],
          userId: userData['userId'],
          userName: userData['nom'],
          type: 'transfer_out',
          additionalData: {
            'transfertId': transfertId,
            'dateTransfert': dateTransfert.toDate().toString(),
            'differenceHeures': differenceHeures,
          },
        );

        return {
          'success': false,
          'message': 'Impossible d\'annuler un transfert après 24 heures'
        };
      }

      // Récupérer les informations nécessaires
      String magasinSourceId = transfertData['magasinSourceId'];
      String magasinSourceNom = transfertData['magasinSourceNom'];
      String magasinDestinationId = transfertData['magasinDestinationId'];
      String magasinDestinationNom = transfertData['magasinDestinationNom'];
      List<dynamic> produits = transfertData['produits'];

      // Créer un batch pour les opérations
      WriteBatch batch = _firestore.batch();

      // Restaurer les stocks dans les deux magasins
      for (var produit in produits) {
        String produitId = produit['produitId'];
        double quantite = produit['quantite'];

        // Restaurer le stock dans le magasin source
        await _restaurerStockSource(
            batch, magasinSourceId, produitId, quantite);

        // Retirer du stock dans le magasin destination
        await _retirerStockDestination(
            batch, magasinDestinationId, produitId, quantite);
      }

      // Marquer les transferts comme annulés
      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinSourceId)
              .collection('transferts_realises')
              .doc(transfertId),
          {
            'annule': true,
            'dateAnnulation': maintenant,
            'updatedAt': maintenant
          });

      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinDestinationId)
              .collection('transferts_recus')
              .doc(transfertId),
          {
            'annule': true,
            'dateAnnulation': maintenant,
            'updatedAt': maintenant
          });

      // Exécuter toutes les opérations
      await batch.commit();
      // ✅ EMPLACEMENT CORRECT - Après le commit du batch d'annulation
      _triggerReportUpdateInBackground('transfert');

      // AJOUT: Notification d'annulation de transfert
      await _notificationService.createSystemNotification(
        title: 'Transfert annulé',
        body: 'Le transfert vers $magasinDestinationNom a été annulé',
        storeId: magasinSourceId,
        storeName: magasinSourceNom,
        userId: userData['userId'],
        userName: userData['nom'],
        type: 'transfer_out',
        additionalData: {
          'transfertId': transfertId,
          'magasinDestinationNom': magasinDestinationNom,
          'nombreProduits': produits.length,
        },
      );

      // Notification pour le magasin destination
      await _notificationService.createSystemNotification(
        title: 'Transfert annulé',
        body: 'Le transfert depuis $magasinSourceNom a été annulé',
        storeId: magasinDestinationId,
        storeName: magasinDestinationNom,
        type: 'transfer_in',
        additionalData: {
          'transfertId': transfertId,
          'magasinSourceNom': magasinSourceNom,
          'nombreProduits': produits.length,
        },
      );

      return {
        'success': true,
        'message': 'Le transfert a été annulé avec succès'
      };
    } catch (e, stack) {
      print('Erreur lors de l\'annulation du transfert: $e');
      print('Stack trace: $stack');

      // AJOUT: Notification d'erreur d'annulation
      try {
        await _notificationService.createSystemNotification(
          title: 'Erreur d\'annulation',
          body: 'Erreur technique lors de l\'annulation du transfert',
          storeId: magasinId,
          userId: userData['userId'],
          userName: userData['nom'],
          type: 'system',
          additionalData: {
            'error': e.toString(),
            'transfertId': transfertId,
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création de la notification: $notifError');
      }

      return {
        'success': false,
        'message': 'Erreur lors de l\'annulation du transfert: ${e.toString()}'
      };
    }
  }

  /// Restaurer le stock dans le magasin source après annulation
  Future<void> _restaurerStockSource(WriteBatch batch, String magasinId,
      String produitId, double quantite) async {
    DocumentSnapshot produitDoc = await _firestore
        .collection('magasins')
        .doc(magasinId)
        .collection('produits')
        .doc(produitId)
        .get();

    if (produitDoc.exists) {
      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      double stockActuel = (produitData['qte'] ?? 0).toDouble();

      // Augmenter le stock
      double nouveauStock = stockActuel + quantite;

      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .doc(produitId),
          {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()});

      // AJOUT: Notification de restauration de stock
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinDoc.exists) {
        magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
            'Magasin inconnu';
      }

      _notificationService.createStockNotification(
        storeId: magasinId,
        storeName: magasinNom,
        productName: produitData['nom'] ?? 'Produit',
        quantity: nouveauStock,
        operation: 'adjustment',
        additionalInfo:
            'Stock restauré suite à l\'annulation d\'un transfert (+$quantite)',
      );
    }
  }

  /// Retirer du stock dans le magasin destination après annulation
  Future<void> _retirerStockDestination(WriteBatch batch, String magasinId,
      String produitId, double quantite) async {
    DocumentSnapshot produitDoc = await _firestore
        .collection('magasins')
        .doc(magasinId)
        .collection('produits')
        .doc(produitId)
        .get();

    if (produitDoc.exists) {
      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      double stockActuel = (produitData['qte'] ?? 0).toDouble();

      // Réduire le stock, sans aller en dessous de 0
      double nouveauStock =
          (stockActuel - quantite) < 0 ? 0 : stockActuel - quantite;

      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .doc(produitId),
          {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()});

      // AJOUT: Notification de retrait de stock
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      String magasinNom = 'Magasin inconnu';
      if (magasinDoc.exists) {
        magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
            'Magasin inconnu';
      }

      _notificationService.createStockNotification(
        storeId: magasinId,
        storeName: magasinNom,
        productName: produitData['nom'] ?? 'Produit',
        quantity: nouveauStock,
        operation: 'adjustment',
        additionalInfo:
            'Stock ajusté suite à l\'annulation d\'un transfert (-$quantite)',
      );

      // Vérifier si le stock devient faible après ajustement
      double seuilAlerte = produitData['seuilAlerte'] ?? 0;
      if (nouveauStock <= seuilAlerte) {
        _notificationService.createStockNotification(
          storeId: magasinId,
          storeName: magasinNom,
          productName: produitData['nom'] ?? 'Produit',
          quantity: nouveauStock,
          operation: 'low_stock',
          additionalInfo:
              'Stock faible après annulation d\'un transfert (seuil: $seuilAlerte)',
        );
      }
    }
  }

  /// Récupérer l'historique des transferts réalisés pour un magasin avec une gestion d'erreur améliorée
  Future<List<Map<String, dynamic>>> getHistoriqueTransfertsRealises(
      String magasinId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('transferts_realises')
          .where('annule', isEqualTo: false) // Filtrer les non-annulés
          .orderBy('dateTransfert', descending: true)
          .get();

      List<Map<String, dynamic>> transferts = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        transferts.add({...data, 'id': doc.id});
      }

      return transferts;
    } catch (e, stack) {
      print('Erreur lors de la récupération des transferts réalisés: $e');
      print('Stack trace: $stack');

      // AJOUT: Notification d'erreur de récupération
      try {
        DocumentSnapshot magasinDoc =
            await _firestore.collection('magasins').doc(magasinId).get();

        String magasinNom = 'Magasin inconnu';
        if (magasinDoc.exists) {
          magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
              'Magasin inconnu';
        }

        _notificationService.createSystemNotification(
          title: 'Erreur système',
          body:
              'Erreur lors de la récupération de l\'historique des transferts',
          storeId: magasinId,
          storeName: magasinNom,
          type: 'system',
          additionalData: {
            'error': e.toString(),
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création de la notification: $notifError');
      }

      // Retourner une liste vide avec un message d'erreur dans le premier élément
      return [
        {
          'error': true,
          'message':
              'Erreur lors de la récupération des transferts: ${e.toString()}'
        }
      ];
    }
  }

  /// Récupère l'historique des transferts reçus pour un magasin avec gestion d'erreur améliorée
  Future<List<Map<String, dynamic>>> getHistoriqueTransfertsRecus(
      String magasinId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('transferts_recus')
          .where('annule', isEqualTo: false) // Filtrer les non-annulés
          .orderBy('dateTransfert', descending: true)
          .get();

      List<Map<String, dynamic>> transferts = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        transferts.add({...data, 'id': doc.id});
      }

      return transferts;
    } catch (e, stack) {
      print('Erreur lors de la récupération des transferts reçus: $e');
      print('Stack trace: $stack');

      // AJOUT: Notification d'erreur de récupération
      try {
        DocumentSnapshot magasinDoc =
            await _firestore.collection('magasins').doc(magasinId).get();

        String magasinNom = 'Magasin inconnu';
        if (magasinDoc.exists) {
          magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
              'Magasin inconnu';
        }

        _notificationService.createSystemNotification(
          title: 'Erreur système',
          body: 'Erreur lors de la récupération des transferts reçus',
          storeId: magasinId,
          storeName: magasinNom,
          type: 'system',
          additionalData: {
            'error': e.toString(),
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création de la notification: $notifError');
      }

      // Retourner une liste vide avec un message d'erreur dans le premier élément
      return [
        {
          'error': true,
          'message':
              'Erreur lors de la récupération des transferts: ${e.toString()}'
        }
      ];
    }
  }

  /// Récupérer les détails d'un transfert spécifique
  Future<Map<String, dynamic>> getDetailTransfert(
      String transfertId, String magasinId, bool estRealise) async {
    try {
      final collectionName =
          estRealise ? 'transferts_realises' : 'transferts_recus';

      DocumentSnapshot transfertDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection(collectionName)
          .doc(transfertId)
          .get();

      if (!transfertDoc.exists) {
        // AJOUT: Notification de transfert non trouvé
        DocumentSnapshot magasinDoc =
            await _firestore.collection('magasins').doc(magasinId).get();

        String magasinNom = 'Magasin inconnu';
        if (magasinDoc.exists) {
          magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
              'Magasin inconnu';
        }

        _notificationService.createSystemNotification(
          title: 'Transfert non trouvé',
          body: 'Le transfert recherché n\'existe pas ou a été supprimé',
          storeId: magasinId,
          storeName: magasinNom,
          type: estRealise ? 'transfer_out' : 'transfer_in',
          additionalData: {
            'transfertId': transfertId,
          },
        );

        return {'success': false, 'message': 'Transfert non trouvé'};
      }

      Map<String, dynamic> transfertData =
          transfertDoc.data() as Map<String, dynamic>;

      return {'success': true, 'data': transfertData};
    } catch (e) {
      print('Erreur lors de la récupération des détails du transfert: $e');

      // AJOUT: Notification d'erreur
      try {
        DocumentSnapshot magasinDoc =
            await _firestore.collection('magasins').doc(magasinId).get();

        String magasinNom = 'Magasin inconnu';
        if (magasinDoc.exists) {
          magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
              'Magasin inconnu';
        }

        _notificationService.createSystemNotification(
          title: 'Erreur système',
          body: 'Erreur lors de la récupération des détails du transfert',
          storeId: magasinId,
          storeName: magasinNom,
          type: 'system',
          additionalData: {
            'error': e.toString(),
            'transfertId': transfertId,
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création de la notification: $notifError');
      }

      return {'success': false, 'message': 'Erreur: ${e.toString()}'};
    }
  }

  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE
  // GESTION TRANSFERT EN ATTENTE

  /// Nouvelle fonction pour réaliser un transfert en attente (sans modification des stocks)
  /// Le gérant du magasin de destination pourra visualiser et valider
  Future<Map<String, dynamic>> realiserTransfertEnAttente({
    required String magasinSourceId,
    required String magasinSourceNom,
    required Map<String, List<Map<String, dynamic>>> transfertsParMagasin,
    required Map<String, dynamic> userData,
  }) async {
    try {
      // Vérifications initiales (identiques à la fonction originale)
      final magasinStatus = Utils.checkUserMagasinStatus(userData);
      if (!magasinStatus['isInMagasin'] || magasinStatus['magasinId'] == null) {
        return {
          'success': false,
          'message':
              'Vous devez être dans un magasin pour effectuer un transfert'
        };
      }

      if (magasinStatus['magasinId'] != magasinSourceId) {
        return {
          'success': false,
          'message':
              'Vous ne pouvez transférer que des produits du magasin où vous êtes connecté'
        };
      }

      // Récupérer les informations de l'utilisateur
      final String userId = magasinStatus['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';
      final Timestamp dateTransfert = Timestamp.now();

      // Résultats des transferts en attente
      List<Map<String, dynamic>> resultatsTransferts = [];

      // Traiter chaque magasin destination
      for (String magasinDestId in transfertsParMagasin.keys) {
        try {
          // Traiter le transfert vers ce magasin destination (SANS MODIFIER LES STOCKS)
          Map<String, dynamic> resultat =
              await _traiterTransfertEnAttenteVersDestination(
            magasinSourceId: magasinSourceId,
            magasinSourceNom: magasinSourceNom,
            magasinDestId: magasinDestId,
            produitsATransferer: transfertsParMagasin[magasinDestId] ?? [],
            userId: userId,
            userName: userName,
            dateTransfert: dateTransfert,
          );

          resultatsTransferts.add(resultat);

          // Créer une notification pour le transfert en attente
        } catch (e) {
          print(
              'Erreur lors du transfert en attente vers le magasin $magasinDestId: $e');
          resultatsTransferts.add({
            'magasinId': magasinDestId,
            'success': false,
            'message': 'Erreur: ${e.toString()}'
          });
        }
      }

      return {
        'success': true,
        'message': 'Transferts mis en attente avec succès',
        'resultats': resultatsTransferts
      };
    } catch (e) {
      print('Erreur lors de la mise en attente des transferts: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la mise en attente des transferts: $e'
      };
    }
  }

  /// Traiter un transfert en attente vers une destination (SANS MODIFIER LES STOCKS)
  Future<Map<String, dynamic>> _traiterTransfertEnAttenteVersDestination({
    required String magasinSourceId,
    required String magasinSourceNom,
    required String magasinDestId,
    required List<Map<String, dynamic>> produitsATransferer,
    required String userId,
    required String userName,
    required Timestamp dateTransfert,
  }) async {
    print(
        "Début _traiterTransfertEnAttenteVersDestination pour magasin destination: $magasinDestId");

    try {
      // Si aucun produit à transférer, ne rien faire
      if (produitsATransferer.isEmpty) {
        print("Aucun produit à transférer pour $magasinDestId");
        return {
          'magasinId': magasinDestId,
          'success': false,
          'message': 'Aucun produit à transférer'
        };
      }

      print("Récupération des données du magasin destination: $magasinDestId");
      // Récupérer les données du magasin de destination
      DocumentSnapshot docMagasinDest =
          await _firestore.collection('magasins').doc(magasinDestId).get();

      if (!docMagasinDest.exists) {
        print("Magasin destination non trouvé: $magasinDestId");
        return {
          'magasinId': magasinDestId,
          'success': false,
          'message': 'Magasin de destination non trouvé'
        };
      }

      Map<String, dynamic> magasinDestData =
          docMagasinDest.data() as Map<String, dynamic>;
      String magasinDestNom = magasinDestData['nom'] ?? 'Magasin inconnu';
      print("Magasin destination trouvé: $magasinDestNom");

      // Vérifier la disponibilité des stocks UNIQUEMENT (sans les modifier)
      List<Map<String, dynamic>> produitsValides = [];
      print(
          "Vérification de la disponibilité des stocks pour ${produitsATransferer.length} produits");

      for (var produit in produitsATransferer) {
        double quantite = produit['quantite'];
        String produitId = produit['produitId'];

        // Vérifier le stock (SANS LE MODIFIER)
        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinSourceId)
            .collection('produits')
            .doc(produitId)
            .get();

        if (!produitDoc.exists) {
          print("Produit non trouvé dans le magasin source: $produitId");
          continue;
        }

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        double stockActuel = (produitData['qte'] ?? 0).toDouble();

        if (stockActuel < quantite) {
          print(
              "Stock insuffisant pour ${produit['produitNom']} (disponible: $stockActuel, demandé: $quantite)");

          return {
            'magasinId': magasinDestId,
            'produitId': produitId,
            'produitNom': produit['produitNom'],
            'success': false,
            'message':
                'Stock insuffisant pour ${produit['produitNom']} (disponible: $stockActuel, demandé: $quantite)'
          };
        }

        // Ajouter des métadonnées supplémentaires pour la validation
        Map<String, dynamic> produitAvecMetadonnees =
            Map<String, dynamic>.from(produit);
        produitAvecMetadonnees.addAll({
          'stockDisponibleSource': stockActuel,
          'quantiteOriginale': quantite,
          'quantiteValidee': quantite, // Par défaut, même quantité
          'modifiePar': null, // Sera rempli si le gérant modifie
          'dateModification': null,
          'commentaireModification': null,
          'statut': 'en_attente', // Statut du produit individuel
        });

        produitsValides.add(produitAvecMetadonnees);
      }

      if (produitsValides.isEmpty) {
        print(
            "Aucun produit valide à transférer après vérification des stocks");
        return {
          'magasinId': magasinDestId,
          'success': false,
          'message': 'Aucun produit valide à transférer'
        };
      }

      // Calculer le total du transfert (basé sur les quantités originales)
      double totalTransfert = produitsValides.fold(
          0, (sum, item) => sum + (item['totalAchat'] ?? 0));
      print("Total du transfert en attente: $totalTransfert");

      final Uuid _uuid = Uuid();
      final String transfertId = _uuid.v4();
      print("ID de transfert en attente généré: $transfertId");

      // Créer le document de transfert EN ATTENTE (structure identique mais status différent)
      final Map<String, dynamic> transfertEnAttenteData = {
        'id': transfertId,
        'dateTransfert': dateTransfert,
        'magasinSourceId': magasinSourceId,
        'magasinSourceNom': magasinSourceNom,
        'magasinDestinationId': magasinDestId,
        'magasinDestinationNom': magasinDestNom,
        'utilisateurId': userId,
        'utilisateurNom': userName,
        'produits': produitsValides,
        'annule': false,
        'totalTransfert': totalTransfert,
        'createdAt': dateTransfert,
        'updatedAt': dateTransfert,
        // === NOUVEAUX CHAMPS POUR LA GESTION EN ATTENTE ===
        'status': 'pending', // 'pending', 'validated', 'rejected'
        'dateValidation': null,
        'validePar': null,
        'nomValidateur': null,
        'commentaireValidation': null,
        'modificationsApportees': [], // Historique des modifications
        'totalTransfertApresMod':
            totalTransfert, // Sera recalculé si modifications
      };

      // Sauvegarder UNIQUEMENT les documents de transfert (PAS de modification des stocks)
      print("Sauvegarde du transfert en attente");

      // Document dans le magasin source (transferts en attente sortants)
      await _firestore
          .collection('magasins')
          .doc(magasinSourceId)
          .collection('transferts_en_attente_sortants')
          .doc(transfertId)
          .set(transfertEnAttenteData);

      // Document dans le magasin destination (transferts en attente entrants)
      await _firestore
          .collection('magasins')
          .doc(magasinDestId)
          .collection('transferts_en_attente_entrants')
          .doc(transfertId)
          .set(transfertEnAttenteData);

      print(
          "Transfert en attente créé avec succès pour le magasin: $magasinDestId");

      return {
        'transfertId': transfertId,
        'magasinId': magasinDestId,
        'magasinNom': magasinDestNom,
        'success': true,
        'message': 'Transfert mis en attente avec succès',
        'totalTransfert': totalTransfert,
        'nombreProduits': produitsValides.length,
        'status': 'pending'
      };
    } catch (e, stack) {
      print('Erreur lors du traitement du transfert en attente: $e');
      print('Stack trace: $stack');

      return {
        'magasinId': magasinDestId,
        'success': false,
        'message': 'Erreur: ${e.toString()}'
      };
    }
  }

  /// Fonction pour valider un transfert en attente et l'exécuter définitivement
  /// Fonction pour valider un transfert en attente et l'exécuter définitivement
  Future<Map<String, dynamic>> validerTransfertEnAttente({
    required String transfertId,
    required String magasinDestId,
    required Map<String, dynamic> userData,
    Map<String, dynamic>?
        modificationsQuantites, // Optionnel: modifications des quantités
    String? commentaireValidation,
  }) async {
    try {
      print('🔄 Début validation transfert en attente: $transfertId');
      print('🏪 Magasin destinataire: $magasinDestId');
      print('👤 Utilisateur: ${userData['nom']}');

      // Récupérer le transfert en attente
      DocumentSnapshot transfertDoc = await _firestore
          .collection('magasins')
          .doc(magasinDestId)
          .collection('transferts_en_attente_entrants')
          .doc(transfertId)
          .get();

      if (!transfertDoc.exists) {
        return {'success': false, 'message': 'Transfert en attente non trouvé'};
      }

      Map<String, dynamic> transfertData =
          transfertDoc.data() as Map<String, dynamic>;

      // Vérifier que le transfert est bien en attente
      if (transfertData['status'] != 'pending') {
        return {
          'success': false,
          'message': 'Ce transfert n\'est plus en attente'
        };
      }

      print('📦 Magasin source: ${transfertData['magasinSourceId']}');
      print('📥 Magasin destination: ${transfertData['magasinDestinationId']}');

      // Appliquer les modifications de quantités si fournies
      List<Map<String, dynamic>> produitsFinaux =
          List<Map<String, dynamic>>.from(transfertData['produits']);

      if (modificationsQuantites != null && modificationsQuantites.isNotEmpty) {
        print('🔧 Application des modifications de quantités...');
        for (var produit in produitsFinaux) {
          String produitId = produit['produitId'];
          if (modificationsQuantites.containsKey(produitId)) {
            double nouvelleQuantite =
                modificationsQuantites[produitId]['quantite']?.toDouble() ??
                    produit['quantite'];

            produit['quantiteValidee'] = nouvelleQuantite;
            produit['quantite'] =
                nouvelleQuantite; // Mettre à jour la quantité principale
            produit['modifiePar'] = userData['nom'] ?? 'Gérant';
            produit['dateModification'] = Timestamp.now();
            produit['commentaireModification'] =
                modificationsQuantites[produitId]['commentaire'] ?? '';
            produit['statut'] = 'modifie';

            // Recalculer le total pour ce produit
            produit['totalAchat'] =
                nouvelleQuantite * (produit['prixAchat'] ?? 0);
          } else {
            produit['statut'] = 'valide';
          }
        }

        // Recalculer le total du transfert
        double nouveauTotal = produitsFinaux.fold(
            0, (sum, item) => sum + (item['totalAchat'] ?? 0));
        transfertData['totalTransfertApresMod'] = nouveauTotal;
        transfertData['totalTransfert'] = nouveauTotal;
      }

      // Mettre à jour les données de validation
      transfertData['status'] = 'validated';
      transfertData['dateValidation'] = Timestamp.now();
      transfertData['validePar'] = userData['id'] ?? 'unknown';
      transfertData['nomValidateur'] = userData['nom'] ?? 'Gérant';
      transfertData['commentaireValidation'] = commentaireValidation ?? '';
      transfertData['produits'] = produitsFinaux;

      // Préparer les données pour la fonction realiserTransferts
      Map<String, List<Map<String, dynamic>>> transfertsParMagasin = {
        transfertData['magasinDestinationId']: produitsFinaux
      };

      print('✅ Appel realiserTransferts avec bypassMagasinCheck: true');

      // ⭐ CORRECTION : Exécuter le transfert définitif avec BYPASS
      Map<String, dynamic> resultatTransfert = await realiserTransferts(
        magasinSourceId: transfertData['magasinSourceId'],
        magasinSourceNom: transfertData['magasinSourceNom'],
        transfertsParMagasin: transfertsParMagasin,
        userData: userData,
        bypassMagasinCheck: true, // ⭐ AJOUT DU PARAMÈTRE BYPASS
      );

      print('📊 Résultat realiserTransferts: $resultatTransfert');

      if (resultatTransfert['success']) {
        // Supprimer les documents en attente après validation réussie
        await _supprimerTransfertEnAttente(
            transfertId, transfertData['magasinSourceId'], magasinDestId);

        print('🎉 Validation terminée avec succès');

        return {
          'success': true,
          'message': 'Transfert validé et exécuté avec succès',
          'resultatTransfert': resultatTransfert
        };
      } else {
        print('❌ Échec de realiserTransferts: ${resultatTransfert['message']}');
        return {
          'success': false,
          'message':
              'Erreur lors de l\'exécution du transfert: ${resultatTransfert['message']}'
        };
      }
    } catch (e, stackTrace) {
      print('💥 Erreur lors de la validation du transfert: $e');
      print('📍 Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur lors de la validation: ${e.toString()}'
      };
    }
  }

  /// Rejeter un transfert en attente
  Future<Map<String, dynamic>> rejeterTransfertEnAttente({
    required String transfertId,
    required String magasinDestId,
    required Map<String, dynamic> userData,
    String? motifRejet,
  }) async {
    try {
      // Récupérer le transfert en attente
      DocumentSnapshot transfertDoc = await _firestore
          .collection('magasins')
          .doc(magasinDestId)
          .collection('transferts_en_attente_entrants')
          .doc(transfertId)
          .get();

      if (!transfertDoc.exists) {
        return {'success': false, 'message': 'Transfert en attente non trouvé'};
      }

      Map<String, dynamic> transfertData =
          transfertDoc.data() as Map<String, dynamic>;

      // Marquer comme rejeté
      await _firestore
          .collection('magasins')
          .doc(magasinDestId)
          .collection('transferts_en_attente_entrants')
          .doc(transfertId)
          .update({
        'status': 'rejected',
        'dateRejet': Timestamp.now(),
        'rejetePar': userData['id'] ?? 'unknown',
        'nomRejeteur': userData['nom'] ?? 'Gérant',
        'motifRejet': motifRejet ?? 'Non spécifié',
      });

      await _firestore
          .collection('magasins')
          .doc(transfertData['magasinSourceId'])
          .collection('transferts_en_attente_sortants')
          .doc(transfertId)
          .update({
        'status': 'rejected',
        'dateRejet': Timestamp.now(),
        'rejetePar': userData['id'] ?? 'unknown',
        'nomRejeteur': userData['nom'] ?? 'Gérant',
        'motifRejet': motifRejet ?? 'Non spécifié',
      });

      return {'success': true, 'message': 'Transfert rejeté avec succès'};
    } catch (e) {
      print('Erreur lors du rejet du transfert: $e');
      return {
        'success': false,
        'message': 'Erreur lors du rejet: ${e.toString()}'
      };
    }
  }

  /// Supprimer les documents de transfert en attente après validation
  Future<void> _supprimerTransfertEnAttente(
      String transfertId, String magasinSourceId, String magasinDestId) async {
    try {
      // Supprimer du magasin source
      await _firestore
          .collection('magasins')
          .doc(magasinSourceId)
          .collection('transferts_en_attente_sortants')
          .doc(transfertId)
          .delete();

      // Supprimer du magasin destination
      await _firestore
          .collection('magasins')
          .doc(magasinDestId)
          .collection('transferts_en_attente_entrants')
          .doc(transfertId)
          .delete();
    } catch (e) {
      print('Erreur lors de la suppression du transfert en attente: $e');
    }
  }

  /// Récupérer les transferts en attente pour un magasin
  Future<List<Map<String, dynamic>>> getTransfertsEnAttente(String magasinId,
      {bool entrants = true}) async {
    try {
      String collectionName = entrants
          ? 'transferts_en_attente_entrants'
          : 'transferts_en_attente_sortants';

      QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection(collectionName)
          .where('status', isEqualTo: 'pending')
          .orderBy('dateTransfert', descending: true)
          .get();

      List<Map<String, dynamic>> transferts = [];
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        transferts.add({...data, 'id': doc.id});
      }

      return transferts;
    } catch (e) {
      print('Erreur lors de la récupération des transferts en attente: $e');
      return [];
    }
  }

  /// Récupérer tous les transferts en attente (entrants et sortants) pour un magasin
  Future<Map<String, dynamic>> getAllTransfertsEnAttentePourMagasin(
      String magasinId) async {
    try {
      // Récupérer les transferts entrants et sortants en parallèle
      List<Future<List<Map<String, dynamic>>>> futures = [
        getTransfertsEnAttente(magasinId, entrants: true), // Entrants
        getTransfertsEnAttente(magasinId, entrants: false), // Sortants
      ];

      List<List<Map<String, dynamic>>> results = await Future.wait(futures);

      List<Map<String, dynamic>> transfertsEntrants = results[0];
      List<Map<String, dynamic>> transfertsSortants = results[1];

      // Calculer les statistiques
      int totalEntrants = transfertsEntrants.length;
      int totalSortants = transfertsSortants.length;

      double montantTotalEntrants = transfertsEntrants.fold(
          0.0, (sum, transfert) => sum + (transfert['totalTransfert'] ?? 0.0));

      double montantTotalSortants = transfertsSortants.fold(
          0.0, (sum, transfert) => sum + (transfert['totalTransfert'] ?? 0.0));

      return {
        'success': true,
        'entrants': transfertsEntrants,
        'sortants': transfertsSortants,
        'statistiques': {
          'totalEntrants': totalEntrants,
          'totalSortants': totalSortants,
          'montantTotalEntrants': montantTotalEntrants,
          'montantTotalSortants': montantTotalSortants,
        }
      };
    } catch (e) {
      print(
          'Erreur lors de la récupération de tous les transferts en attente: $e');

      // Notification d'erreur
      try {
        DocumentSnapshot magasinDoc =
            await _firestore.collection('magasins').doc(magasinId).get();

        String magasinNom = 'Magasin inconnu';
        if (magasinDoc.exists) {
          magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
              'Magasin inconnu';
        }

        await _notificationService.createSystemNotification(
          title: 'Erreur système',
          body: 'Erreur lors de la récupération des transferts en attente',
          storeId: magasinId,
          storeName: magasinNom,
          type: 'system',
          additionalData: {
            'error': e.toString(),
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création de la notification: $notifError');
      }

      return {
        'success': false,
        'message': 'Erreur lors de la récupération: ${e.toString()}',
        'entrants': <Map<String, dynamic>>[],
        'sortants': <Map<String, dynamic>>[],
        'statistiques': {
          'totalEntrants': 0,
          'totalSortants': 0,
          'montantTotalEntrants': 0.0,
          'montantTotalSortants': 0.0,
        }
      };
    }
  }

  /// Méthode utilitaire pour récupérer les transferts en attente avec filtres avancés
  Future<List<Map<String, dynamic>>> getTransfertsEnAttenteAvecFiltres({
    required String magasinId,
    required bool entrants,
    DateTime? dateDebut,
    DateTime? dateFin,
    String?
        magasinPartenaire, // ID du magasin source (pour entrants) ou dest (pour sortants)
    double? montantMin,
    double? montantMax,
    int? limite,
  }) async {
    try {
      String collectionName = entrants
          ? 'transferts_en_attente_entrants'
          : 'transferts_en_attente_sortants';

      Query query = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection(collectionName)
          .where('status', isEqualTo: 'pending');

      // Filtres de date
      if (dateDebut != null) {
        query = query.where('dateTransfert',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
      }
      if (dateFin != null) {
        query = query.where('dateTransfert',
            isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
      }

      // Filtre par magasin partenaire
      if (magasinPartenaire != null) {
        String champMagasin =
            entrants ? 'magasinSourceId' : 'magasinDestinationId';
        query = query.where(champMagasin, isEqualTo: magasinPartenaire);
      }

      // Filtre par montant (nécessite un tri)
      if (montantMin != null) {
        query =
            query.where('totalTransfert', isGreaterThanOrEqualTo: montantMin);
      }
      if (montantMax != null) {
        query = query.where('totalTransfert', isLessThanOrEqualTo: montantMax);
      }

      // Limite et tri
      query = query.orderBy('dateTransfert', descending: true);
      if (limite != null) {
        query = query.limit(limite);
      }

      QuerySnapshot snapshot = await query.get();

      List<Map<String, dynamic>> transferts = [];
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        transferts.add({...data, 'id': doc.id});
      }

      return transferts;
    } catch (e) {
      print('Erreur lors de la récupération des transferts avec filtres: $e');
      return [];
    }
  }

  /// Récupérer TOUS les transferts (en attente, validés, rejetés) avec tri intelligent
  /// Ordre de priorité : 1) Entrants en attente, 2) Sortants en attente, 3) Autres (validés/rejetés)
  Future<Map<String, dynamic>> getAllTransfertsComplets(
      String magasinId) async {
    try {
      List<Map<String, dynamic>> tousLesTransferts = [];

      // 1. TRANSFERTS EN ATTENTE ENTRANTS (priorité 1)
      List<Map<String, dynamic>> entrantsEnAttente =
          await _getTransfertsParType(
              magasinId, 'transferts_en_attente_entrants', 'pending');
      for (var transfert in entrantsEnAttente) {
        transfert['typeAffichage'] = 'entrant_attente';
        transfert['priorite'] = 1;
        transfert['badgeColor'] = 'orange';
        transfert['badgeText'] = 'EN ATTENTE - ENTRANT';
      }

      // 2. TRANSFERTS EN ATTENTE SORTANTS (priorité 2)
      List<Map<String, dynamic>> sortantsEnAttente =
          await _getTransfertsParType(
              magasinId, 'transferts_en_attente_sortants', 'pending');
      for (var transfert in sortantsEnAttente) {
        transfert['typeAffichage'] = 'sortant_attente';
        transfert['priorite'] = 2;
        transfert['badgeColor'] = 'blue';
        transfert['badgeText'] = 'EN ATTENTE - SORTANT';
      }

      // 3. TRANSFERTS ENTRANTS VALIDÉS/REJETÉS (priorité 3)
      List<Map<String, dynamic>> entrantsValides = await _getTransfertsParType(
          magasinId, 'transferts_en_attente_entrants', 'validated');
      List<Map<String, dynamic>> entrantsRejetes = await _getTransfertsParType(
          magasinId, 'transferts_en_attente_entrants', 'rejected');

      for (var transfert in entrantsValides) {
        transfert['typeAffichage'] = 'entrant_valide';
        transfert['priorite'] = 3;
        transfert['badgeColor'] = 'green';
        transfert['badgeText'] = 'VALIDÉ - ENTRANT';
      }

      for (var transfert in entrantsRejetes) {
        transfert['typeAffichage'] = 'entrant_rejete';
        transfert['priorite'] = 3;
        transfert['badgeColor'] = 'red';
        transfert['badgeText'] = 'REJETÉ - ENTRANT';
      }

      // 4. TRANSFERTS SORTANTS VALIDÉS/REJETÉS (priorité 4)
      List<Map<String, dynamic>> sortantsValides = await _getTransfertsParType(
          magasinId, 'transferts_en_attente_sortants', 'validated');
      List<Map<String, dynamic>> sortantsRejetes = await _getTransfertsParType(
          magasinId, 'transferts_en_attente_sortants', 'rejected');

      for (var transfert in sortantsValides) {
        transfert['typeAffichage'] = 'sortant_valide';
        transfert['priorite'] = 4;
        transfert['badgeColor'] = 'green';
        transfert['badgeText'] = 'VALIDÉ - SORTANT';
      }

      for (var transfert in sortantsRejetes) {
        transfert['typeAffichage'] = 'sortant_rejete';
        transfert['priorite'] = 4;
        transfert['badgeColor'] = 'red';
        transfert['badgeText'] = 'REJETÉ - SORTANT';
      }

      // 5. TRANSFERTS RÉALISÉS (anciens, priorité 5)
      List<Map<String, dynamic>> transfertsRealises =
          await getHistoriqueTransfertsRealises(magasinId);
      for (var transfert in transfertsRealises) {
        if (transfert['error'] != true) {
          // Exclure les erreurs
          transfert['typeAffichage'] = 'realise_sortant';
          transfert['priorite'] = 5;
          transfert['badgeColor'] = 'grey';
          transfert['badgeText'] = 'RÉALISÉ - SORTANT';
        }
      }

      // 6. TRANSFERTS REÇUS (anciens, priorité 6)
      List<Map<String, dynamic>> transfertsRecus =
          await getHistoriqueTransfertsRecus(magasinId);
      for (var transfert in transfertsRecus) {
        if (transfert['error'] != true) {
          // Exclure les erreurs
          transfert['typeAffichage'] = 'realise_entrant';
          transfert['priorite'] = 6;
          transfert['badgeColor'] = 'grey';
          transfert['badgeText'] = 'RÉALISÉ - ENTRANT';
        }
      }

      // Combiner tous les transferts
      tousLesTransferts.addAll(entrantsEnAttente);
      tousLesTransferts.addAll(sortantsEnAttente);
      tousLesTransferts.addAll(entrantsValides);
      tousLesTransferts.addAll(entrantsRejetes);
      tousLesTransferts.addAll(sortantsValides);
      tousLesTransferts.addAll(sortantsRejetes);
      tousLesTransferts
          .addAll(transfertsRealises.where((t) => t['error'] != true));
      tousLesTransferts
          .addAll(transfertsRecus.where((t) => t['error'] != true));

      // TRI INTELLIGENT :
      // 1. Par priorité (1 = entrants en attente en premier)
      // 2. Par date (plus récents en premier dans chaque priorité)
      tousLesTransferts.sort((a, b) {
        // D'abord par priorité
        int comparePriorite =
            (a['priorite'] ?? 999).compareTo(b['priorite'] ?? 999);
        if (comparePriorite != 0) return comparePriorite;

        // Puis par date (plus récent en premier)
        Timestamp dateA =
            a['dateTransfert'] ?? a['createdAt'] ?? Timestamp.now();
        Timestamp dateB =
            b['dateTransfert'] ?? b['createdAt'] ?? Timestamp.now();
        return dateB
            .compareTo(dateA); // Ordre décroissant (plus récent d'abord)
      });

      // Calculer les statistiques
      Map<String, int> statistiques = _calculerStatistiques(tousLesTransferts);

      return {
        'success': true,
        'transferts': tousLesTransferts,
        'total': tousLesTransferts.length,
        'statistiques': statistiques,
        'message': 'Transferts récupérés avec succès'
      };
    } catch (e, stack) {
      print('Erreur lors de la récupération complète des transferts: $e');
      print('Stack trace: $stack');

      // Notification d'erreur
      try {
        DocumentSnapshot magasinDoc =
            await _firestore.collection('magasins').doc(magasinId).get();

        String magasinNom = 'Magasin inconnu';
        if (magasinDoc.exists) {
          magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'] ??
              'Magasin inconnu';
        }

        await _notificationService.createSystemNotification(
          title: 'Erreur système',
          body: 'Erreur lors de la récupération complète des transferts',
          storeId: magasinId,
          storeName: magasinNom,
          type: 'system',
          additionalData: {
            'error': e.toString(),
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création de la notification: $notifError');
      }

      return {
        'success': false,
        'message': 'Erreur lors de la récupération: ${e.toString()}',
        'transferts': <Map<String, dynamic>>[],
        'total': 0,
        'statistiques': {},
      };
    }
  }

  /// Méthode helper pour récupérer les transferts par type et statut
  Future<List<Map<String, dynamic>>> _getTransfertsParType(
      String magasinId, String collectionName, String status) async {
    try {
      Query query = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection(collectionName);

      if (status != 'all') {
        query = query.where('status', isEqualTo: status);
      }

      QuerySnapshot snapshot =
          await query.orderBy('dateTransfert', descending: true).get();

      List<Map<String, dynamic>> transferts = [];
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        transferts.add({...data, 'id': doc.id});
      }

      return transferts;
    } catch (e) {
      print('Erreur lors de la récupération des transferts par type: $e');
      return [];
    }
  }

  /// Calculer les statistiques des transferts
  Map<String, int> _calculerStatistiques(
      List<Map<String, dynamic>> transferts) {
    Map<String, int> stats = {
      'entrantsEnAttente': 0,
      'sortantsEnAttente': 0,
      'entrantsValides': 0,
      'entrantsRejetes': 0,
      'sortantsValides': 0,
      'sortantsRejetes': 0,
      'transfertsRealises': 0,
    };

    for (var transfert in transferts) {
      String type = transfert['typeAffichage'] ?? '';
      switch (type) {
        case 'entrant_attente':
          stats['entrantsEnAttente'] = (stats['entrantsEnAttente'] ?? 0) + 1;
          break;
        case 'sortant_attente':
          stats['sortantsEnAttente'] = (stats['sortantsEnAttente'] ?? 0) + 1;
          break;
        case 'entrant_valide':
          stats['entrantsValides'] = (stats['entrantsValides'] ?? 0) + 1;
          break;
        case 'entrant_rejete':
          stats['entrantsRejetes'] = (stats['entrantsRejetes'] ?? 0) + 1;
          break;
        case 'sortant_valide':
          stats['sortantsValides'] = (stats['sortantsValides'] ?? 0) + 1;
          break;
        case 'sortant_rejete':
          stats['sortantsRejetes'] = (stats['sortantsRejetes'] ?? 0) + 1;
          break;
        case 'realise_sortant':
        case 'realise_entrant':
          stats['transfertsRealises'] = (stats['transfertsRealises'] ?? 0) + 1;
          break;
      }
    }

    return stats;
  }

  /// Version simplifiée qui retourne juste la liste triée (sans statistiques)
  Future<List<Map<String, dynamic>>> getTransfertsCompletsTries(
      String magasinId) async {
    Map<String, dynamic> resultat = await getAllTransfertsComplets(magasinId);

    if (resultat['success']) {
      return List<Map<String, dynamic>>.from(resultat['transferts']);
    } else {
      return [];
    }
  }

  /// Annuler un transfert en attente SORTANT (par l'expéditeur)
  /// LOGIQUE NEUTRE : Aucune modification de stock car rien n'a été modifié
  Future<Map<String, dynamic>> annulerTransfertEnAttenteSortant({
    required String transfertId,
    required String magasinSourceId,
    required Map<String, dynamic> userData,
    String? motifAnnulation,
  }) async {
    try {
      print('🔄 Annulation transfert en attente sortant: $transfertId');

      // Récupérer le transfert en attente sortant
      DocumentSnapshot transfertDoc = await _firestore
          .collection('magasins')
          .doc(magasinSourceId)
          .collection('transferts_en_attente_sortants')
          .doc(transfertId)
          .get();

      if (!transfertDoc.exists) {
        return {
          'success': false,
          'message': 'Transfert en attente sortant non trouvé'
        };
      }

      Map<String, dynamic> transfertData =
          transfertDoc.data() as Map<String, dynamic>;

      // Vérifier que le transfert est bien en attente
      if (transfertData['status'] != 'pending') {
        return {
          'success': false,
          'message':
              'Ce transfert n\'est plus en attente (statut: ${transfertData['status']})'
        };
      }

      // Vérifier que c'est bien l'expéditeur qui annule
      if (transfertData['magasinSourceId'] != magasinSourceId) {
        return {
          'success': false,
          'message':
              'Vous ne pouvez annuler que vos propres transferts sortants'
        };
      }

      String magasinDestinationId = transfertData['magasinDestinationId'];
      String magasinSourceNom = transfertData['magasinSourceNom'];
      String magasinDestinationNom = transfertData['magasinDestinationNom'];
      Timestamp maintenant = Timestamp.now();

      print('📝 Marquage comme annulé dans les deux magasins...');

      // Créer un batch pour les opérations
      WriteBatch batch = _firestore.batch();

      // 1. Marquer comme annulé dans le magasin SOURCE (sortant)
      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinSourceId)
              .collection('transferts_en_attente_sortants')
              .doc(transfertId),
          {
            'status': 'cancelled',
            'dateAnnulation': maintenant,
            'annulePar': userData['id'] ?? 'unknown',
            'nomAnnuleur': userData['nom'] ?? 'Expéditeur',
            'motifAnnulation': motifAnnulation ?? 'Annulé par l\'expéditeur',
            'updatedAt': maintenant,
          });

      // 2. Marquer comme annulé dans le magasin DESTINATION (entrant)
      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinDestinationId)
              .collection('transferts_en_attente_entrants')
              .doc(transfertId),
          {
            'status': 'cancelled',
            'dateAnnulation': maintenant,
            'annulePar': userData['id'] ?? 'unknown',
            'nomAnnuleur': userData['nom'] ?? 'Expéditeur',
            'motifAnnulation': motifAnnulation ?? 'Annulé par l\'expéditeur',
            'updatedAt': maintenant,
          });

      // Exécuter les opérations
      await batch.commit();

      print('✅ Transfert en attente annulé avec succès');

      // NOTIFICATIONS
      try {
        // Notification pour le magasin source (expéditeur)
        await _notificationService.createSystemNotification(
          title: 'Transfert annulé',
          body: 'Votre transfert vers $magasinDestinationNom a été annulé',
          storeId: magasinSourceId,
          storeName: magasinSourceNom,
          userId: userData['id'] ?? 'unknown',
          userName: userData['nom'] ?? 'Expéditeur',
          type: 'transfer_out',
          additionalData: {
            'transfertId': transfertId,
            'magasinDestinationNom': magasinDestinationNom,
            'motifAnnulation': motifAnnulation,
            'nombreProduits': (transfertData['produits'] as List?)?.length ?? 0,
          },
        );

        // Notification pour le magasin destination
        await _notificationService.createSystemNotification(
          title: 'Transfert annulé',
          body:
              'Le transfert depuis $magasinSourceNom a été annulé par l\'expéditeur',
          storeId: magasinDestinationId,
          storeName: magasinDestinationNom,
          type: 'transfer_in',
          additionalData: {
            'transfertId': transfertId,
            'magasinSourceNom': magasinSourceNom,
            'motifAnnulation': motifAnnulation,
            'nombreProduits': (transfertData['produits'] as List?)?.length ?? 0,
          },
        );
      } catch (notifError) {
        print('Erreur lors de la création des notifications: $notifError');
        // Ne pas faire échouer l'annulation pour une erreur de notification
      }

      return {
        'success': true,
        'message': 'Transfert en attente annulé avec succès'
      };
    } catch (e, stack) {
      print('💥 Erreur lors de l\'annulation du transfert en attente: $e');
      print('Stack trace: $stack');

      // Notification d'erreur
      try {
        await _notificationService.createSystemNotification(
          title: 'Erreur d\'annulation',
          body:
              'Erreur technique lors de l\'annulation du transfert en attente',
          storeId: magasinSourceId,
          userId: userData['id'] ?? 'unknown',
          userName: userData['nom'] ?? 'Expéditeur',
          type: 'system',
          additionalData: {
            'error': e.toString(),
            'transfertId': transfertId,
          },
        );
      } catch (notifError) {
        print(
            'Erreur lors de la création de la notification d\'erreur: $notifError');
      }

      return {
        'success': false,
        'message': 'Erreur lors de l\'annulation: ${e.toString()}'
      };
    }
  }
}
