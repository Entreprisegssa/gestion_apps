import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';

/// Service spécialisé pour la gestion des entrées de produits Yedie avec segmentation par magasin
class ServiceEntreeProduitsEntrepriseYedie {
  static final ServiceEntreeProduitsEntrepriseYedie _instance =
      ServiceEntreeProduitsEntrepriseYedie._internal();
  factory ServiceEntreeProduitsEntrepriseYedie() => _instance;
  ServiceEntreeProduitsEntrepriseYedie._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Créer une entrée en stock avec segmentation par magasin
  Future<Map<String, dynamic>> creerEntreeStock({
    required String idEntreprise,
    required String nomEntreprise,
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
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('entrees')
          .doc()
          .id;

      final codeEntree = EntreeStockYedie.genererCodeEntree();

      // 2. Préparer les données des produits avec les informations complètes
      List<Map<String, dynamic>> produitsArray = [];
      num quantiteTotale = 0;

      for (var produitInfo in produitsAjouter) {
        final quantite = produitInfo['quantite'];
        quantiteTotale += quantite;

        // Obtenir la quantité actuelle en stock pour ce magasin spécifique
        final quantiteAvant = await _getQuantiteActuelleStockMagasin(
          idEntreprise: idEntreprise,
          idMagasin: idMagasin,
          idProduit: produitInfo['idProduit'],
        );

        final produitMap = EntreeStockYedie.creerMapProduit(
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

      // 3. Créer l'objet EntreeStockYedie avec les données du magasin
      final entreeStock = EntreeStockYedie(
        idEntree: entreeId,
        codeEntree: codeEntree,
        idEntreprise: idEntreprise,
        nomEntreprise: nomEntreprise,
        idMagasin: idMagasin,           // NOUVEAU
        nomMagasin: nomMagasin,         // NOUVEAU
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

  /// Obtenir la quantité actuelle en stock pour un magasin spécifique
  Future<num> _getQuantiteActuelleStockMagasin({
    required String idEntreprise,
    required String idMagasin,
    required String idProduit,
  }) async {
    try {
      final stockDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('produits_stock_$idMagasin')  // Collection spécifique au magasin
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
  Future<void> _enregistrerEntreeConsolidee(EntreeStockYedie entree) async {
    try {
      final docRef = _firestore
          .collection('entreprises_yedie')
          .doc(entree.idEntreprise)
          .collection('entrees')
          .doc(entree.idEntree);

      await docRef.set(entree.toMap());
      print('Entrée consolidée enregistrée avec succès. Code: ${entree.codeEntree}');
    } catch (e) {
      print('Erreur lors de l\'enregistrement de l\'entrée: $e');
      rethrow;
    }
  }

  /// Mettre à jour les stocks dans la collection spécifique du magasin
  Future<void> _mettreAJourStocksMagasin(EntreeStockYedie entree) async {
    try {
      final batch = _firestore.batch();
      final collectionStock = entree.collectionStockMagasin; // 'produits_stock_MAG001'

      for (var produitMap in entree.produits) {
        final produitRef = _firestore
            .collection('entreprises_yedie')
            .doc(entree.idEntreprise)
            .collection(collectionStock)  // Collection spécifique au magasin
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
            'lastModified': Timestamp.now(),
            'lastEntreeDate': Timestamp.now(),
            'lastEntreeCode': entree.codeEntree,
            'lastEntreeMagasin': entree.nomMagasin,  // NOUVEAU
          });
        } else {
          // Créer un nouveau document stock pour ce produit dans ce magasin
          final stockProduit = {
            'idStock': produitMap['idProduit'],
            'idProduit': produitMap['idProduit'],
            'nomProduit': produitMap['nomProduit'],
            'imageUrl': produitMap['imageUrl'],
            'idEntreprise': entree.idEntreprise,
            'nomEntreprise': entree.nomEntreprise,
            'idMagasin': entree.idMagasin,          // NOUVEAU
            'nomMagasin': entree.nomMagasin,        // NOUVEAU
            'quantiteEnStock': produitMap['quantite'],
            'unite': produitMap['unite'],
            'marque': produitMap['marque'],
            'modele': produitMap['modele'],
            'categorieNom': produitMap['categorieNom'],
            'isActif': true,
            'statut': 'en_stock',
            'dateCreation': Timestamp.now(),
            'lastEntreeCode': entree.codeEntree,
            'lastEntreeMagasin': entree.nomMagasin,  // NOUVEAU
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
  Future<List<StockProduitYedie>> getProduitsEnStockByMagasin({
    required String idEntreprise,
    required String idMagasin,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('produits_stock_$idMagasin')  // Collection spécifique
          .where('isActif', isEqualTo: true)
          .where('quantiteEnStock', isGreaterThan: 0)
          .get();

      return snapshot.docs
          .map((doc) => StockProduitYedie.fromMap({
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
  Future<List<EntreeStockYedie>> getHistoriqueEntreesByMagasin({
    required String idEntreprise,
    required String idMagasin,
    int limit = 50,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      Query query = _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('entrees')
          .where('idMagasin', isEqualTo: idMagasin)  // Filtrer par magasin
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
          .map((doc) => EntreeStockYedie.fromMap({
                'idEntree': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();
    } catch (e) {
      print('Erreur lors de la récupération de l\'historique: $e');
      return [];
    }
  }

  /// Récupérer les stocks consolidés de tous les magasins pour une entreprise
  Future<Map<String, List<StockProduitYedie>>> getStocksConsolides({
    required String idEntreprise,
    List<String>? magasinsIds,
  }) async {
    Map<String, List<StockProduitYedie>> stocksParMagasin = {};
    
    try {
      // Si aucune liste de magasins fournie, récupérer tous les magasins
      if (magasinsIds == null) {
        // Logique pour récupérer tous les magasins de l'entreprise
        // À implémenter selon votre structure de données
      }
      
      for (String idMagasin in magasinsIds ?? []) {
        final stocks = await getProduitsEnStockByMagasin(
          idEntreprise: idEntreprise,
          idMagasin: idMagasin,
        );
        stocksParMagasin[idMagasin] = stocks;
      }
      
      return stocksParMagasin;
    } catch (e) {
      print('Erreur lors de la récupération des stocks consolidés: $e');
      return {};
    }
  }
}