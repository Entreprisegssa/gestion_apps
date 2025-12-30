import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'dart:math';

import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';


/// Modèle pour les sorties consolidées de produits Yedie avec segmentation par magasin
class SortieStockYedie {
  final String idSortie;
  final String codeSortie; // Code de 4 caractères
  final String idEntreprise;
  final String nomEntreprise;

  // NOUVEAUX CHAMPS pour traçabilité magasin
  final String idMagasin;
  final String nomMagasin;

  final String? numeroCommande;
  final String? destinataire;
  final String? commentaire;
  final Timestamp dateSortie;
  final String? saisiePar;
  final String? saisieParId;
  final List<Map<String, dynamic>> produits; // Array des produits
  final int nombreProduits;
  final num quantiteTotale;
  final num? montantTotal; // Montant total de la sortie
  final Timestamp dateCreation;
  final String typeSortie; // 'vente', 'transfert', 'perte', 'retour'
  final String? motifSortie;
  final bool isValide;

  SortieStockYedie({
    required this.idSortie,
    required this.codeSortie,
    required this.idEntreprise,
    required this.nomEntreprise,
    required this.idMagasin, // NOUVEAU
    required this.nomMagasin, // NOUVEAU
    this.numeroCommande,
    this.destinataire,
    this.commentaire,
    required this.dateSortie,
    this.saisiePar,
    this.saisieParId,
    required this.produits,
    required this.nombreProduits,
    required this.quantiteTotale,
    this.montantTotal,
    required this.dateCreation,
    this.typeSortie = 'Yédié',
    this.motifSortie,
    this.isValide = true,
  });

  // Méthode pour obtenir le nom de la collection de stock spécifique au magasin
  String get collectionStockMagasin => 'produits_stock_$idMagasin';

  /// Génère un code de 4 caractères aléatoire
  static String genererCodeSortie() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random random = Random();
    return String.fromCharCodes(Iterable.generate(
        4, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
  }

  /// Crée une Map pour un produit de la sortie
  static Map<String, dynamic> creerMapProduit({
    required String idProduit,
    required String nomProduit,
    required num quantite,
    required String unite,
    num? prixUnitaire,
    String? marque,
    String? modele,
    String? categorieNom,
    String? imageUrl,
    num quantiteAvant = 0,
    num? quantiteApres,
  }) {
    final prixTotal = (prixUnitaire ?? 0) * quantite;

    return {
      'idProduit': idProduit,
      'nomProduit': nomProduit,
      'quantite': quantite,
      'unite': unite,
      'prixUnitaire': prixUnitaire,
      'prixTotal': prixTotal,
      'marque': marque,
      'modele': modele,
      'categorieNom': categorieNom,
      'imageUrl': imageUrl,
      'quantiteAvant': quantiteAvant,
      'quantiteApres': quantiteApres ?? (quantiteAvant - quantite),
      'dateSortie': Timestamp.now(),
    };
  }

  factory SortieStockYedie.fromMap(Map<String, dynamic> map) {
    return SortieStockYedie(
      idSortie: map['idSortie'] ?? '',
      codeSortie: map['codeSortie'] ?? '',
      idEntreprise: map['idEntreprise'] ?? '',
      nomEntreprise: map['nomEntreprise'] ?? '',
      idMagasin: map['idMagasin'] ?? '', // NOUVEAU
      nomMagasin: map['nomMagasin'] ?? '', // NOUVEAU
      numeroCommande: map['numeroCommande'],
      destinataire: map['destinataire'],
      commentaire: map['commentaire'],
      dateSortie: map['dateSortie'] ?? Timestamp.now(),
      saisiePar: map['saisiePar'],
      saisieParId: map['saisieParId'],
      produits: List<Map<String, dynamic>>.from(map['produits'] ?? []),
      nombreProduits: map['nombreProduits'] ?? 0,
      quantiteTotale: map['quantiteTotale'] ?? 0,
      montantTotal: map['montantTotal'],
      dateCreation: map['dateCreation'] ?? Timestamp.now(),
      typeSortie: map['typeSortie'] ?? 'vente',
      motifSortie: map['motifSortie'],
      isValide: map['isValide'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idSortie': idSortie,
      'codeSortie': codeSortie,
      'idEntreprise': idEntreprise,
      'nomEntreprise': nomEntreprise,
      'idMagasin': idMagasin, // NOUVEAU
      'nomMagasin': nomMagasin, // NOUVEAU
      'numeroCommande': numeroCommande,
      'destinataire': destinataire,
      'commentaire': commentaire,
      'dateSortie': dateSortie,
      'saisiePar': saisiePar,
      'saisieParId': saisieParId,
      'produits': produits,
      'nombreProduits': nombreProduits,
      'quantiteTotale': quantiteTotale,
      'montantTotal': montantTotal,
      'dateCreation': dateCreation,
      'typeSortie': typeSortie,
      'motifSortie': motifSortie,
      'isValide': isValide,
    };
  }

  /// Calcule le montant total de la sortie
  num calculerMontantTotal() {
    return produits.fold(
        0, (total, produit) => total + (produit['prixTotal'] ?? 0));
  }

  /// Retourne la liste des noms de produits
  List<String> get nomsProduits {
    return produits.map((p) => p['nomProduit'] as String).toList();
  }

  /// Retourne un produit spécifique par son ID
  Map<String, dynamic>? getProduitById(String idProduit) {
    try {
      return produits.firstWhere((p) => p['idProduit'] == idProduit);
    } catch (e) {
      return null;
    }
  }
}

/// Service spécialisé pour la gestion des sorties de produits avec segmentation par magasin
class ServiceSortieProduitsYedie {
  static final ServiceSortieProduitsYedie _instance =
      ServiceSortieProduitsYedie._internal();
  factory ServiceSortieProduitsYedie() => _instance;
  ServiceSortieProduitsYedie._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Récupère tous les produits en stock pour un magasin spécifique
  Future<List<StockProduitYedie>> getProduitsEnStockByMagasin({
    required String idEntreprise,
    required String idMagasin,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(
              'produits_stock_$idMagasin') // Collection spécifique au magasin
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
      print(
          'Erreur lors de la récupération des produits en stock pour magasin $idMagasin: $e');
      return [];
    }
  }

  /// Vérifie la disponibilité d'un produit en stock dans un magasin spécifique
  Future<Map<String, dynamic>> verifierDisponibiliteProduitMagasin({
    required String idEntreprise,
    required String idMagasin,
    required String idProduit,
    required num quantiteDemandee,
  }) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(
              'produits_stock_$idMagasin') // Collection spécifique au magasin
          .doc(idProduit)
          .get();

      if (!doc.exists) {
        return {
          'disponible': false,
          'raison': 'Produit non trouvé dans le stock du magasin $idMagasin',
          'quantiteDisponible': 0,
        };
      }

      final data = doc.data() as Map<String, dynamic>;
      final quantiteEnStock = data['quantiteEnStock'] ?? 0;

      if (quantiteEnStock < quantiteDemandee) {
        return {
          'disponible': false,
          'raison': 'Stock insuffisant dans le magasin $idMagasin',
          'quantiteDisponible': quantiteEnStock,
          'quantiteDemandee': quantiteDemandee,
          'magasin': data['nomMagasin'] ?? idMagasin,
        };
      }

      return {
        'disponible': true,
        'quantiteDisponible': quantiteEnStock,
        'magasin': data['nomMagasin'] ?? idMagasin,
        'produit': StockProduitYedie.fromMap({
          'idStock': doc.id,
          ...data,
        }),
      };
    } catch (e) {
      return {
        'disponible': false,
        'raison': 'Erreur lors de la vérification pour magasin $idMagasin: $e',
        'quantiteDisponible': 0,
      };
    }
  }

  /// Vérifie la disponibilité pour plusieurs produits dans un magasin spécifique
  Future<Map<String, dynamic>> verifierDisponibiliteMultipleMagasin({
    required String idEntreprise,
    required String idMagasin,
    required List<Map<String, dynamic>> produitsAVerifier,
  }) async {
    List<Map<String, dynamic>> produitsDisponibles = [];
    List<Map<String, dynamic>> produitsIndisponibles = [];
    bool toutDisponible = true;

    for (var produitInfo in produitsAVerifier) {
      final verification = await verifierDisponibiliteProduitMagasin(
        idEntreprise: idEntreprise,
        idMagasin: idMagasin,
        idProduit: produitInfo['idProduit'],
        quantiteDemandee: produitInfo['quantite'],
      );

      if (verification['disponible']) {
        produitsDisponibles.add({
          ...produitInfo,
          'stockInfo': verification,
        });
      } else {
        produitsIndisponibles.add({
          ...produitInfo,
          'raison': verification['raison'],
          'quantiteDisponible': verification['quantiteDisponible'],
          'magasin': verification['magasin'],
        });
        toutDisponible = false;
      }
    }

    return {
      'toutDisponible': toutDisponible,
      'produitsDisponibles': produitsDisponibles,
      'produitsIndisponibles': produitsIndisponibles,
      'magasin': idMagasin,
    };
  }

  /// Recherche des produits en stock par nom dans un magasin spécifique
  Future<List<StockProduitYedie>> rechercherProduitsEnStockMagasin({
    required String idEntreprise,
    required String idMagasin,
    required String motCle,
  }) async {
    try {
      // Recherche par nom de produit (contient le mot-clé)
      QuerySnapshot snapshot = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(
              'produits_stock_$idMagasin') // Collection spécifique au magasin
          .where('isActif', isEqualTo: true)
          .where('quantiteEnStock', isGreaterThan: 0)
          .get();

      // Filtrer côté client pour la recherche textuelle
      return snapshot.docs
          .map((doc) => StockProduitYedie.fromMap({
                'idStock': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .where((produit) =>
              produit.nomProduit.toLowerCase().contains(motCle.toLowerCase()) ||
              (produit.marque?.toLowerCase().contains(motCle.toLowerCase()) ??
                  false) ||
              (produit.categorieNom
                      ?.toLowerCase()
                      .contains(motCle.toLowerCase()) ??
                  false))
          .toList();
    } catch (e) {
      print('Erreur lors de la recherche dans magasin $idMagasin: $e');
      return [];
    }
  }

  /// Obtient la quantité actuelle en stock pour un produit dans un magasin spécifique
  Future<num> _getQuantiteActuelleStockMagasin({
    required String idEntreprise,
    required String idMagasin,
    required String idProduit,
  }) async {
    try {
      final stockDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(
              'produits_stock_$idMagasin') // Collection spécifique au magasin
          .doc(idProduit)
          .get();

      if (stockDoc.exists) {
        final data = stockDoc.data() as Map<String, dynamic>;
        return data['quantiteEnStock'] ?? 0;
      }
      return 0;
    } catch (e) {
      print(
          'Erreur lors de la récupération de la quantité pour magasin $idMagasin: $e');
      return 0;
    }
  }

  /// Récupère l'historique des sorties pour un magasin spécifique
  Future<List<SortieStockYedie>> getHistoriqueSortiesByMagasin({
    required String
        idEntreprise, // ⚠️ Gardé pour compatibilité mais peut être vide
    required String idMagasin,
    int limit = 50,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    List<SortieStockYedie> toutesLesSorties = [];

    try {
      // 🔄 SI idEntreprise est fourni et non vide, utiliser l'ancienne logique
      if (idEntreprise.isNotEmpty) {
        print('🔍 Recherche avec entrepriseId spécifique: $idEntreprise');

        Query query = _firestore
            .collection('entreprises_yedie')
            .doc(idEntreprise)
            .collection('sorties')
            .where('idMagasin', isEqualTo: idMagasin)
            .orderBy('dateCreation', descending: true)
            .limit(limit);

        if (dateDebut != null) {
          query = query.where('dateSortie',
              isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
        }

        if (dateFin != null) {
          query = query.where('dateSortie',
              isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
        }

        QuerySnapshot snapshot = await query.get();

        return snapshot.docs
            .map((doc) => SortieStockYedie.fromMap({
                  'idSortie': doc.id,
                  ...doc.data() as Map<String, dynamic>,
                }))
            .toList();
      }

      // 🆕 SINON, recherche globale dans toutes les entreprises
      print('🔍 Recherche globale des sorties pour le magasin: $idMagasin');

      // Récupérer toutes les entreprises actives
      QuerySnapshot entreprisesSnapshot = await _firestore
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      print('🏢 ${entreprisesSnapshot.docs.length} entreprise(s) trouvée(s)');

      // Pour chaque entreprise, chercher les sorties du magasin
      for (QueryDocumentSnapshot entrepriseDoc in entreprisesSnapshot.docs) {
        String currentEntrepriseId = entrepriseDoc.id;
        String nomEntreprise =
            (entrepriseDoc.data() as Map<String, dynamic>)['nomEntreprise'] ??
                'Entreprise $currentEntrepriseId';

        try {
          // Construire la requête pour cette entreprise
          Query query = _firestore
              .collection('entreprises_yedie')
              .doc(currentEntrepriseId)
              .collection('sorties')
              .where('idMagasin', isEqualTo: idMagasin)
              .orderBy('dateCreation', descending: true);

          // Appliquer les filtres de date si fournis
          if (dateDebut != null) {
            query = query.where('dateSortie',
                isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
          }

          if (dateFin != null) {
            query = query.where('dateSortie',
                isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
          }

          // Exécuter la requête pour cette entreprise
          QuerySnapshot sortiesSnapshot = await query.get();

          if (sortiesSnapshot.docs.isNotEmpty) {
            print(
                '📦 ${sortiesSnapshot.docs.length} sortie(s) trouvée(s) dans $nomEntreprise');

            // Convertir et ajouter à la liste globale
            for (QueryDocumentSnapshot sortieDoc in sortiesSnapshot.docs) {
              final sortie = SortieStockYedie.fromMap({
                'idSortie': sortieDoc.id,
                ...sortieDoc.data() as Map<String, dynamic>,
              });
              toutesLesSorties.add(sortie);
            }
          }
        } catch (e) {
          print(
              '⚠️ Erreur lors de la recherche dans entreprise $nomEntreprise ($currentEntrepriseId): $e');
          // Continuer avec les autres entreprises même si une échoue
        }
      }

      // Trier toutes les sorties par date de création (le plus récent en premier)
      toutesLesSorties.sort((a, b) => b.dateCreation.compareTo(a.dateCreation));

      // Limiter le nombre de résultats
      if (toutesLesSorties.length > limit) {
        toutesLesSorties = toutesLesSorties.take(limit).toList();
      }

      print(
          '✅ Total: ${toutesLesSorties.length} sortie(s) trouvée(s) pour le magasin $idMagasin');
      return toutesLesSorties;
    } catch (e) {
      print(
          '❌ Erreur lors de la récupération de l\'historique pour magasin $idMagasin: $e');
      return [];
    }
  }

  /// Récupère les stocks consolidés de tous les magasins pour une entreprise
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
        print('⚠️ Liste des magasins non fournie pour les stocks consolidés');
        return {};
      }

      for (String idMagasin in magasinsIds) {
        final stocks = await getProduitsEnStockByMagasin(
          idEntreprise: idEntreprise,
          idMagasin: idMagasin,
        );
        stocksParMagasin[idMagasin] = stocks;
        print(
            '📦 ${stocks.length} produit(s) en stock pour magasin $idMagasin');
      }

      return stocksParMagasin;
    } catch (e) {
      print('Erreur lors de la récupération des stocks consolidés: $e');
      return {};
    }
  }

  /// Crée une sortie de stock consolidée pour un magasin spécifique
  Future<Map<String, dynamic>> creerSortieStock({
    required String idEntreprise,
    required String nomEntreprise,
    required String idMagasin,
    required String nomMagasin,
    required List<Map<String, dynamic>> produitsARetirer,
    String? numeroCommande,
    String? destinataire,
    String? commentaire,
    String? saisiePar,
    String? saisieParId,
    String typeSortie = 'vente',
    String? motifSortie,
  }) async {
    try {
      // 1. Vérifier la disponibilité de tous les produits dans ce magasin
      final verification = await verifierDisponibiliteMultipleMagasin(
        idEntreprise: idEntreprise,
        idMagasin: idMagasin,
        produitsAVerifier: produitsARetirer,
      );

      if (!verification['toutDisponible']) {
        return {
          'success': false,
          'message':
              'Stock insuffisant pour certains produits dans le magasin $nomMagasin',
          'details': verification,
        };
      }

      // 2. Générer l'ID et le code de sortie
      final sortieId = _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('sorties')
          .doc()
          .id;

      final codeSortie = SortieStockYedie.genererCodeSortie();

      // 3. Préparer les données des produits avec les informations complètes
      List<Map<String, dynamic>> produitsArray = [];
      num quantiteTotale = 0;
      num montantTotal = 0;

      for (var produitInfo in verification['produitsDisponibles']) {
        final stockInfo =
            produitInfo['stockInfo']['produit'] as StockProduitYedie;
        final quantite = produitInfo['quantite'];
        final prixUnitaire = produitInfo['prixUnitaire'] ?? 0;

        quantiteTotale += quantite;
        montantTotal += (prixUnitaire * quantite);

        final produitMap = SortieStockYedie.creerMapProduit(
          idProduit: stockInfo.idProduit,
          nomProduit: stockInfo.nomProduit,
          quantite: quantite,
          unite: stockInfo.unite,
          prixUnitaire: prixUnitaire,
          marque: stockInfo.marque,
          modele: stockInfo.modele,
          categorieNom: stockInfo.categorieNom,
          imageUrl: stockInfo.imageUrl,
          quantiteAvant: stockInfo.quantiteEnStock,
          quantiteApres: stockInfo.quantiteEnStock - quantite,
        );

        produitsArray.add(produitMap);
      }

      // 4. Créer l'objet SortieStockYedie avec les données du magasin
      final sortieStock = SortieStockYedie(
        idSortie: sortieId,
        codeSortie: codeSortie,
        idEntreprise: idEntreprise,
        nomEntreprise: nomEntreprise,
        idMagasin: idMagasin, // NOUVEAU
        nomMagasin: nomMagasin, // NOUVEAU
        numeroCommande: numeroCommande,
        destinataire: destinataire,
        commentaire: commentaire,
        dateSortie: Timestamp.now(),
        saisiePar: saisiePar,
        saisieParId: saisieParId,
        produits: produitsArray,
        nombreProduits: produitsArray.length,
        quantiteTotale: quantiteTotale,
        montantTotal: montantTotal,
        dateCreation: Timestamp.now(),
        typeSortie: typeSortie,
        motifSortie: motifSortie,
      );

      // 5. Enregistrer la sortie et mettre à jour les stocks du magasin
      await _enregistrerSortieConsolidee(sortieStock);
      await _mettreAJourStocksMagasinApresSortie(sortieStock);

      return {
        'success': true,
        'message': 'Sortie créée avec succès pour le magasin $nomMagasin',
        'sortie': sortieStock,
        'codeSortie': codeSortie,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de la création de la sortie: $e',
      };
    }
  }

  /// Enregistre la sortie consolidée
  Future<void> _enregistrerSortieConsolidee(SortieStockYedie sortie) async {
    try {
      final docRef = _firestore
          .collection('entreprises_yedie')
          .doc(sortie.idEntreprise)
          .collection('sorties')
          .doc(sortie.idSortie);

      await docRef.set(sortie.toMap());
      print(
          'Sortie consolidée enregistrée avec succès. Code: ${sortie.codeSortie} - Magasin: ${sortie.nomMagasin}');
    } catch (e) {
      print('Erreur lors de l\'enregistrement de la sortie: $e');
      rethrow;
    }
  }

  /// Met à jour les stocks dans la collection spécifique du magasin après sortie
  Future<void> _mettreAJourStocksMagasinApresSortie(
      SortieStockYedie sortie) async {
    try {
      final batch = _firestore.batch();
      final collectionStock =
          sortie.collectionStockMagasin; // 'produits_stock_MAG001'

      for (var produitMap in sortie.produits) {
        final produitRef = _firestore
            .collection('entreprises_yedie')
            .doc(sortie.idEntreprise)
            .collection(collectionStock) // Collection spécifique au magasin
            .doc(produitMap['idProduit']);

        final nouvelleQuantite = produitMap['quantiteApres'];

        // Déterminer le nouveau statut
        String nouveauStatut = 'en_stock';
        if (nouvelleQuantite <= 0) {
          nouveauStatut = 'rupture';
        }

        batch.update(produitRef, {
          'quantiteEnStock': nouvelleQuantite,
          'statut': nouveauStatut,
          'lastModified': Timestamp.now(),
          'lastSortieDate': Timestamp.now(),
          'lastSortieCode': sortie.codeSortie,
          'lastSortieMagasin': sortie.nomMagasin, // NOUVEAU
        });
      }

      await batch.commit();
      print(
          'Stocks mis à jour après sortie pour le magasin ${sortie.nomMagasin}');
    } catch (e) {
      print('Erreur lors de la mise à jour des stocks: $e');
      rethrow;
    }
  }

  /// Annule une sortie (remet les quantités en stock du magasin)
  Future<Map<String, dynamic>> annulerSortieMagasin({
    required String idEntreprise,
    required String idSortie,
    required String motifAnnulation,
    String? annulePar,
  }) async {
    try {
      // Récupérer la sortie
      DocumentSnapshot sortieDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('sorties')
          .doc(idSortie)
          .get();

      if (!sortieDoc.exists) {
        return {
          'success': false,
          'message': 'Sortie non trouvée',
        };
      }

      final sortie =
          SortieStockYedie.fromMap(sortieDoc.data() as Map<String, dynamic>);

      // Remettre les quantités en stock dans le magasin spécifique
      final batch = _firestore.batch();
      final collectionStock = sortie.collectionStockMagasin;

      for (var produitMap in sortie.produits) {
        final produitRef = _firestore
            .collection('entreprises_yedie')
            .doc(idEntreprise)
            .collection(collectionStock) // Collection spécifique au magasin
            .doc(produitMap['idProduit']);

        // Récupérer la quantité actuelle
        DocumentSnapshot produitDoc = await produitRef.get();
        if (produitDoc.exists) {
          final data = produitDoc.data() as Map<String, dynamic>;
          final quantiteActuelle = data['quantiteEnStock'] ?? 0;
          final nouvelleQuantite = quantiteActuelle + produitMap['quantite'];

          batch.update(produitRef, {
            'quantiteEnStock': nouvelleQuantite,
            'statut': nouvelleQuantite > 0 ? 'en_stock' : 'rupture',
            'lastModified': Timestamp.now(),
            'lastAnnulationSortie': Timestamp.now(),
            'lastAnnulationCode': sortie.codeSortie,
          });
        }
      }

      // Marquer la sortie comme annulée
      batch.update(sortieDoc.reference, {
        'isValide': false,
        'annuleLe': Timestamp.now(),
        'motifAnnulation': motifAnnulation,
        'annulePar': annulePar,
      });

      await batch.commit();

      return {
        'success': true,
        'message':
            'Sortie annulée avec succès pour le magasin ${sortie.nomMagasin}',
        'codeSortie': sortie.codeSortie,
        'magasin': sortie.nomMagasin,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de l\'annulation: $e',
      };
    }
  }

  /// Obtient les statistiques de sortie pour un magasin spécifique
  Future<Map<String, dynamic>> getStatistiquesSortiesMagasin({
    required String idEntreprise,
    required String idMagasin,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      Query query = _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('sorties')
          .where('idMagasin', isEqualTo: idMagasin); // Filtrer par magasin

      if (dateDebut != null) {
        query = query.where('dateSortie',
            isGreaterThanOrEqualTo: Timestamp.fromDate(dateDebut));
      }

      if (dateFin != null) {
        query = query.where('dateSortie',
            isLessThanOrEqualTo: Timestamp.fromDate(dateFin));
      }

      QuerySnapshot snapshot = await query.get();

      final sorties = snapshot.docs
          .map((doc) =>
              SortieStockYedie.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      num totalQuantite = 0;
      num totalMontant = 0;
      Map<String, int> typesCount = {};
      Map<String, num> produitsCount = {};

      for (var sortie in sorties) {
        totalQuantite += sortie.quantiteTotale;
        totalMontant += sortie.montantTotal ?? 0;

        // Compter par type
        typesCount[sortie.typeSortie] =
            (typesCount[sortie.typeSortie] ?? 0) + 1;

        // Compter par produit
        for (var produit in sortie.produits) {
          String nomProduit = produit['nomProduit'];
          produitsCount[nomProduit] =
              (produitsCount[nomProduit] ?? 0) + produit['quantite'];
        }
      }

      return {
        'idMagasin': idMagasin,
        'nombreSorties': sorties.length,
        'quantiteTotale': totalQuantite,
        'montantTotal': totalMontant,
        'repartitionParType': typesCount,
        'produitsLesPlusSortis': produitsCount,
        'moyenneParSortie':
            sorties.isNotEmpty ? totalMontant / sorties.length : 0,
      };
    } catch (e) {
      print(
          'Erreur lors du calcul des statistiques pour magasin $idMagasin: $e');
      return {'idMagasin': idMagasin};
    }
  }

  /// Modifie une sortie de stock existante avec gestion par magasin
  /// Restaure les anciens stocks et applique les nouveaux dans le magasin spécifique
  /// 🔧 MÉTHODE CORRIGÉE: modifierSortieMagasin - Version sécurisée
  Future<Map<String, dynamic>> modifierSortieMagasin({
    required String idEntreprise,
    required String idSortie,
    required List<Map<String, dynamic>> nouveauxProduits,
    String? nouveauNumeroCommande,
    String? nouveauDestinataire,
    String? nouveauCommentaire,
    String? nouveauTypeSortie,
    String? nouveauMotifSortie,
    String? modifiePar,
    String? motifModification,
  }) async {
    print('🔧 Début modifierSortieMagasin - ID: $idSortie');

    try {
      // 🔧 CORRECTION 1: Validation des paramètres d'entrée
      if (idEntreprise.isEmpty) {
        return {
          'success': false,
          'message': 'ID entreprise manquant',
        };
      }

      if (idSortie.isEmpty) {
        return {
          'success': false,
          'message': 'ID sortie manquant',
        };
      }

      if (nouveauxProduits.isEmpty) {
        return {
          'success': false,
          'message': 'Liste de produits vide',
        };
      }

      print('✅ Validation des paramètres OK');

      // 🔧 CORRECTION 2: Récupération sécurisée de la sortie originale
      DocumentSnapshot sortieDoc;
      try {
        sortieDoc = await _firestore
            .collection('entreprises_yedie')
            .doc(idEntreprise)
            .collection('sorties')
            .doc(idSortie)
            .get();
      } catch (e) {
        print('❌ Erreur accès Firestore: $e');
        return {
          'success': false,
          'message': 'Erreur d\'accès à la base de données: $e',
        };
      }

      if (!sortieDoc.exists) {
        print('❌ Sortie non trouvée');
        return {
          'success': false,
          'message': 'Sortie non trouvée',
        };
      }

      print('✅ Sortie trouvée');

      // 🔧 CORRECTION 3: Parsing sécurisé des données
      Map<String, dynamic> sortieData;
      SortieStockYedie sortieOriginale;

      try {
        sortieData = sortieDoc.data() as Map<String, dynamic>;
        sortieOriginale = SortieStockYedie.fromMap(sortieData);
      } catch (e) {
        print('❌ Erreur parsing sortie: $e');
        return {
          'success': false,
          'message': 'Erreur de lecture des données de la sortie: $e',
        };
      }

      print('✅ Données parsées - Magasin: ${sortieOriginale.nomMagasin}');

      // 🔧 CORRECTION 4: Vérifications métier sécurisées
      if (!sortieOriginale.isValide) {
        return {
          'success': false,
          'message': 'Impossible de modifier une sortie annulée',
          'magasin': sortieOriginale.nomMagasin,
        };
      }

      // Vérifier l'ancienneté (optionnel - limiter à 30 jours au lieu de 7)
      final maintenant = DateTime.now();
      final dateSortie = sortieOriginale.dateSortie.toDate();
      final differenceJours = maintenant.difference(dateSortie).inDays;

      if (differenceJours > 30) {
        return {
          'success': false,
          'message': 'Sortie trop ancienne (plus de 30 jours)',
          'magasin': sortieOriginale.nomMagasin,
        };
      }

      print('✅ Vérifications métier OK');

      // 🔧 CORRECTION 5: Validation sécurisée des nouveaux produits
      for (int i = 0; i < nouveauxProduits.length; i++) {
        final produit = nouveauxProduits[i];

        if (produit['idProduit'] == null ||
            produit['idProduit'].toString().isEmpty) {
          return {
            'success': false,
            'message': 'ID produit manquant à l\'index $i',
          };
        }

        if (produit['quantite'] == null) {
          return {
            'success': false,
            'message': 'Quantité manquante pour le produit à l\'index $i',
          };
        }

        final quantite = num.tryParse(produit['quantite'].toString());
        if (quantite == null || quantite <= 0) {
          return {
            'success': false,
            'message': 'Quantité invalide pour le produit à l\'index $i',
          };
        }

        // S'assurer que prixUnitaire est présent
        if (produit['prixUnitaire'] == null) {
          produit['prixUnitaire'] = 0;
        }
      }

      print('✅ Validation nouveaux produits OK');

      // 🔧 CORRECTION 6: Calcul sécurisé des ajustements de stock
      Map<String, num> ajustementsStock = {};

      try {
        // Restaurer les quantités de l'ancienne sortie
        for (var ancienProduit in sortieOriginale.produits) {
          if (ancienProduit['idProduit'] != null &&
              ancienProduit['quantite'] != null) {
            String idProduit = ancienProduit['idProduit'].toString();
            num quantiteAncienne =
                num.parse(ancienProduit['quantite'].toString());
            ajustementsStock[idProduit] =
                (ajustementsStock[idProduit] ?? 0) + quantiteAncienne;
          }
        }

        // Soustraire les quantités de la nouvelle sortie
        for (var nouveauProduit in nouveauxProduits) {
          String idProduit = nouveauProduit['idProduit'].toString();
          num quantiteNouvelle =
              num.parse(nouveauProduit['quantite'].toString());
          ajustementsStock[idProduit] =
              (ajustementsStock[idProduit] ?? 0) - quantiteNouvelle;
        }
      } catch (e) {
        print('❌ Erreur calcul ajustements: $e');
        return {
          'success': false,
          'message': 'Erreur lors du calcul des ajustements de stock: $e',
        };
      }

      print('✅ Ajustements calculés: ${ajustementsStock.length} produits');

      // 🔧 CORRECTION 7: Vérification sécurisée de la disponibilité
      final collectionStock = sortieOriginale.collectionStockMagasin;

      try {
        for (var entry in ajustementsStock.entries) {
          String idProduit = entry.key;
          num ajustement = entry.value;

          if (ajustement < 0) {
            // Si on retire plus qu'on ajoute, vérifier la disponibilité
            DocumentSnapshot produitDoc = await _firestore
                .collection('entreprises_yedie')
                .doc(idEntreprise)
                .collection(collectionStock)
                .doc(idProduit)
                .get();

            if (produitDoc.exists) {
              final data = produitDoc.data() as Map<String, dynamic>;
              final quantiteActuelle =
                  num.tryParse(data['quantiteEnStock'].toString()) ?? 0;

              if (quantiteActuelle < ajustement.abs()) {
                return {
                  'success': false,
                  'message':
                      'Stock insuffisant pour ${data['nomProduit'] ?? idProduit} dans le magasin ${sortieOriginale.nomMagasin}. Disponible: $quantiteActuelle, Requis: ${ajustement.abs()}',
                  'magasin': sortieOriginale.nomMagasin,
                };
              }
            } else {
              return {
                'success': false,
                'message':
                    'Produit $idProduit non trouvé dans le stock du magasin',
              };
            }
          }
        }
      } catch (e) {
        print('❌ Erreur vérification disponibilité: $e');
        return {
          'success': false,
          'message': 'Erreur lors de la vérification de disponibilité: $e',
        };
      }

      print('✅ Vérification disponibilité OK');

      // 🔧 CORRECTION 8: Préparation sécurisée des nouvelles données
      List<Map<String, dynamic>> nouveauxProduitsArray = [];
      num nouvelleQuantiteTotale = 0;
      num nouveauMontantTotal = 0;

      try {
        for (var produitInfo in nouveauxProduits) {
          // Récupérer les infos du produit depuis le stock du magasin
          DocumentSnapshot produitDoc = await _firestore
              .collection('entreprises_yedie')
              .doc(idEntreprise)
              .collection(collectionStock)
              .doc(produitInfo['idProduit'])
              .get();

          if (produitDoc.exists) {
            final stockData = produitDoc.data() as Map<String, dynamic>;

            final quantite = num.parse(produitInfo['quantite'].toString());
            final prixUnitaire =
                num.parse((produitInfo['prixUnitaire'] ?? 0).toString());
            final quantiteActuelle =
                num.tryParse(stockData['quantiteEnStock'].toString()) ?? 0;
            final ajustement = ajustementsStock[produitInfo['idProduit']] ?? 0;

            nouvelleQuantiteTotale += quantite;
            nouveauMontantTotal += (prixUnitaire * quantite);

            final produitMap = SortieStockYedie.creerMapProduit(
              idProduit: produitInfo['idProduit'].toString(),
              nomProduit: stockData['nomProduit'] ??
                  'Produit ${produitInfo['idProduit']}',
              quantite: quantite,
              unite: stockData['unite'] ?? '',
              prixUnitaire: prixUnitaire,
              marque: stockData['marque'],
              modele: stockData['modele'],
              categorieNom: stockData['categorieNom'],
              imageUrl: stockData['imageUrl'],
              quantiteAvant: quantiteActuelle,
              quantiteApres: quantiteActuelle + ajustement,
            );

            nouveauxProduitsArray.add(produitMap);
          }
        }
      } catch (e) {
        print('❌ Erreur préparation données: $e');
        return {
          'success': false,
          'message': 'Erreur lors de la préparation des données: $e',
        };
      }

      print(
          '✅ Nouvelles données préparées: ${nouveauxProduitsArray.length} produits');

      // 🔧 CORRECTION 9: Création sécurisée de la sortie modifiée
      SortieStockYedie sortieModifiee;
      try {
        sortieModifiee = SortieStockYedie(
          idSortie: sortieOriginale.idSortie,
          codeSortie: sortieOriginale.codeSortie,
          idEntreprise: sortieOriginale.idEntreprise,
          nomEntreprise: sortieOriginale.nomEntreprise,
          idMagasin: sortieOriginale.idMagasin,
          nomMagasin: sortieOriginale.nomMagasin,
          numeroCommande:
              nouveauNumeroCommande ?? sortieOriginale.numeroCommande,
          destinataire: nouveauDestinataire ?? sortieOriginale.destinataire,
          commentaire: nouveauCommentaire ?? sortieOriginale.commentaire,
          dateSortie: sortieOriginale.dateSortie,
          saisiePar: sortieOriginale.saisiePar,
          saisieParId: sortieOriginale.saisieParId,
          produits: nouveauxProduitsArray,
          nombreProduits: nouveauxProduitsArray.length,
          quantiteTotale: nouvelleQuantiteTotale,
          montantTotal: nouveauMontantTotal,
          dateCreation: sortieOriginale.dateCreation,
          typeSortie: nouveauTypeSortie ?? sortieOriginale.typeSortie,
          motifSortie: nouveauMotifSortie ?? sortieOriginale.motifSortie,
          isValide: true,
        );
      } catch (e) {
        print('❌ Erreur création sortie modifiée: $e');
        return {
          'success': false,
          'message': 'Erreur lors de la création de la sortie modifiée: $e',
        };
      }

      print('✅ Sortie modifiée créée');

      // 🔧 CORRECTION 10: Transaction Firestore sécurisée avec timeout
      try {
        await _firestore.runTransaction((transaction) async {
          // Mettre à jour les stocks dans le magasin spécifique
          for (var entry in ajustementsStock.entries) {
            String idProduit = entry.key;
            num ajustement = entry.value;

            if (ajustement != 0) {
              final produitRef = _firestore
                  .collection('entreprises_yedie')
                  .doc(idEntreprise)
                  .collection(collectionStock)
                  .doc(idProduit);

              try {
                DocumentSnapshot produitDoc = await transaction.get(produitRef);
                if (produitDoc.exists) {
                  final data = produitDoc.data() as Map<String, dynamic>;
                  final quantiteActuelle =
                      num.tryParse(data['quantiteEnStock'].toString()) ?? 0;
                  final nouvelleQuantite = quantiteActuelle + ajustement;

                  transaction.update(produitRef, {
                    'quantiteEnStock': nouvelleQuantite,
                    'statut': nouvelleQuantite > 0 ? 'en_stock' : 'rupture',
                    'lastModified': Timestamp.now(),
                    'lastSortieDate': Timestamp.now(),
                    'lastSortieCode': sortieOriginale.codeSortie,
                    'lastModificationSortie': Timestamp.now(),
                  });
                }
              } catch (e) {
                print('❌ Erreur mise à jour produit $idProduit: $e');
                throw Exception('Erreur mise à jour stock pour $idProduit: $e');
              }
            }
          }

          // Mettre à jour la sortie avec l'historique des modifications
          final sortieRef = _firestore
              .collection('entreprises_yedie')
              .doc(idEntreprise)
              .collection('sorties')
              .doc(idSortie);

          try {
            // Créer l'historique de modification
            Map<String, dynamic> historiqueModification = {
              'dateModification': Timestamp.now(),
              'modifiePar': modifiePar ?? 'Utilisateur',
              'motifModification': motifModification ?? 'Modification',
              'magasin': sortieOriginale.nomMagasin,
              'ancienneQuantiteTotale': sortieOriginale.quantiteTotale,
              'nouvelleQuantiteTotale': nouvelleQuantiteTotale,
              'ancienMontantTotal': sortieOriginale.montantTotal ?? 0,
              'nouveauMontantTotal': nouveauMontantTotal,
              'anciensProduitsCount': sortieOriginale.nombreProduits,
              'nouveauxProduitsCount': nouveauxProduitsArray.length,
            };

            // Récupérer l'historique existant
            List<dynamic> historiqueExistant = [];
            if (sortieData.containsKey('historiqueModifications')) {
              historiqueExistant = List<dynamic>.from(
                  sortieData['historiqueModifications'] ?? []);
            }
            historiqueExistant.add(historiqueModification);

            // Mettre à jour la sortie
            Map<String, dynamic> sortieDataToUpdate = sortieModifiee.toMap();
            sortieDataToUpdate['historiqueModifications'] = historiqueExistant;
            sortieDataToUpdate['dernierModification'] = Timestamp.now();
            sortieDataToUpdate['modifiePar'] = modifiePar ?? 'Utilisateur';

            transaction.update(sortieRef, sortieDataToUpdate);
          } catch (e) {
            print('❌ Erreur mise à jour sortie: $e');
            throw Exception('Erreur mise à jour sortie: $e');
          }
        }).timeout(const Duration(seconds: 30)); // Timeout de 30 secondes

        print('✅ Transaction Firestore réussie');

        return {
          'success': true,
          'message':
              'Sortie modifiée avec succès pour le magasin ${sortieOriginale.nomMagasin}',
          'sortie': sortieModifiee,
          'codeSortie': sortieOriginale.codeSortie,
          'magasin': sortieOriginale.nomMagasin,
          'ajustementsStock': ajustementsStock,
        };
      } catch (e) {
        print('❌ Erreur transaction Firestore: $e');
        return {
          'success': false,
          'message': 'Erreur lors de la sauvegarde: $e',
        };
      }
    } catch (e, stackTrace) {
      print('❌ ERREUR GÉNÉRALE modifierSortieMagasin: $e');
      print('📚 Stack trace: $stackTrace');
      return {
        'success': false,
        'message': 'Erreur générale lors de la modification: $e',
      };
    }
  }

  /// Récupère l'historique des modifications d'une sortie
  Future<List<Map<String, dynamic>>> getHistoriqueModificationsSortie({
    required String idEntreprise,
    required String idSortie,
  }) async {
    try {
      DocumentSnapshot sortieDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('sorties')
          .doc(idSortie)
          .get();

      if (!sortieDoc.exists) {
        return [];
      }

      final data = sortieDoc.data() as Map<String, dynamic>;
      final historique = data['historiqueModifications'] ?? [];

      return List<Map<String, dynamic>>.from(historique);
    } catch (e) {
      print('Erreur lors de la récupération de l\'historique: $e');
      return [];
    }
  }

  /// Vérifie si une sortie peut être modifiée
  Future<Map<String, dynamic>> peutModifierSortie({
    required String idEntreprise,
    required String idSortie,
    String? utilisateurId,
  }) async {
    try {
      DocumentSnapshot sortieDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('sorties')
          .doc(idSortie)
          .get();

      if (!sortieDoc.exists) {
        return {
          'peutModifier': false,
          'raison': 'Sortie non trouvée',
        };
      }

      final data = sortieDoc.data() as Map<String, dynamic>;
      final sortie = SortieStockYedie.fromMap(data);

      // Vérifier si la sortie est valide
      if (!sortie.isValide) {
        return {
          'peutModifier': false,
          'raison': 'Sortie annulée, modification impossible',
          'magasin': sortie.nomMagasin,
        };
      }

      // Vérifier l'ancienneté (optionnel - par exemple, pas plus de 7 jours)
      final maintenant = DateTime.now();
      final dateSortie = sortie.dateSortie.toDate();
      final differenceJours = maintenant.difference(dateSortie).inDays;

      if (differenceJours > 7) {
        return {
          'peutModifier': false,
          'raison': 'Sortie trop ancienne (plus de 7 jours)',
          'magasin': sortie.nomMagasin,
        };
      }

      // Vérifier les permissions (optionnel)
      // if (utilisateurId != null && utilisateurId != sortie.saisieParId) {
      //   return {
      //     'peutModifier': false,
      //     'raison': 'Permissions insuffisantes',
      //     'magasin': sortie.nomMagasin,
      //   };
      // }

      return {
        'peutModifier': true,
        'sortie': sortie,
        'magasin': sortie.nomMagasin,
        'nombreModifications':
            (data['historiqueModifications'] as List?)?.length ?? 0,
      };
    } catch (e) {
      return {
        'peutModifier': false,
        'raison': 'Erreur lors de la vérification: $e',
      };
    }
  }

  /// Obtient les statistiques consolidées de tous les magasins
  Future<Map<String, dynamic>> getStatistiquesConsolidees({
    required String idEntreprise,
    required List<String> magasinsIds,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    Map<String, Map<String, dynamic>> statsParMagasin = {};
    Map<String, dynamic> statsGlobales = {
      'nombreSortiesTotal': 0,
      'quantiteTotaleGlobale': 0,
      'montantTotalGlobal': 0,
      'magasinsActifs': 0,
    };

    try {
      for (String idMagasin in magasinsIds) {
        final statsMagasin = await getStatistiquesSortiesMagasin(
          idEntreprise: idEntreprise,
          idMagasin: idMagasin,
          dateDebut: dateDebut,
          dateFin: dateFin,
        );

        if (statsMagasin.isNotEmpty && statsMagasin['nombreSorties'] > 0) {
          statsParMagasin[idMagasin] = statsMagasin;

          // Ajouter aux stats globales
          statsGlobales['nombreSortiesTotal'] +=
              statsMagasin['nombreSorties'] ?? 0;
          statsGlobales['quantiteTotaleGlobale'] +=
              statsMagasin['quantiteTotale'] ?? 0;
          statsGlobales['montantTotalGlobal'] +=
              statsMagasin['montantTotal'] ?? 0;
          statsGlobales['magasinsActifs']++;
        }
      }

      return {
        'statsParMagasin': statsParMagasin,
        'statsGlobales': statsGlobales,
        'nombreMagasins': magasinsIds.length,
        'datePeriode': {
          'debut': dateDebut?.toIso8601String(),
          'fin': dateFin?.toIso8601String(),
        },
      };
    } catch (e) {
      print('Erreur lors du calcul des statistiques consolidées: $e');
      return {
        'statsParMagasin': {},
        'statsGlobales': statsGlobales,
        'erreur': e.toString(),
      };
    }
  }

  /// Transfert de stock entre magasins (sortie d'un magasin, entrée dans un autre)
  Future<Map<String, dynamic>> transfererStockEntreMagasins({
    required String idEntreprise,
    required String nomEntreprise,
    required String idMagasinSource,
    required String nomMagasinSource,
    required String idMagasinDestination,
    required String nomMagasinDestination,
    required List<Map<String, dynamic>> produitsATransferer,
    String? commentaire,
    String? saisiePar,
    String? saisieParId,
  }) async {
    try {
      // 1. Vérifier la disponibilité dans le magasin source
      final verification = await verifierDisponibiliteMultipleMagasin(
        idEntreprise: idEntreprise,
        idMagasin: idMagasinSource,
        produitsAVerifier: produitsATransferer,
      );

      if (!verification['toutDisponible']) {
        return {
          'success': false,
          'message':
              'Stock insuffisant dans le magasin source $nomMagasinSource',
          'details': verification,
        };
      }

      // 2. Créer la sortie du magasin source
      final resultSortie = await creerSortieStock(
        idEntreprise: idEntreprise,
        nomEntreprise: nomEntreprise,
        idMagasin: idMagasinSource,
        nomMagasin: nomMagasinSource,
        produitsARetirer: produitsATransferer,
        destinataire: nomMagasinDestination,
        commentaire: 'Transfert vers $nomMagasinDestination. $commentaire',
        saisiePar: saisiePar,
        saisieParId: saisieParId,
        typeSortie: 'transfert',
        motifSortie: 'Transfert inter-magasins',
      );

      if (!resultSortie['success']) {
        return resultSortie;
      }

      // 3. TODO: Créer l'entrée dans le magasin destination
      // Cette partie nécessiterait l'utilisation du ServiceEntreeProduitsEntrepriseYedie
      // pour créer une entrée correspondante dans le magasin de destination

      return {
        'success': true,
        'message':
            'Transfert effectué avec succès de $nomMagasinSource vers $nomMagasinDestination',
        'sortie': resultSortie['sortie'],
        'codeSortie': resultSortie['codeSortie'],
        'magasinSource': nomMagasinSource,
        'magasinDestination': nomMagasinDestination,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors du transfert: $e',
      };
    }
  }
}
