import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Service optimisé pour générer un tableau de mouvements quotidiens de stock par produit et par magasin
class MouvementsStockService {
  // Singleton pattern
  static final MouvementsStockService _instance =
      MouvementsStockService._internal();

  factory MouvementsStockService() => _instance;

  MouvementsStockService._internal();

  // Firebase instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Méthode principale pour obtenir les mouvements quotidiens d'un produit dans un magasin
  /// pour une période donnée (par défaut: le mois en cours)
  Future<Map<String, dynamic>> getMouvementsQuotidiensProduit({
    required String magasinId,
    required String produitId,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Si les dates ne sont pas fournies, utiliser le mois en cours
      final now = DateTime.now();
      dateDebut ??= DateTime(now.year, now.month, 1);
      dateFin ??= DateTime(now.year, now.month + 1, 0); // Dernier jour du mois

      print(
          'Récupération des mouvements pour la période: ${DateFormat('dd/MM/yyyy').format(dateDebut)} - ${DateFormat('dd/MM/yyyy').format(dateFin)}');

      // 1. Récupérer les informations de base du produit
      DocumentSnapshot produitDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!produitDoc.exists) {
        return {
          'success': false,
          'message': 'Produit non trouvé dans ce magasin',
        };
      }

      // Extraire les données du produit
      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      String nomProduit = produitData['nomProduit'] ?? 'Produit inconnu';
      String unite = produitData['unite'] ?? 'pcs';

      // 2. Récupérer le stock initial au début de la période
      num stockInitial = await _calculerStockInitial(
        magasinId: magasinId,
        produitId: produitId,
        dateReference: dateDebut,
      );

      // 3. Récupérer tous les mouvements de stock pour la période sélectionnée
      Map<String, dynamic> mouvements = await _recupererMouvements(
        magasinId: magasinId,
        produitId: produitId,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );

      // 4. Générer le tableau de mouvements quotidiens
      List<Map<String, dynamic>> tableauMouvements =
          await _genererTableauMouvements(
        stockInitial: stockInitial,
        mouvements: mouvements,
        dateDebut: dateDebut,
        dateFin: dateFin,
        produitData: produitData,
      );

      // 5. Préparer la réponse
      return {
        'success': true,
        'infosProduit': {
          'id': produitId,
          'nom': nomProduit,
          'unite': unite,
          'stockActuel': produitData['qte'] ?? 0,
          'seuilAlerte': produitData['qteCritique'] ?? 0,
          'categorie': produitData['categorie'] ?? 'Non catégorisé',
        },
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'tableauMouvements': tableauMouvements,
      };
    } catch (e) {
      print('Erreur dans getMouvementsQuotidiensProduit: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des mouvements: $e',
      };
    }
  }

  /// Calcule le stock initial à une date de référence
  Future<num> _calculerStockInitial({
    required String magasinId,
    required String produitId,
    required DateTime dateReference,
  }) async {
    try {
      // Obtenir le stock actuel
      DocumentSnapshot produitDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .doc(produitId)
          .get();

      if (!produitDoc.exists) return 0;

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      num stockActuel = produitData['qte'] ?? 0;

      // Date de référence au début de la journée (00:00:00)
      final dateDebut =
          DateTime(dateReference.year, dateReference.month, dateReference.day);
      final dateFin = DateTime.now();

      // Si la date de référence est future, retourner le stock actuel
      if (dateDebut.isAfter(dateFin)) {
        return stockActuel;
      }

      // Pour une date passée, nous devons calculer le stock initial en
      // soustrayant/ajoutant tous les mouvements depuis cette date jusqu'à maintenant

      // Récupérer tous les mouvements depuis la date de référence jusqu'à aujourd'hui
      Map<String, dynamic> mouvements = await _recupererMouvements(
        magasinId: magasinId,
        produitId: produitId,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );

      // Calcul inversé pour obtenir le stock initial
      num entreesTotal = mouvements['entreesStock']
          .fold(0, (sum, item) => sum + (item['quantite'] ?? 0));
      num ventesTotal = mouvements['ventes']
          .fold(0, (sum, item) => sum + (item['quantite'] ?? 0));
      num transfertsSortantsTotal = mouvements['transfertsSortants']
          .fold(0, (sum, item) => sum + (item['quantite'] ?? 0));
      num transfertsEntrantsTotal = mouvements['transfertsEntrants']
          .fold(0, (sum, item) => sum + (item['quantite'] ?? 0));
      num ajustementsTotal = mouvements['ajustements']
          .fold(0, (sum, item) => sum + (item['difference'] ?? 0));

      // Stock initial = Stock actuel - (entrées - sorties + transferts entrants - transferts sortants + ajustements)
      num stockInitial = stockActuel -
          (entreesTotal -
              ventesTotal +
              transfertsEntrantsTotal -
              transfertsSortantsTotal +
              ajustementsTotal);

      return stockInitial >= 0 ? stockInitial : 0; // Empêcher un stock négatif
    } catch (e) {
      print('Erreur dans _calculerStockInitial: $e');
      return 0;
    }
  }

  /// Récupérer tous les mouvements de stock pour une période donnée
  Future<Map<String, dynamic>> _recupererMouvements({
    required String magasinId,
    required String produitId,
    required DateTime dateDebut,
    required DateTime dateFin,
  }) async {
    try {
      // Convertir les dates en Timestamp pour Firestore
      final timestampDebut = Timestamp.fromDate(dateDebut);
      final timestampFin = Timestamp.fromDate(
          dateFin.add(Duration(days: 1))); // Inclure la date de fin

      // Récupérer les entrées en stock
      List<Map<String, dynamic>> entreesStock = await _getEntreesStock(
        magasinId: magasinId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les ventes
      List<Map<String, dynamic>> ventes = await _getVentes(
        magasinId: magasinId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les transferts sortants
      List<Map<String, dynamic>> transfertsSortants =
          await _getTransfertsSortants(
        magasinId: magasinId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les transferts entrants
      List<Map<String, dynamic>> transfertsEntrants =
          await _getTransfertsEntrants(
        magasinId: magasinId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les ajustements
      List<Map<String, dynamic>> ajustements = await _getAjustements(
        magasinId: magasinId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      return {
        'entreesStock': entreesStock,
        'ventes': ventes,
        'transfertsSortants': transfertsSortants,
        'transfertsEntrants': transfertsEntrants,
        'ajustements': ajustements,
      };
    } catch (e) {
      print('Erreur dans _recupererMouvements: $e');
      return {
        'entreesStock': [],
        'ventes': [],
        'transfertsSortants': [],
        'transfertsEntrants': [],
        'ajustements': [],
      };
    }
  }

  /// Générer le tableau quotidien des mouvements
  Future<List<Map<String, dynamic>>> _genererTableauMouvements({
    required num stockInitial,
    required Map<String, dynamic> mouvements,
    required DateTime dateDebut,
    required DateTime dateFin,
    required Map<String, dynamic> produitData,
  }) async {
    try {
      // Créer une map pour stocker les mouvements par jour
      Map<String, Map<String, dynamic>> mouvementsParJour = {};

      // Initialiser chaque jour de la période
      DateTime currentDate =
          DateTime(dateDebut.year, dateDebut.month, dateDebut.day);
      final DateTime endDate =
          DateTime(dateFin.year, dateFin.month, dateFin.day)
              .add(Duration(days: 1));

      while (currentDate.isBefore(endDate)) {
        String dateKey = DateFormat('yyyy-MM-dd').format(currentDate);

        mouvementsParJour[dateKey] = {
          'date': currentDate,
          'entrees': 0,
          'ventes': 0,
          'transfertsSortants': 0,
          'transfertsEntrants': 0,
          'ajustements': 0,
          'prixVente': _getPrixVenteADate(produitData, currentDate),
        };

        currentDate = currentDate.add(Duration(days: 1));
      }

      // Agréger les entrées par jour
      for (var entree in mouvements['entreesStock']) {
        DateTime date = (entree['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['entrees'] =
              (mouvementsParJour[dateKey]!['entrees'] ?? 0) +
                  (entree['quantite'] ?? 0);
        }
      }

      // Agréger les ventes par jour
      for (var vente in mouvements['ventes']) {
        DateTime date = (vente['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['ventes'] =
              (mouvementsParJour[dateKey]!['ventes'] ?? 0) +
                  (vente['quantite'] ?? 0);
        }
      }

      // Agréger les transferts sortants par jour
      for (var transfert in mouvements['transfertsSortants']) {
        DateTime date = (transfert['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['transfertsSortants'] =
              (mouvementsParJour[dateKey]!['transfertsSortants'] ?? 0) +
                  (transfert['quantite'] ?? 0);
        }
      }

      // Agréger les transferts entrants par jour
      for (var transfert in mouvements['transfertsEntrants']) {
        DateTime date = (transfert['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['transfertsEntrants'] =
              (mouvementsParJour[dateKey]!['transfertsEntrants'] ?? 0) +
                  (transfert['quantite'] ?? 0);
        }
      }

      // Agréger les ajustements par jour
      for (var ajustement in mouvements['ajustements']) {
        DateTime date = (ajustement['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['ajustements'] =
              (mouvementsParJour[dateKey]!['ajustements'] ?? 0) +
                  (ajustement['difference'] ?? 0);
        }
      }

      // Convertir la Map en Liste et trier par date
      List<Map<String, dynamic>> tableauResultat =
          mouvementsParJour.values.toList();
      tableauResultat.sort(
          (a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime));

      // Calculer les stocks de début et de fin pour chaque jour
      num stockCourant = stockInitial;

      for (var ligne in tableauResultat) {
        ligne['stockDebut'] = stockCourant;

        // Calculer le mouvement net du jour
        num mouvementNet = (ligne['entrees'] ?? 0) -
            (ligne['ventes'] ?? 0) +
            (ligne['transfertsEntrants'] ?? 0) -
            (ligne['transfertsSortants'] ?? 0) +
            (ligne['ajustements'] ?? 0);

        stockCourant += mouvementNet;
        if (stockCourant < 0) stockCourant = 0; // Éviter les stocks négatifs

        ligne['stockFin'] = stockCourant;
      }

      return tableauResultat;
    } catch (e) {
      print('Erreur dans _genererTableauMouvements: $e');
      return [];
    }
  }

  /// Obtenir le prix de vente applicable à une date donnée
  num _getPrixVenteADate(Map<String, dynamic> produitData, DateTime date) {
    try {
      if (!produitData.containsKey('prixVente') ||
          produitData['prixVente'] == null ||
          !(produitData['prixVente'] is List) ||
          (produitData['prixVente'] as List).isEmpty) {
        return 0;
      }

      List<dynamic> prixVenteList = List.from(produitData['prixVente']);

      // Trier les prix par date d'entrée en vigueur (du plus récent au plus ancien)
      prixVenteList.sort((a, b) {
        Timestamp dateA =
            a['dateEntreeVigueur'] ?? Timestamp.fromDate(DateTime(2000));
        Timestamp dateB =
            b['dateEntreeVigueur'] ?? Timestamp.fromDate(DateTime(2000));
        return dateB.compareTo(dateA);
      });

      // Trouver le prix applicable à la date donnée
      Timestamp dateTimestamp = Timestamp.fromDate(date);

      for (var prix in prixVenteList) {
        Timestamp datePrix =
            prix['dateEntreeVigueur'] ?? Timestamp.fromDate(DateTime(2000));
        if (datePrix.compareTo(dateTimestamp) <= 0) {
          return prix['prixVente'] ?? 0;
        }
      }

      // Si aucun prix applicable, retourner le plus ancien
      return prixVenteList.last['prixVente'] ?? 0;
    } catch (e) {
      print('Erreur dans _getPrixVenteADate: $e');
      return 0;
    }
  }

  /// Récupérer les entrées en stock du produit
  Future<List<Map<String, dynamic>>> _getEntreesStock({
    required String magasinId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer tous les bons d'entrée dans la période
      QuerySnapshot bonsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .where('dateCreation', isGreaterThanOrEqualTo: timestampDebut)
          .where('dateCreation', isLessThanOrEqualTo: timestampFin)
          .get();

      List<Map<String, dynamic>> entrees = [];

      // Parcourir chaque bon d'entrée
      for (var bonDoc in bonsSnapshot.docs) {
        Map<String, dynamic> bonData = bonDoc.data() as Map<String, dynamic>;

        // Vérifier si le bon contient le produit recherché
        if (bonData.containsKey('produits') && bonData['produits'] is List) {
          List<dynamic> produits = bonData['produits'];

          // Chercher le produit dans la liste
          for (var produit in produits) {
            if (produit['id'] == produitId) {
              // Produit trouvé dans ce bon
              entrees.add({
                'date': bonData['dateCreation'] ?? Timestamp.now(),
                'quantite': produit['qte'] ?? 0,
                'prixAchat': produit['prixAchat'] ?? 0,
              });
              break;
            }
          }
        }
      }

      return entrees;
    } catch (e) {
      print('Erreur dans _getEntreesStock: $e');
      return [];
    }
  }

  /// Récupérer les ventes du produit
  Future<List<Map<String, dynamic>>> _getVentes({
    required String magasinId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer toutes les ventes dans la période qui ne sont pas annulées
      QuerySnapshot ventesSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('ventes')
          .where('date', isGreaterThanOrEqualTo: timestampDebut)
          .where('date', isLessThanOrEqualTo: timestampFin)
          .where('annule', isEqualTo: false)
          .get();

      List<Map<String, dynamic>> ventes = [];

      // Parcourir chaque document de vente
      for (var venteDoc in ventesSnapshot.docs) {
        Map<String, dynamic> venteData =
            venteDoc.data() as Map<String, dynamic>;

        // Vérifier si la vente contient le produit recherché
        if (venteData.containsKey('produits') &&
            venteData['produits'] is List) {
          List<dynamic> produits = venteData['produits'];

          // Chercher le produit dans la liste
          for (var produit in produits) {
            if (produit['idProduit'] == produitId) {
              // Produit trouvé dans cette vente
              ventes.add({
                'date': venteData['date'] ?? Timestamp.now(),
                'quantite': produit['qteProduit'] ?? 0,
                'prixVente': produit['prixVente'] ?? 0,
              });
              break;
            }
          }
        }
      }

      return ventes;
    } catch (e) {
      print('Erreur dans _getVentes: $e');
      return [];
    }
  }

  /// Récupérer les transferts sortants du produit
  Future<List<Map<String, dynamic>>> _getTransfertsSortants({
    required String magasinId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer tous les transferts sortants dans la période
      QuerySnapshot transfertsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('transferts_realises')
          .where('dateTransfert', isGreaterThanOrEqualTo: timestampDebut)
          .where('dateTransfert', isLessThanOrEqualTo: timestampFin)
          .where('annule', isEqualTo: false)
          .get();

      List<Map<String, dynamic>> transferts = [];

      // Parcourir chaque document de transfert
      for (var transfertDoc in transfertsSnapshot.docs) {
        Map<String, dynamic> transfertData =
            transfertDoc.data() as Map<String, dynamic>;

        // Vérifier si le transfert contient le produit recherché
        if (transfertData.containsKey('produits') &&
            transfertData['produits'] is List) {
          List<dynamic> produits = transfertData['produits'];

          // Chercher le produit dans la liste
          for (var produit in produits) {
            if (produit['produitId'] == produitId) {
              // Produit trouvé dans ce transfert
              transferts.add({
                'date': transfertData['dateTransfert'] ?? Timestamp.now(),
                'quantite': produit['quantite'] ?? 0,
                'destinationId': transfertData['magasinDestinationId'] ?? '',
                'destinationNom':
                    transfertData['magasinDestinationNom'] ?? 'Inconnu',
              });
              break;
            }
          }
        }
      }

      return transferts;
    } catch (e) {
      print('Erreur dans _getTransfertsSortants: $e');
      return [];
    }
  }

  /// Récupérer les transferts entrants du produit
  Future<List<Map<String, dynamic>>> _getTransfertsEntrants({
    required String magasinId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer tous les transferts entrants dans la période
      QuerySnapshot transfertsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('transferts_recus')
          .where('dateTransfert', isGreaterThanOrEqualTo: timestampDebut)
          .where('dateTransfert', isLessThanOrEqualTo: timestampFin)
          .where('annule', isEqualTo: false)
          .get();

      List<Map<String, dynamic>> transferts = [];

      // Parcourir chaque document de transfert
      for (var transfertDoc in transfertsSnapshot.docs) {
        Map<String, dynamic> transfertData =
            transfertDoc.data() as Map<String, dynamic>;

        // Vérifier si le transfert contient le produit recherché
        if (transfertData.containsKey('produits') &&
            transfertData['produits'] is List) {
          List<dynamic> produits = transfertData['produits'];

          // Chercher le produit dans la liste
          for (var produit in produits) {
            if (produit['produitId'] == produitId) {
              // Produit trouvé dans ce transfert
              transferts.add({
                'date': transfertData['dateTransfert'] ?? Timestamp.now(),
                'quantite': produit['quantite'] ?? 0,
                'sourceId': transfertData['magasinSourceId'] ?? '',
                'sourceNom': transfertData['magasinSourceNom'] ?? 'Inconnu',
              });
              break;
            }
          }
        }
      }

      return transferts;
    } catch (e) {
      print('Erreur dans _getTransfertsEntrants: $e');
      return [];
    }
  }

  /// Récupérer les ajustements de stock du produit
  Future<List<Map<String, dynamic>>> _getAjustements({
    required String magasinId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      List<Map<String, dynamic>> ajustements = [];

      // 1. D'abord récupérer les ajustements dans les bons d'entrée
      QuerySnapshot bonsSnapshot = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('entrees_stock')
          .get();

      // Parcourir les bons pour chercher les traces d'ajustements
      for (var bonDoc in bonsSnapshot.docs) {
        DocumentSnapshot tracesSnapshot = await bonDoc.reference
            .collection('traces_ajustements')
            .doc('historique')
            .get();

        if (!tracesSnapshot.exists) continue;

        Map<String, dynamic> tracesData =
            tracesSnapshot.data() as Map<String, dynamic>;

        if (tracesData.containsKey('ajustements') &&
            tracesData['ajustements'] is List) {
          List<dynamic> ajustementsListe = tracesData['ajustements'];

          for (var ajustement in ajustementsListe) {
            if (ajustement['produitId'] == produitId) {
              Timestamp? dateAjustement =
                  ajustement['dateAjustement'] as Timestamp?;

              if (dateAjustement != null &&
                  dateAjustement.compareTo(timestampDebut) >= 0 &&
                  dateAjustement.compareTo(timestampFin) <= 0 &&
                  !(ajustement['annule'] ?? false)) {
                ajustements.add({
                  'date': dateAjustement,
                  'difference': ajustement['difference'] ?? 0,
                  'motif': ajustement['motif'] ?? 'Non spécifié',
                });
              }
            }
          }
        }
      }

      return ajustements;
    } catch (e) {
      print('Erreur dans _getAjustements: $e');
      return [];
    }
  }

  /// Méthode pour récupérer les mouvements de tous les produits d'un magasin pour une période
  Future<Map<String, dynamic>> getMouvementsTousProduitsMagasin({
    required String magasinId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String? categorieId,
  }) async {
    try {
      // Si les dates ne sont pas fournies, utiliser le mois en cours
      final now = DateTime.now();
      dateDebut ??= DateTime(now.year, now.month, 1);
      dateFin ??= DateTime(now.year, now.month + 1, 0);

      // Récupérer les produits du magasin
      Query produitsQuery = _firestore
          .collection('magasins')
          .doc(magasinId)
          .collection('produits')
          .where('isActif', isEqualTo: true);

      // Filtrer par catégorie si spécifiée
      if (categorieId != null && categorieId.isNotEmpty) {
        produitsQuery =
            produitsQuery.where('categorieId', isEqualTo: categorieId);
      }

      QuerySnapshot produitsSnapshot = await produitsQuery.get();

      // Récupérer les informations du magasin
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      String nomMagasin = 'Magasin inconnu';
      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        nomMagasin = magasinData['nom'] ?? 'Magasin inconnu';
      }

      // Résultat pour tous les produits
      List<Map<String, dynamic>> resultatsParProduit = [];

      // Pour chaque produit, récupérer ses mouvements
      for (var produitDoc in produitsSnapshot.docs) {
        String idProduit = produitDoc.id;

        Map<String, dynamic> resultatProduit =
            await getMouvementsQuotidiensProduit(
          magasinId: magasinId,
          produitId: idProduit,
          dateDebut: dateDebut,
          dateFin: dateFin,
        );

        if (resultatProduit['success'] == true) {
          resultatsParProduit.add(resultatProduit);
        }
      }

      // Compiler les statistiques globales du magasin
      Map<String, dynamic> statistiquesMagasin =
          _calculerStatistiquesMagasin(resultatsParProduit);

      return {
        'success': true,
        'magasin': {
          'id': magasinId,
          'nom': nomMagasin,
        },
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'genereA': DateTime.now(),
        'produits': resultatsParProduit,
        'statistiques': statistiquesMagasin,
      };
    } catch (e) {
      print('Erreur dans getMouvementsTousProduitsMagasin: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des mouvements: $e',
      };
    }
  }

  /// Calculer les statistiques globales pour un magasin
  Map<String, dynamic> _calculerStatistiquesMagasin(
      List<Map<String, dynamic>> resultatsParProduit) {
    try {
      int nombreProduits = resultatsParProduit.length;
      num totalStock = 0;
      num totalEntrees = 0;
      num totalVentes = 0;
      num totalTransfertsSortants = 0;
      num totalTransfertsEntrants = 0;
      num totalAjustements = 0;
      int produitsEnDessousSeuil = 0;

      for (var resultatProduit in resultatsParProduit) {
        if (resultatProduit['success'] != true) continue;

        Map<String, dynamic> infosProduit = resultatProduit['infosProduit'];
        List<Map<String, dynamic>> tableauMouvements =
            resultatProduit['tableauMouvements'];

        // Ajouter au stock total
        totalStock += infosProduit['stockActuel'] ?? 0;

        // Vérifier si en dessous du seuil
        if ((infosProduit['stockActuel'] ?? 0) <=
            (infosProduit['seuilAlerte'] ?? 0)) {
          produitsEnDessousSeuil++;
        }

        // Si le tableau de mouvements est vide, passer au produit suivant
        if (tableauMouvements.isEmpty) continue;

        // Agréger les mouvements pour ce produit
        for (var ligne in tableauMouvements) {
          totalEntrees += ligne['entrees'] ?? 0;
          totalVentes += ligne['ventes'] ?? 0;
          totalTransfertsSortants += ligne['transfertsSortants'] ?? 0;
          totalTransfertsEntrants += ligne['transfertsEntrants'] ?? 0;
          totalAjustements += ligne['ajustements'] ?? 0;
        }
      }

      return {
        'nombreProduits': nombreProduits,
        'totalStock': totalStock,
        'totalEntrees': totalEntrees,
        'totalVentes': totalVentes,
        'totalTransfertsSortants': totalTransfertsSortants,
        'totalTransfertsEntrants': totalTransfertsEntrants,
        'totalAjustements': totalAjustements,
        'produitsEnDessousSeuil': produitsEnDessousSeuil,
      };
    } catch (e) {
      print('Erreur dans _calculerStatistiquesMagasin: $e');
      return {
        'error': 'Erreur lors du calcul des statistiques',
      };
    }
  }

  Future<Map<String, dynamic>> getListeMagasinsEtProduits() async {
    try {
      // Définir les 3 types de magasins de vente autorisés
      final List<String> typesMagasinsVente = [
        'Magasin Principal',
        'Magasin Central',
        'Sous magasin'
      ];

      // Récupérer uniquement les magasins de vente
      QuerySnapshot magasinsSnapshot = await _firestore
          .collection('magasins')
          .where('typeMagasin', whereIn: typesMagasinsVente)
          .where('actif',
              isEqualTo: true) // Optionnel: filtrer les magasins actifs
          .get();

      List<Map<String, dynamic>> resultats = [];

      for (var magasinDoc in magasinsSnapshot.docs) {
        String idMagasin = magasinDoc.id;
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;
        String nomMagasin = magasinData['nom'] ?? 'Magasin inconnu';

        // Récupérer les produits actifs de ce magasin
        QuerySnapshot produitsSnapshot = await _firestore
            .collection('magasins')
            .doc(idMagasin)
            .collection('produits')
            .where('isActif', isEqualTo: true)
            .get();

        List<Map<String, dynamic>> produits =
            produitsSnapshot.docs.map((produitDoc) {
          Map<String, dynamic> produitData =
              produitDoc.data() as Map<String, dynamic>;
          return {
            'id': produitDoc.id,
            'nom': produitData['nomProduit'] ?? 'Produit inconnu',
            'categorie': produitData['categorie'] ?? 'Non catégorisé',
            'stockActuel': produitData['qte'] ?? 0,
            'unite': produitData['unite'] ?? 'pcs',
          };
        }).toList();

        // Regrouper les produits par catégorie
        Map<String, List<Map<String, dynamic>>> produitsParCategorie = {};

        for (var produit in produits) {
          String categorie = produit['categorie'];
          if (!produitsParCategorie.containsKey(categorie)) {
            produitsParCategorie[categorie] = [];
          }
          produitsParCategorie[categorie]!.add(produit);
        }

        // Convertir la map en liste pour faciliter l'affichage
        List<Map<String, dynamic>> categories = [];

        produitsParCategorie.forEach((categorie, produitsList) {
          categories.add({
            'nom': categorie,
            'produits': produitsList,
          });
        });

        resultats.add({
          'id': idMagasin,
          'nom': nomMagasin,
          'type': magasinData['typeMagasin'] ??
              'Standard', // Ajout du type pour information
          'produitsCount': produits.length,
          'categories': categories,
        });
      }

      return {
        'success': true,
        'magasins': resultats,
      };
    } catch (e) {
      print('Erreur dans getListeMagasinsEtProduits: $e');
      return {
        'success': false,
        'message':
            'Erreur lors de la récupération des magasins de vente et produits: $e',
      };
    }
  }
}
