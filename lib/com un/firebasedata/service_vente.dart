import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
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

  /// Réaliser une nouvelle vente
  Future<Map<String, dynamic>> realiserVente({
    required String magasinId,
    required List<ModelProduitVentes> produits,
    required num montantVerse,
    required Map<String, dynamic> userData,
  }) async {
    try {
      // Version modifiée de la vérification
      // Si un magasinId valide est fourni, considérer que l'utilisateur est dans ce magasin
      bool isInMagasin = true;
      String? userMagasinId = magasinId;

      // Utiliser la vérification standard uniquement comme fallback
      if (magasinId.isEmpty) {
        final magasinStatus = Utils.checkUserMagasinStatus(userData);
        isInMagasin = magasinStatus['isInMagasin'] ?? false;
        userMagasinId = magasinStatus['magasinId'];
      }

      if (!isInMagasin || userMagasinId == null || userMagasinId.isEmpty) {
        return {
          'success': false,
          'message': 'Vous devez être dans un magasin pour effectuer une vente'
        };
      }

      // Le reste du code reste inchangé...
      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';
      final Timestamp dateVente = Timestamp.now();

      // Utiliser un WriteBatch pour regrouper les opérations Firebase
      final WriteBatch batch = _firestore.batch();

      // Vérifier la disponibilité des stocks et calculer le total
      List<ModelProduitVentes> produitsValides = [];
      num totalVente = 0;

      print(
          "Vérification de la disponibilité des stocks pour ${produits.length} produits");

      for (var produit in produits) {
        // Vérifier que les champs numériques ne sont pas null
        if (produit.prixVente == null) {
          print("ATTENTION: prixVente est null pour ${produit.nomProduit}");
          // Notification pour erreur de prix
          await _notificationService.createSystemNotification(
              title: 'Erreur de vente',
              body: 'Prix de vente non défini pour ${produit.nomProduit}',
              storeId: magasinId,
              userId: userId,
              userName: userName,
              type: 'error',
              additionalData: {
                'productId': produit.idProduit,
                'error': 'missing_price'
              });
          return {
            'success': false,
            'message': 'Prix de vente non défini pour ${produit.nomProduit}'
          };
        }

        if (produit.prixTotalProduit == null) {
          print(
              "ATTENTION: prixTotalProduit est null pour ${produit.nomProduit}");
          return {
            'success': false,
            'message': 'Prix total non défini pour ${produit.nomProduit}'
          };
        }

        if (produit.qteProduit == null) {
          print("ATTENTION: qteProduit est null pour ${produit.nomProduit}");
          return {
            'success': false,
            'message': 'Quantité non définie pour ${produit.nomProduit}'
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
                'Produit ${produit.nomProduit} non trouvé dans le magasin'
          };
        }

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        num stockActuel = (produitData['qte'] ?? 0);

        if (stockActuel < quantite) {
          print(
              "Stock insuffisant pour ${produit.nomProduit} (disponible: $stockActuel, demandé: $quantite)");

          // Notifier du stock insuffisant
          await _notificationService.createStockNotification(
              storeId: magasinId,
              storeName: await _getMagasinName(magasinId),
              productName: produit.nomProduit,
              quantity: stockActuel,
              operation: 'low_stock',
              userId: userId,
              userName: userName,
              additionalInfo:
                  'Vente impossible: quantité demandée ($quantite)');

          return {
            'success': false,
            'message':
                'Stock insuffisant pour ${produit.nomProduit} (disponible: $stockActuel, demandé: $quantite)'
          };
        }

        // Vérifier si le stock devient faible après la vente
        num seuilAlerte = produitData['seuilAlerte'] ?? 0;
        num stockApresVente = stockActuel - quantite;
        if (stockApresVente <= seuilAlerte && seuilAlerte > 0) {
          // Programmer une notification de stock faible
          await _notificationService.createStockNotification(
              storeId: magasinId,
              storeName: await _getMagasinName(magasinId),
              productName: produit.nomProduit,
              quantity: stockApresVente,
              operation: 'low_stock',
              userId: userId,
              userName: userName,
              additionalInfo: 'Stock sous le seuil d\'alerte ($seuilAlerte)');
        } // Récupérer le prix d'achat actuel (le plus récent)
        num prixAchat = 0;
        if (produitData['prixAchat'] != null &&
            produitData['prixAchat'] is List &&
            (produitData['prixAchat'] as List).isNotEmpty) {
          List<dynamic> prixAchatList = produitData['prixAchat'];
          prixAchatList.sort((a, b) {
            // Gérer les valeurs nulles dans la comparaison
            final dateA = a['dateEntreeVigueur'];
            final dateB = b['dateEntreeVigueur'];

            // Si les deux sont nulles, les considérer comme égales
            if (dateA == null && dateB == null) return 0;
            // Les valeurs nulles viennent en dernier lors du tri
            if (dateA == null) return 1;
            if (dateB == null) return -1;

            // Conversion sûre maintenant que nous savons qu'ils ne sont pas nuls
            return (dateB as Timestamp).compareTo(dateA as Timestamp);
          });
          prixAchat = prixAchatList.first['prix'] ??
              0; // Utilisation d'une valeur par défaut
        }
        // Mettre à jour le produit avec le prix d'achat
        ModelProduitVentes produitMisAJour = produit.copyWith();
        produitMisAJour.prixAchat = prixAchat;

        // S'assurer que tous les champs numériques sont définis
        if (produitMisAJour.prixTotalProduit == null) {
          produitMisAJour.prixTotalProduit =
              produitMisAJour.prixVente * produitMisAJour.qteProduit;
        }

        produitsValides.add(produitMisAJour);
        totalVente += produitMisAJour.prixTotalProduit;

        print(
            "Ajout du produit: ${produitMisAJour.nomProduit}, Prix unitaire: ${produitMisAJour.prixVente}, Quantité: ${produitMisAJour.qteProduit}, Total: ${produitMisAJour.prixTotalProduit}");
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
          'message': 'Le montant versé est insuffisant'
        };
      }

      // Générer un ID pour la vente
      final String venteId = _uuid.v4();
      print("ID de vente généré: $venteId");

      // Convertir ModelProduitVentes en Map pour stockage Firestore
      List<Map<String, dynamic>> produitsMap = produitsValides
          .map((p) => {
                'idProduit': p.idProduit,
                'nomProduit': p.nomProduit,
                'unite': p.unite,
                'qteProduit': p.qteProduit,
                'prixVente': p.prixVente,
                'prixAchat': p.prixAchat,
                'prixTotalProduit': p.prixTotalProduit,
              })
          .toList();

      // Créer le document de vente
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
      };

      // Ajouter le document de vente
      batch.set(
          _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('ventes')
              .doc(venteId),
          venteData);

      // Mise à jour des stocks
      print("Mise à jour des stocks pour ${produitsValides.length} produits");
      for (var produit in produitsValides) {
        String produitId = produit.idProduit;
        num quantite = produit.qteProduit;

        // Calculer le nouveau stock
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

        // Mettre à jour le stock
        batch.update(
            _firestore
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(produitId),
            {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()});
      }

      // Exécuter le batch
      await batch.commit();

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
      );

      // Notification de vente réussie
      String magasinNom = await _getMagasinName(magasinId);

      return {
        'success': true,
        'message': 'Vente réalisée avec succès',
        'vente': nouvelleVente,
        'venteData': venteData
      };
    } catch (e, stack) {
      print('Erreur lors de la réalisation de la vente: $e');
      print('Stack trace: $stack');

      // Notification d'erreur
      await _notificationService.createSystemNotification(
          title: 'Erreur de vente',
          body: 'Une erreur est survenue: ${e.toString()}',
          storeId: magasinId,
          type: 'error');

      return {
        'success': false,
        'message': 'Erreur lors de la réalisation de la vente: ${e.toString()}'
      };
    }
  }

  Future<List<Map<String, dynamic>>> getHistoriqueVentes(
    String magasinId, {
    DateTime? dateDebut,
    DateTime? dateFin,
    String? vendeurId,
    int limit = 50,
    bool inclureAnnulees =
        false, // Nouveau paramètre pour contrôler si les ventes annulées sont incluses
  }) async {
    try {
      // Construire la requête
      Query query = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .orderBy('date', descending: true);

      // Par défaut, ne pas inclure les ventes annulées
      if (!inclureAnnulees) {
        query = query.where('annule', isEqualTo: false);
      }

      // Ajouter les filtres si nécessaire
      if (dateDebut != null) {
        query = query.where('date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
      }

      if (dateFin != null) {
        query = query.where('date',
            isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
      }

      if (vendeurId != null) {
        query = query.where('idVendeur', isEqualTo: vendeurId);
      }

      // Limiter le nombre de résultats
      query = query.limit(limit);

      // Exécuter la requête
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
              'Erreur lors de la récupération des ventes: ${e.toString()}'
        }
      ];
    }
  }

  /// Récupérer les détails d'une vente spécifique
  Future<Map<String, dynamic>> getDetailVente(
      String venteId, String magasinId) async {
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
      String venteId, String magasinId, Map<String, dynamic> userData) async {
    try {
      // Récupérer les données utilisateur
      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';

      // Récupérer les données de la vente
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

      // Vérifier si la vente n'est pas déjà annulée
      if (venteData['annule'] == true) {
        return {'success': false, 'message': 'Cette vente a déjà été annulée'};
      }

      // Vérifier si la vente est récente (moins de 24h par exemple)
      Timestamp dateVente = venteData['date'];
      Timestamp maintenant = Timestamp.now();

      // Calcul de la différence en heures
      int differenceHeures = (maintenant.seconds - dateVente.seconds) ~/ 3600;

      if (differenceHeures > 24) {
        return {
          'success': false,
          'message': 'Impossible d\'annuler une vente après 24 heures'
        };
      }

      // Créer un batch pour les opérations
      WriteBatch batch = _firestore.batch();

      // Restaurer les stocks des produits vendus
      List<dynamic> produits = venteData['produits'] ?? [];

      for (var produit in produits) {
        String produitId = produit['idProduit'] ?? '';
        // Vérifier si l'ID du produit est valide
        if (produitId.isEmpty) {
          continue; // Ignorer ce produit et passer au suivant
        }

        // Convertir explicitement en num et utiliser 0 si null
        num quantite = 0;
        if (produit['qteProduit'] != null) {
          // S'assurer que la quantité est bien un nombre
          quantite = num.tryParse(produit['qteProduit'].toString()) ?? 0;
        }

        // Ne pas restaurer de stock si la quantité est 0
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
          // S'assurer que stockActuel est bien un nombre
          num stockActuel = 0;
          if (produitData['qte'] != null) {
            stockActuel = num.tryParse(produitData['qte'].toString()) ?? 0;
          }

          // Augmenter le stock
          num nouveauStock = stockActuel + quantite;

          batch.update(
              _firestore
                  .collection('magasins')
                  .doc(magasinId)
                  .collection('produits')
                  .doc(produitId),
              {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()});
        }
      }

      // Marquer la vente comme annulée
      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('ventes')
              .doc(venteId),
          {
            'annule': true,
            'dateAnnulation': maintenant,
            'updatedAt': maintenant
          });

      // Exécuter toutes les opérations
      await batch.commit();

      // Déclencher la mise à jour des rapports après annulation
      _triggerReportUpdateInBackground('annulation_vente');
      // Notification d'annulation de vente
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
            'action':
                'deleted' // Ajouter cette ligne pour conserver l'information
          });

      return {'success': true, 'message': 'La vente a été annulée avec succès'};
    } catch (e, stack) {
      print('Erreur lors de l\'annulation de la vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message': 'Erreur lors de l\'annulation de la vente: ${e.toString()}'
      };
    }
  }

  /// Restaurer le stock d'un produit après annulation d'une vente
  Future<void> _restaurerStock(WriteBatch batch, String magasinId,
      String produitId, num quantite) async {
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

      // Augmenter le stock
      num nouveauStock = stockActuel + quantite;

      batch.update(
          _firestore
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .doc(produitId),
          {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()});
    }
  }

  /// Modifier une vente existante
  Future<Map<String, dynamic>> modifierVente({
    required String venteId,
    required String magasinId,
    required List<ModelProduitVentes> nouveauxProduits,
    required num montantVerse,
    required Map<String, dynamic> userData,
  }) async {
    try {
      // Récupérer les données utilisateur
      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';

      // Vérification que montantVerse n'est pas null
      if (montantVerse == null) {
        return {
          'success': false,
          'message': 'Le montant versé ne peut pas être nul'
        };
      }

      // Version modifiée de la vérification
      // Si un magasinId valide est fourni, considérer que l'utilisateur est dans ce magasin
      bool isInMagasin = true;
      String? userMagasinId = magasinId;

      // Utiliser la vérification standard uniquement comme fallback
      if (magasinId.isEmpty) {
        final magasinStatus = Utils.checkUserMagasinStatus(userData);
        isInMagasin = magasinStatus['isInMagasin'] ?? false;
        userMagasinId = magasinStatus['magasinId'];
      }

      if (!isInMagasin || userMagasinId == null || userMagasinId.isEmpty) {
        return {
          'success': false,
          'message': 'Vous devez être dans un magasin pour effectuer une vente'
        };
      }

      // Récupérer la vente existante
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

      // Stocker l'ancienne valeur totale pour la notification
      num ancienTotalVente = venteData['totalVente'] ?? 0;

      // Vérifier si la vente est annulée
      if (venteData['annule'] == true) {
        return {
          'success': false,
          'message': 'Impossible de modifier une vente annulée'
        };
      }

      // Vérifier si la vente est récente (moins de 24h par exemple)
      Timestamp dateVente = venteData['date'];
      Timestamp maintenant = Timestamp.now();
      int differenceHeures = (maintenant.seconds - dateVente.seconds) ~/ 3600;

      if (differenceHeures > 24) {
        return {
          'success': false,
          'message': 'Impossible de modifier une vente après 24 heures'
        };
      }

      // Utiliser un WriteBatch pour regrouper les opérations Firebase
      final WriteBatch batch = _firestore.batch();

      // Récupérer les produits de la vente originale
      List<dynamic> anciensProduits = venteData['produits'] ?? [];

      // Restaurer les stocks des produits de la vente originale
      for (var produit in anciensProduits) {
        String produitId = produit['idProduit'] ?? '';
        if (produitId.isEmpty) {
          continue; // Ignorer ce produit et passer au suivant
        }

        // Convertir explicitement en num et utiliser 0 si null
        num quantite = 0;
        if (produit['qteProduit'] != null) {
          quantite = num.tryParse(produit['qteProduit'].toString()) ?? 0;
        }

        // Ne pas restaurer de stock si la quantité est 0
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

          // Augmenter le stock
          num nouveauStock = stockActuel + quantite;

          batch.update(
              _firestore
                  .collection('magasins')
                  .doc(magasinId)
                  .collection('produits')
                  .doc(produitId),
              {'qte': nouveauStock, 'updatedAt': FieldValue.serverTimestamp()});
        }
      }

      // Vérifier et préparer les nouveaux produits
      List<ModelProduitVentes> produitsValides = [];
      num totalVente = 0;

      for (var produit in nouveauxProduits) {
        // Vérifier que les champs numériques ne sont pas null
        if (produit.prixVente == null) {
          print("ATTENTION: prixVente est null pour ${produit.nomProduit}");
          return {
            'success': false,
            'message': 'Prix de vente non défini pour ${produit.nomProduit}'
          };
        }

        if (produit.qteProduit == null) {
          print("ATTENTION: qteProduit est null pour ${produit.nomProduit}");
          return {
            'success': false,
            'message': 'Quantité non définie pour ${produit.nomProduit}'
          };
        }

        // Vérifier le stock
        DocumentSnapshot produitDoc = await _firestore
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produit.idProduit)
            .get();

        if (!produitDoc.exists) {
          print("Produit non trouvé dans le magasin: ${produit.idProduit}");
          return {
            'success': false,
            'message':
                'Produit ${produit.nomProduit} non trouvé dans le magasin'
          };
        }

        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;
        num stockActuel = 0;
        if (produitData['qte'] != null) {
          stockActuel = num.tryParse(produitData['qte'].toString()) ?? 0;
        }

        if (stockActuel < produit.qteProduit) {
          print(
              "Stock insuffisant pour ${produit.nomProduit} (disponible: $stockActuel, demandé: ${produit.qteProduit})");

          // Notifier du stock insuffisant
          await _notificationService.createStockNotification(
              storeId: magasinId,
              storeName: await _getMagasinName(magasinId),
              productName: produit.nomProduit,
              quantity: stockActuel,
              operation: 'low_stock',
              userId: userId,
              userName: userName,
              additionalInfo:
                  'Modification de vente impossible: stock insuffisant');

          return {
            'success': false,
            'message':
                'Stock insuffisant pour ${produit.nomProduit} (disponible: $stockActuel, demandé: ${produit.qteProduit})'
          };
        }

        // Vérifier si le stock devient faible après la modification
        num seuilAlerte = produitData['seuilAlerte'] ?? 0;
        num stockApresVente = stockActuel - produit.qteProduit;
        if (stockApresVente <= seuilAlerte && seuilAlerte > 0) {
          // Programmer une notification de stock faible
          await _notificationService.createStockNotification(
              storeId: magasinId,
              storeName: await _getMagasinName(magasinId),
              productName: produit.nomProduit,
              quantity: stockApresVente,
              operation: 'low_stock',
              userId: userId,
              userName: userName,
              additionalInfo:
                  'Stock sous le seuil d\'alerte après modification de vente');
        }

        // Récupérer le prix d'achat actuel (le plus récent)
        num prixAchat = 0;
        if (produitData['prixAchat'] != null &&
            produitData['prixAchat'] is List &&
            (produitData['prixAchat'] as List).isNotEmpty) {
          List<dynamic> prixAchatList = produitData['prixAchat'];
          prixAchatList.sort((a, b) {
            Timestamp dateA = a['dateEntreeVigueur'];
            Timestamp dateB = b['dateEntreeVigueur'];
            return dateB.compareTo(dateA); // Du plus récent au plus ancien
          });

          // Vérifier que prix n'est pas null
          if (prixAchatList.first['prix'] != null) {
            prixAchat =
                num.tryParse(prixAchatList.first['prix'].toString()) ?? 0;
          }
        }

        // Mettre à jour le produit avec le prix d'achat
        ModelProduitVentes produitMisAJour = produit.copyWith();
        produitMisAJour.prixAchat = prixAchat;

        // Calculer le prix total du produit s'il n'est pas défini
        if (produitMisAJour.prixTotalProduit == null) {
          produitMisAJour.prixTotalProduit =
              produitMisAJour.prixVente * produitMisAJour.qteProduit;
        }

        produitsValides.add(produitMisAJour);
        totalVente += produitMisAJour.prixTotalProduit;

        print(
            "Produit ajouté: ${produitMisAJour.nomProduit}, Prix: ${produitMisAJour.prixVente}, Qté: ${produitMisAJour.qteProduit}, Total: ${produitMisAJour.prixTotalProduit}");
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
          'message': 'Le montant versé est insuffisant'
        };
      }

      // Convertir ModelProduitVentes en Map pour stockage Firestore
      List<Map<String, dynamic>> produitsMap = produitsValides
          .map((p) => {
                'idProduit': p.idProduit,
                'nomProduit': p.nomProduit,
                'unite': p.unite ?? '', // Ajouter valeur par défaut
                'qteProduit': p.qteProduit,
                'prixVente': p.prixVente,
                'prixAchat': p.prixAchat ?? 0, // Ajouter valeur par défaut
                'prixTotalProduit': p.prixTotalProduit,
              })
          .toList();

      // Mettre à jour le document de vente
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
          });

      // Mettre à jour les stocks pour les nouveaux produits
      for (var produit in produitsValides) {
        String produitId = produit.idProduit;
        num quantite = produit.qteProduit;

        // Déduire le stock pour chaque nouveau produit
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
              'updatedAt': FieldValue.serverTimestamp()
            });
      }

      // Exécuter toutes les opérations
      await batch.commit();

      // Après la ligne 864 (modification vente):
      _triggerReportUpdateInBackground('modification_vente');
      // Récupérer le nom du magasin pour la notification
      String magasinNom = await _getMagasinName(magasinId);

      // IMPORTANT: Création d'une seule notification, avec un type spécifique comme supprimerVente
      await _notificationService.createSystemNotification(
          title: 'Vente modifiée',
          body:
              'Vente de ${totalVente.toStringAsFixed(2)} FCFA modifiée dans $magasinNom',
          storeId: magasinId,
          storeName: magasinNom,
          userId: userId,
          userName: userName,
          type:
              'sale_modified', // Utiliser un type spécifique au lieu de 'sale'
          additionalData: {
            'venteId': venteId,
            'ancienneValeur': ancienTotalVente,
            'nouvelleValeur': totalVente,
            'action': 'modified',
            'produits': produitsValides
                .map((p) => {
                      'idProduit': p.idProduit,
                      'nomProduit': p.nomProduit,
                      'quantite': p.qteProduit
                    })
                .toList(),
            'dateModification': maintenant.millisecondsSinceEpoch,
            'modificationId':
                '${venteId}_${maintenant.millisecondsSinceEpoch}' // Identifiant unique pour cette modification
          });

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
          'dateModification': maintenant.millisecondsSinceEpoch
        }
      };
    } catch (e, stack) {
      print('Erreur lors de la modification de la vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message': 'Erreur lors de la modification de la vente: ${e.toString()}'
      };
    }
  }

  /// Obtenir les statistiques de vente pour un magasin
  Future<Map<String, dynamic>> getStatistiquesVentes(
    String magasinId, {
    DateTime? dateDebut,
    DateTime? dateFin,
    String? vendeurId,
  }) async {
    try {
      // Construire la requête
      Query query = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .where('annule', isEqualTo: false);

      // Ajouter les filtres si nécessaire
      if (dateDebut != null) {
        query = query.where('date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
      }

      if (dateFin != null) {
        query = query.where('date',
            isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
      }

      if (vendeurId != null) {
        query = query.where('idVendeur', isEqualTo: vendeurId);
      }

      // Exécuter la requête
      QuerySnapshot snapshot = await query.get();

      // Calculer les statistiques
      num totalVentes = 0;
      int nombreVentes = 0;
      Map<String, num> ventesParProduit = {};
      Map<String, num> ventesParVendeur = {};

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Incrémenter le total des ventes
        totalVentes += data['totalVente'];
        nombreVentes++;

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

      // Transformer les données pour faciliter l'exploitation côté client
      List<Map<String, dynamic>> topProduits =
          ventesParProduit.entries.map((entry) {
        List<String> keyParts = entry.key.split(':');
        return {
          'id': keyParts[0],
          'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
          'total': entry.value,
        };
      }).toList();

      // Trier les produits par total des ventes (du plus vendu au moins vendu)
      topProduits
          .sort((a, b) => (b['total'] as num).compareTo(a['total'] as num));

      List<Map<String, dynamic>> topVendeurs =
          ventesParVendeur.entries.map((entry) {
        List<String> keyParts = entry.key.split(':');
        return {
          'id': keyParts[0],
          'nom': keyParts.length > 1 ? keyParts[1] : 'Inconnu',
          'total': entry.value,
        };
      }).toList();

      // Trier les vendeurs par total des ventes (du meilleur au moins bon)
      topVendeurs
          .sort((a, b) => (b['total'] as num).compareTo(a['total'] as num));

      return {
        'success': true,
        'totalVentes': totalVentes,
        'nombreVentes': nombreVentes,
        'moyenneParVente': nombreVentes > 0 ? totalVentes / nombreVentes : 0,
        'topProduits': topProduits.take(10).toList(), // Top 10 des produits
        'topVendeurs': topVendeurs,
      };
    } catch (e, stack) {
      print('Erreur lors du calcul des statistiques de vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message': 'Erreur lors du calcul des statistiques: ${e.toString()}'
      };
    }
  }

  Future<Map<String, dynamic>> supprimerVente(
      String venteId, String magasinId, Map<String, dynamic> userData) async {
    try {
      // Récupérer les données utilisateur
      final String userId = userData['userId'] ?? 'unknown';
      final String userName = userData['nom'] ?? 'Utilisateur inconnu';

      // Vérifier les paramètres
      if (venteId.isEmpty || magasinId.isEmpty) {
        return {'success': false, 'message': 'Paramètres invalides'};
      }

      // Référence directe au document
      final DocumentReference venteRef = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .doc(venteId);

      // Vérifier l'existence
      DocumentSnapshot venteDoc = await venteRef.get();
      if (!venteDoc.exists) {
        return {'success': false, 'message': 'Vente non trouvée'};
      }

      Map<String, dynamic> venteData = venteDoc.data() as Map<String, dynamic>;

      // Restaurer les stocks (comme dans annulerVente)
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

      // Marquer comme annulée plutôt que de supprimer
      // Cela préserve l'historique tout en "supprimant" fonctionnellement
      batch.update(venteRef, {
        'annule': true,
        'dateAnnulation': Timestamp.now(),
        'updatedAt': Timestamp.now(),
        'suppressionManuelle':
            true // Marqueur spécial pour indiquer une suppression manuelle
      });

      // Exécuter toutes les opérations
      await batch.commit();
// Après la ligne 1077 (suppression vente):
      _triggerReportUpdateInBackground('suppression_vente');
      // Notification de suppression de vente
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
          additionalData: {
            'venteId': venteId,
            'montant': totalVente,
          });

      return {
        'success': true,
        'message': 'La vente a été supprimée avec succès'
      };
    } catch (e, stack) {
      print('Erreur lors de la suppression de la vente: $e');
      print('Stack trace: $stack');
      return {
        'success': false,
        'message': 'Erreur lors de la suppression: ${e.toString()}'
      };
    }
  }

  /// Récupérer le nom d'un magasin à partir de son ID
  Future<String> _getMagasinName(String magasinId) async {
    try {
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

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

  /// Méthode utilitaire pour envoyer une notification lors de la création d'un produit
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
          'quantite': productData['qte']
        });
  }

  /// Méthode utilitaire pour envoyer une notification lors de la modification d'un produit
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
    // Détecter un changement de prix spécifiquement
    if (oldData['prixVente'] != newData['prixVente']) {
      action = 'price_change';
    }
    // Détecter un changement de seuil de stock
    else if (oldData['seuilAlerte'] != newData['seuilAlerte']) {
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
        });
  }

  /// Méthode utilitaire pour envoyer une notification lors de la suppression d'un produit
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
        additionalData: {'productId': productId});
  }
}
