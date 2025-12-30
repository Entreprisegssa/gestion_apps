import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/donnees_produits_magasincom2.dart';


/// Service spécialisé pour la gestion des entrées de produits com2 avec gestion par magasin uniquement
class ServiceEntreeProduitscom2 {
  static final ServiceEntreeProduitscom2 _instance =
      ServiceEntreeProduitscom2._internal();
  factory ServiceEntreeProduitscom2() => _instance;
  ServiceEntreeProduitscom2._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Créer une entrée en stock pour un magasin
  Future<Map<String, dynamic>> creerEntreeStock({
    required String idMagasin,
    required String nomMagasin,
    required List<Map<String, dynamic>> produitsAjouter,
    String? numeroFacture,
    String? fournisseur,
    String? commentaire,
    String? saisiePar,
    String? saisieParId,
    String typeEntree = 'achat',
  }) async {
    try {
      // 1. Générer l'ID et le code d'entrée
      final entreeId = _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees')
          .doc()
          .id;

      final codeEntree = EntreeStockcom2.genererCodeEntree();

      // 2. Préparer les données des produits avec les informations complètes
      List<Map<String, dynamic>> produitsArray = [];
      num quantiteTotale = 0;

      for (var produitInfo in produitsAjouter) {
        final quantite = produitInfo['quantite'];
        quantiteTotale += quantite;

        // Obtenir la quantité actuelle en stock pour ce magasin
        final quantiteAvant = await _getQuantiteActuelleStockMagasin(
          idMagasin: idMagasin,
          idProduit: produitInfo['idProduit'],
        );

        final produitMap = EntreeStockcom2.creerMapProduit(
          idProduit: produitInfo['idProduit'],
          nomProduit: produitInfo['nomProduit'],
          quantite: quantite,
          unite: produitInfo['unite'] ?? 'Pièce',
          marque: produitInfo['marque'],
          modele: produitInfo['modele'],
          categorieNom: produitInfo['categorieNom'],
          imageUrl: produitInfo['imageUrl'],
          description: produitInfo['description'],
          quantiteAvant: quantiteAvant,
          quantiteApres: quantiteAvant + quantite,
        );

        produitsArray.add(produitMap);
      }

      // 3. Créer l'objet EntreeStockcom2 avec les données du magasin
      final entreeStock = EntreeStockcom2(
        idEntree: entreeId,
        codeEntree: codeEntree,
        idMagasin: idMagasin,
        nomMagasin: nomMagasin,
        numeroFacture: numeroFacture,
        fournisseur: fournisseur,
        commentaire: commentaire,
        dateEntree: Timestamp.now(),
        saisiePar: saisiePar,
        saisieParId: saisieParId,
        produits: produitsArray,
        nombreProduits: produitsArray.length,
        quantiteTotale: quantiteTotale,
        dateCreation: Timestamp.now(),
        typeEntree: typeEntree,
      );

      // 4. Enregistrer l'entrée et mettre à jour les stocks du magasin
      await _enregistrerEntreeConsolidee(entreeStock);
      await _mettreAJourStocksMagasin(entreeStock);

      return {
        'success': true,
        'message': 'Entrée créée avec succès pour le magasin $nomMagasin',
        'entree': entreeStock,
        'codeEntree': codeEntree,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de la création de l\'entrée: $e',
      };
    }
  }

  /// Obtenir la quantité actuelle en stock pour un magasin
  Future<num> _getQuantiteActuelleStockMagasin({
    required String idMagasin,
    required String idProduit,
  }) async {
    try {
      final stockDoc = await _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('produits_stock')
          .doc(idProduit)
          .get();

      if (stockDoc.exists) {
        final data = stockDoc.data() as Map<String, dynamic>;
        return data['quantiteEnStock'] ?? 0;
      }
      return 0;
    } catch (e) {
      print('Erreur lors de la récupération de la quantité: $e');
      return 0;
    }
  }

  /// Enregistrer l'entrée consolidée
  Future<void> _enregistrerEntreeConsolidee(EntreeStockcom2 entree) async {
    try {
      final docRef = _firestore
          .collection('magasins')
          .doc(entree.idMagasin)
          .collection('entrees')
          .doc(entree.idEntree);

      await docRef.set(entree.toMap());
      print('Entrée consolidée enregistrée avec succès. Code: ${entree.codeEntree}');
    } catch (e) {
      print('Erreur lors de l\'enregistrement de l\'entrée: $e');
      rethrow;
    }
  }

  /// Mettre à jour les stocks dans la collection du magasin
  Future<void> _mettreAJourStocksMagasin(EntreeStockcom2 entree) async {
    try {
      final batch = _firestore.batch();

      for (var produitMap in entree.produits) {
        final produitRef = _firestore
            .collection('magasins')
            .doc(entree.idMagasin)
            .collection('produits_stock')
            .doc(produitMap['idProduit']);

        // Vérifier si le produit existe déjà dans ce magasin
        final produitDoc = await produitRef.get();

        if (produitDoc.exists) {
          // Mettre à jour la quantité existante
          final data = produitDoc.data() as Map<String, dynamic>;
          final quantiteActuelle = data['quantiteEnStock'] ?? 0;
          final nouvelleQuantite = quantiteActuelle + produitMap['quantite'];

          batch.update(produitRef, {
            'quantiteEnStock': nouvelleQuantite,
            'statut': nouvelleQuantite > 0 ? 'en_stock' : 'rupture',
            'lastModified': Timestamp.now(),
            'lastEntreeDate': Timestamp.now(),
            'lastEntreeCode': entree.codeEntree,
          });
        } else {
          // Créer un nouveau document stock pour ce produit dans ce magasin
          final stockProduit = {
            'idStock': produitMap['idProduit'],
            'idProduit': produitMap['idProduit'],
            'nomProduit': produitMap['nomProduit'],
            'imageUrl': produitMap['imageUrl'],
            'idMagasin': entree.idMagasin,
            'nomMagasin': entree.nomMagasin,
            'quantiteEnStock': produitMap['quantite'],
            'unite': produitMap['unite'],
            'marque': produitMap['marque'],
            'modele': produitMap['modele'],
            'categorieNom': produitMap['categorieNom'],
            'isActif': true,
            'statut': 'en_stock',
            'dateCreation': Timestamp.now(),
            'lastModified': Timestamp.now(),
            'lastEntreeCode': entree.codeEntree,
            'lastEntreeDate': Timestamp.now(),
          };

          batch.set(produitRef, stockProduit);
        }
      }

      await batch.commit();
      print('Stocks mis à jour pour le magasin ${entree.nomMagasin}');
    } catch (e) {
      print('Erreur lors de la mise à jour des stocks: $e');
      rethrow;
    }
  }

  /// Récupérer les produits en stock pour un magasin spécifique
  Future<List<StockProduitcom2>> getProduitsEnStockByMagasin({
    required String idMagasin,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('produits_stock')
          .where('isActif', isEqualTo: true)
          .where('quantiteEnStock', isGreaterThan: 0)
          .get();

      return snapshot.docs
          .map((doc) => StockProduitcom2.fromMap({
                'idStock': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des produits en stock: $e');
      return [];
    }
  }

  /// Récupérer l'historique des entrées pour un magasin spécifique
  Future<List<EntreeStockcom2>> getHistoriqueEntreesByMagasin({
    required String idMagasin,
    int limit = 50,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      Query query = _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees')
          .orderBy('dateCreation', descending: true)
          .limit(limit);

      if (dateDebut != null) {
        query = query.where('dateEntree',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
      }

      if (dateFin != null) {
        query = query.where('dateEntree',
            isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
      }

      QuerySnapshot snapshot = await query.get();

      return snapshot.docs
          .map((doc) => EntreeStockcom2.fromMap({
                'idEntree': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération de l\'historique: $e');
      return [];
    }
  }

  /// Récupérer tous les produits d'un magasin (avec et sans stock)
  Future<List<StockProduitcom2>> getTousLesProduitsParMagasin({
    required String idMagasin,
    bool seulementActifs = true,
  }) async {
    try {
      Query query = _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('produits_stock');

      if (seulementActifs) {
        query = query.where('isActif', isEqualTo: true);
      }

      QuerySnapshot snapshot = await query.get();

      return snapshot.docs
          .map((doc) => StockProduitcom2.fromMap({
                'idStock': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération de tous les produits: $e');
      return [];
    }
  }

  /// Rechercher des produits dans un magasin
  Future<List<StockProduitcom2>> rechercherProduitsParMagasin({
    required String idMagasin,
    required String motCle,
    bool seulementEnStock = false,
  }) async {
    try {
      Query query = _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('produits_stock')
          .where('isActif', isEqualTo: true);

      if (seulementEnStock) {
        query = query.where('quantiteEnStock', isGreaterThan: 0);
      }

      QuerySnapshot snapshot = await query.get();

      // Filtrer côté client pour la recherche textuelle
      return snapshot.docs
          .map((doc) => StockProduitcom2.fromMap({
                'idStock': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .where((produit) =>
              produit.nomProduit.toLowerCase().contains(motCle.toLowerCase()) ||
              (produit.marque?.toLowerCase().contains(motCle.toLowerCase()) ?? false) ||
              (produit.categorieNom?.toLowerCase().contains(motCle.toLowerCase()) ?? false))
          .toList();
    } catch (e) {
      print('Erreur lors de la recherche de produits: $e');
      return [];
    }
  }

  /// Obtenir les statistiques d'entrées pour un magasin
  Future<Map<String, dynamic>> getStatistiquesEntreesMagasin({
    required String idMagasin,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      Query query = _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees');

      if (dateDebut != null) {
        query = query.where('dateEntree',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
      }

      if (dateFin != null) {
        query = query.where('dateEntree',
            isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
      }

      QuerySnapshot snapshot = await query.get();

      final entrees = snapshot.docs
          .map((doc) => EntreeStockcom2.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      num totalQuantite = 0;
      Map<String, int> typesCount = {};
      Map<String, num> produitsCount = {};
      Map<String, int> fournisseursCount = {};

      for (var entree in entrees) {
        totalQuantite += entree.quantiteTotale;

        // Compter par type
        typesCount[entree.typeEntree] = (typesCount[entree.typeEntree] ?? 0) + 1;

        // Compter par fournisseur
        if (entree.fournisseur != null && entree.fournisseur!.isNotEmpty) {
          fournisseursCount[entree.fournisseur!] = 
              (fournisseursCount[entree.fournisseur!] ?? 0) + 1;
        }

        // Compter par produit
        for (var produit in entree.produits) {
          String nomProduit = produit['nomProduit'];
          produitsCount[nomProduit] = 
              (produitsCount[nomProduit] ?? 0) + produit['quantite'];
        }
      }

      return {
        'idMagasin': idMagasin,
        'nombreEntrees': entrees.length,
        'quantiteTotale': totalQuantite,
        'repartitionParType': typesCount,
        'produitsLesPlusEntres': produitsCount,
        'fournisseursPrincipaux': fournisseursCount,
        'moyenneParEntree': entrees.isNotEmpty ? totalQuantite / entrees.length : 0,
      };
    } catch (e) {
      print('Erreur lors du calcul des statistiques: $e');
      return {'idMagasin': idMagasin};
    }
  }

  /// Modifier une entrée existante (dans les 24h suivant la création)
  Future<Map<String, dynamic>> modifierEntree({
    required String idMagasin,
    required String idEntree,
    required List<Map<String, dynamic>> nouveauxProduits,
    String? nouveauNumeroFacture,
    String? nouveauFournisseur,
    String? nouveauCommentaire,
    String? nouveauTypeEntree,
    String? modifiePar,
    String? motifModification,
  }) async {
    try {
      // Récupérer l'entrée originale
      DocumentSnapshot entreeDoc = await _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees')
          .doc(idEntree)
          .get();

      if (!entreeDoc.exists) {
        return {
          'success': false,
          'message': 'Entrée non trouvée',
        };
      }

      final entreeOriginale = EntreeStockcom2.fromMap(
          entreeDoc.data() as Map<String, dynamic>);

      // Vérifier si la modification est autorisée (moins de 24h)
      final maintenant = DateTime.now();
      final dateCreation = entreeOriginale.dateCreation.toDate();
      final difference = maintenant.difference(dateCreation).inHours;

      if (difference > 24) {
        return {
          'success': false,
          'message': 'Impossible de modifier une entrée de plus de 24h',
        };
      }

      // Calculer les ajustements nécessaires
      Map<String, num> ajustementsStock = {};

      // Annuler les quantités de l'ancienne entrée
      for (var ancienProduit in entreeOriginale.produits) {
        String idProduit = ancienProduit['idProduit'];
        num quantiteAncienne = ancienProduit['quantite'];
        ajustementsStock[idProduit] = 
            (ajustementsStock[idProduit] ?? 0) - quantiteAncienne;
      }

      // Ajouter les quantités de la nouvelle entrée
      for (var nouveauProduit in nouveauxProduits) {
        String idProduit = nouveauProduit['idProduit'];
        num quantiteNouvelle = nouveauProduit['quantite'];
        ajustementsStock[idProduit] = 
            (ajustementsStock[idProduit] ?? 0) + quantiteNouvelle;
      }

      // Mettre à jour les stocks et l'entrée dans une transaction
      await _firestore.runTransaction((transaction) async {
        // Mettre à jour les stocks
        for (var entry in ajustementsStock.entries) {
          String idProduit = entry.key;
          num ajustement = entry.value;

          if (ajustement != 0) {
            final produitRef = _firestore
                .collection('magasins')
                .doc(idMagasin)
                .collection('produits_stock')
                .doc(idProduit);

            DocumentSnapshot produitDoc = await transaction.get(produitRef);
            if (produitDoc.exists) {
              final data = produitDoc.data() as Map<String, dynamic>;
              final quantiteActuelle = data['quantiteEnStock'] ?? 0;
              final nouvelleQuantite = quantiteActuelle + ajustement;

              transaction.update(produitRef, {
                'quantiteEnStock': nouvelleQuantite,
                'statut': nouvelleQuantite > 0 ? 'en_stock' : 'rupture',
                'lastModified': Timestamp.now(),
              });
            }
          }
        }

        // Préparer les nouvelles données
        List<Map<String, dynamic>> nouveauxProduitsArray = [];
        num nouvelleQuantiteTotale = 0;

        for (var produitInfo in nouveauxProduits) {
          final quantite = produitInfo['quantite'];
          nouvelleQuantiteTotale += quantite;

          final produitMap = EntreeStockcom2.creerMapProduit(
            idProduit: produitInfo['idProduit'],
            nomProduit: produitInfo['nomProduit'],
            quantite: quantite,
            unite: produitInfo['unite'] ?? 'Pièce',
            marque: produitInfo['marque'],
            modele: produitInfo['modele'],
            categorieNom: produitInfo['categorieNom'],
            imageUrl: produitInfo['imageUrl'],
            description: produitInfo['description'],
          );

          nouveauxProduitsArray.add(produitMap);
        }

        // Mettre à jour l'entrée
        final entreeRef = _firestore
            .collection('magasins')
            .doc(idMagasin)
            .collection('entrees')
            .doc(idEntree);

        transaction.update(entreeRef, {
          'produits': nouveauxProduitsArray,
          'nombreProduits': nouveauxProduitsArray.length,
          'quantiteTotale': nouvelleQuantiteTotale,
          'numeroFacture': nouveauNumeroFacture ?? entreeOriginale.numeroFacture,
          'fournisseur': nouveauFournisseur ?? entreeOriginale.fournisseur,
          'commentaire': nouveauCommentaire ?? entreeOriginale.commentaire,
          'typeEntree': nouveauTypeEntree ?? entreeOriginale.typeEntree,
          'lastModified': Timestamp.now(),
          'modifiePar': modifiePar,
          'motifModification': motifModification,
        });
      });

      return {
        'success': true,
        'message': 'Entrée modifiée avec succès',
        'ajustementsStock': ajustementsStock,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de la modification: $e',
      };
    }
  }

  /// Annuler une entrée (remettre les stocks à leur état antérieur)
  Future<Map<String, dynamic>> annulerEntree({
    required String idMagasin,
    required String idEntree,
    required String motifAnnulation,
    String? annulePar,
  }) async {
    try {
      // Récupérer l'entrée
      DocumentSnapshot entreeDoc = await _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees')
          .doc(idEntree)
          .get();

      if (!entreeDoc.exists) {
        return {
          'success': false,
          'message': 'Entrée non trouvée',
        };
      }

      final entree = EntreeStockcom2.fromMap(
          entreeDoc.data() as Map<String, dynamic>);

      // Retirer les quantités ajoutées lors de l'entrée
      final batch = _firestore.batch();

      for (var produitMap in entree.produits) {
        final produitRef = _firestore
            .collection('magasins')
            .doc(idMagasin)
            .collection('produits_stock')
            .doc(produitMap['idProduit']);

        // Récupérer la quantité actuelle
        DocumentSnapshot produitDoc = await produitRef.get();
        if (produitDoc.exists) {
          final data = produitDoc.data() as Map<String, dynamic>;
          final quantiteActuelle = data['quantiteEnStock'] ?? 0;
          final nouvelleQuantite = quantiteActuelle - produitMap['quantite'];

          batch.update(produitRef, {
            'quantiteEnStock': nouvelleQuantite < 0 ? 0 : nouvelleQuantite,
            'statut': nouvelleQuantite <= 0 ? 'rupture' : 'en_stock',
            'lastModified': Timestamp.now(),
            'lastAnnulationEntree': Timestamp.now(),
            'lastAnnulationCode': entree.codeEntree,
          });
        }
      }

      // Marquer l'entrée comme annulée
      batch.update(entreeDoc.reference, {
        'isValide': false,
        'annuleLe': Timestamp.now(),
        'motifAnnulation': motifAnnulation,
        'annulePar': annulePar,
      });

      await batch.commit();

      return {
        'success': true,
        'message': 'Entrée annulée avec succès',
        'codeEntree': entree.codeEntree,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de l\'annulation: $e',
      };
    }
  }

  /// Dupliquer une entrée (créer une nouvelle entrée basée sur une existante)
  Future<Map<String, dynamic>> dupliquerEntree({
    required String idMagasin,
    required String idEntreeSource,
    String? nouveauFournisseur,
    String? nouveauCommentaire,
    String? saisiePar,
    String? saisieParId,
  }) async {
    try {
      // Récupérer l'entrée source
      DocumentSnapshot entreeDoc = await _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees')
          .doc(idEntreeSource)
          .get();

      if (!entreeDoc.exists) {
        return {
          'success': false,
          'message': 'Entrée source non trouvée',
        };
      }

      final entreeSource = EntreeStockcom2.fromMap(
          entreeDoc.data() as Map<String, dynamic>);

      // Préparer les produits pour la nouvelle entrée
      List<Map<String, dynamic>> produitsAjouter = [];

      for (var produit in entreeSource.produits) {
        produitsAjouter.add({
          'idProduit': produit['idProduit'],
          'nomProduit': produit['nomProduit'],
          'quantite': produit['quantite'],
          'unite': produit['unite'],
          'marque': produit['marque'],
          'modele': produit['modele'],
          'categorieNom': produit['categorieNom'],
          'imageUrl': produit['imageUrl'],
          'description': produit['description'],
        });
      }

      // Créer la nouvelle entrée
      return await creerEntreeStock(
        idMagasin: idMagasin,
        nomMagasin: entreeSource.nomMagasin,
        produitsAjouter: produitsAjouter,
        numeroFacture: null, // Pas de numéro de facture pour la duplication
        fournisseur: nouveauFournisseur ?? entreeSource.fournisseur,
        commentaire: nouveauCommentaire ?? 'Copie de ${entreeSource.codeEntree}',
        saisiePar: saisiePar,
        saisieParId: saisieParId,
        typeEntree: entreeSource.typeEntree,
      );
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de la duplication: $e',
      };
    }
  }

  /// Obtenir le détail d'une entrée
  Future<EntreeStockcom2?> getDetailEntree({
    required String idMagasin,
    required String idEntree,
  }) async {
    try {
      DocumentSnapshot entreeDoc = await _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees')
          .doc(idEntree)
          .get();

      if (entreeDoc.exists) {
        return EntreeStockcom2.fromMap({
          'idEntree': entreeDoc.id,
          ...entreeDoc.data() as Map<String, dynamic>,
        });
      }
      return null;
    } catch (e) {
      print('Erreur lors de la récupération du détail: $e');
      return null;
    }
  }

  /// Obtenir les entrées récentes pour un magasin
  Future<List<EntreeStockcom2>> getEntreesRecentes({
    required String idMagasin,
    int limit = 10,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('magasins')
          .doc(idMagasin)
          .collection('entrees')
          .orderBy('dateCreation', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => EntreeStockcom2.fromMap({
                'idEntree': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération des entrées récentes: $e');
      return [];
    }
  }
}