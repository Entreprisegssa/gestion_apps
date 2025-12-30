import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Service optimisé pour générer un tableau de mouvements quotidiens de stock
/// par produit pour les entrepôts d'export (com2)
class MouvementsEntrepotExportService {
  // Singleton pattern
  static final MouvementsEntrepotExportService _instance =
      MouvementsEntrepotExportService._internal();

  factory MouvementsEntrepotExportService() => _instance;

  MouvementsEntrepotExportService._internal();

  // Firebase instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection path pour les entrepôts d'export
  static const String _collectionPath = 'magasins';

  /// Méthode principale pour obtenir les mouvements quotidiens d'un produit
  /// dans un entrepôt d'export pour une période donnée
  Future<Map<String, dynamic>> getMouvementsQuotidiensProduitEntrepot({
    required String entrepotId,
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
          'Récupération des mouvements entrepôt pour la période: ${DateFormat('dd/MM/yyyy').format(dateDebut)} - ${DateFormat('dd/MM/yyyy').format(dateFin)}');

      // 1. Récupérer les informations de base du produit dans l'entrepôt
      DocumentSnapshot produitDoc = await _firestore
          .collection(_collectionPath)
          .doc(entrepotId)
          .collection('produits_stock')
          .doc(produitId)
          .get();

      if (!produitDoc.exists) {
        return {
          'success': false,
          'message': 'Produit non trouvé dans cet entrepôt d\'export',
        };
      }

      // Extraire les données du produit
      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      String nomProduit = produitData['nomProduit'] ?? 'Produit inconnu';
      String unite = produitData['unite'] ?? 'pcs';

      // 2. Récupérer le stock initial au début de la période
      num stockInitial = await _calculerStockInitialEntrepot(
        entrepotId: entrepotId,
        produitId: produitId,
        dateReference: dateDebut,
      );

      // 3. Récupérer tous les mouvements de stock pour la période sélectionnée
      Map<String, dynamic> mouvements = await _recupererMouvementsEntrepot(
        entrepotId: entrepotId,
        produitId: produitId,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );

      // 4. Générer le tableau de mouvements quotidiens
      List<Map<String, dynamic>> tableauMouvements =
          await _genererTableauMouvementsEntrepot(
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
          'stockActuel': produitData['quantiteEnStock'] ?? 0,
          'seuilAlerte': produitData['quantiteCritique'] ?? 0,
          'categorie': produitData['categorieNom'] ?? 'Non catégorisé',
          'marque': produitData['marque'],
          'modele': produitData['modele'],
        },
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'tableauMouvements': tableauMouvements,
      };
    } catch (e) {
      print('Erreur dans getMouvementsQuotidiensProduitEntrepot: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des mouvements: $e',
      };
    }
  }

  /// Calcule le stock initial à une date de référence pour un entrepôt d'export
  Future<num> _calculerStockInitialEntrepot({
    required String entrepotId,
    required String produitId,
    required DateTime dateReference,
  }) async {
    try {
      // Obtenir le stock actuel
      DocumentSnapshot produitDoc = await _firestore
          .collection(_collectionPath)
          .doc(entrepotId)
          .collection('produits_stock')
          .doc(produitId)
          .get();

      if (!produitDoc.exists) return 0;

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      num stockActuel = produitData['quantiteEnStock'] ?? 0;

      // Date de référence au début de la journée (00:00:00)
      final dateDebut =
          DateTime(dateReference.year, dateReference.month, dateReference.day);
      final dateFin = DateTime.now();

      // Si la date de référence est future, retourner le stock actuel
      if (dateDebut.isAfter(dateFin)) {
        return stockActuel;
      }

      // Récupérer tous les mouvements depuis la date de référence jusqu'à aujourd'hui
      Map<String, dynamic> mouvements = await _recupererMouvementsEntrepot(
        entrepotId: entrepotId,
        produitId: produitId,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );

      // Calcul inversé pour obtenir le stock initial
      num entreesTotal = mouvements['entrees']
          .fold(0, (sum, item) => sum + (item['quantite'] ?? 0));
      num sortiesTotal = mouvements['sorties']
          .fold(0, (sum, item) => sum + (item['quantite'] ?? 0));
      num ajustementsTotal = mouvements['ajustements']
          .fold(0, (sum, item) => sum + (item['quantiteAjustee'] ?? 0));

      // Stock initial = Stock actuel - (entrées - sorties + ajustements)
      num stockInitial =
          stockActuel - (entreesTotal - sortiesTotal + ajustementsTotal);

      return stockInitial >= 0 ? stockInitial : 0; // Empêcher un stock négatif
    } catch (e) {
      print('Erreur dans _calculerStockInitialEntrepot: $e');
      return 0;
    }
  }

  /// Récupérer tous les mouvements de stock pour une période donnée dans un entrepôt
  Future<Map<String, dynamic>> _recupererMouvementsEntrepot({
    required String entrepotId,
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
      List<Map<String, dynamic>> entrees = await _getEntreesEntrepot(
        entrepotId: entrepotId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les sorties
      List<Map<String, dynamic>> sorties = await _getSortiesEntrepot(
        entrepotId: entrepotId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les ajustements
      List<Map<String, dynamic>> ajustements = await _getAjustementsEntrepot(
        entrepotId: entrepotId,
        produitId: produitId,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      return {
        'entrees': entrees,
        'sorties': sorties,
        'ajustements': ajustements,
      };
    } catch (e) {
      print('Erreur dans _recupererMouvementsEntrepot: $e');
      return {
        'entrees': [],
        'sorties': [],
        'ajustements': [],
      };
    }
  }

  /// Récupérer les entrées en stock du produit dans l'entrepôt
  Future<List<Map<String, dynamic>>> _getEntreesEntrepot({
    required String entrepotId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer toutes les entrées dans la période
      QuerySnapshot entreesSnapshot = await _firestore
          .collection(_collectionPath)
          .doc(entrepotId)
          .collection('entrees')
          .where('dateEntree', isGreaterThanOrEqualTo: timestampDebut)
          .where('dateEntree', isLessThanOrEqualTo: timestampFin)
          .get();

      List<Map<String, dynamic>> entrees = [];

      // Parcourir chaque entrée
      for (var entreeDoc in entreesSnapshot.docs) {
        Map<String, dynamic> entreeData =
            entreeDoc.data() as Map<String, dynamic>;

        // Vérifier si l'entrée contient le produit recherché
        if (entreeData.containsKey('produits') &&
            entreeData['produits'] is List) {
          List<dynamic> produits = entreeData['produits'];

          // Chercher le produit dans la liste
          for (var produit in produits) {
            if (produit['idProduit'] == produitId) {
              // Produit trouvé dans cette entrée
              entrees.add({
                'date': entreeData['dateEntree'] ?? Timestamp.now(),
                'quantite': produit['quantite'] ?? 0,
                'codeEntree': entreeData['codeEntree'] ?? '',
                'fournisseur': entreeData['fournisseur'],
                'typeEntree': entreeData['typeEntree'] ?? 'achat',
              });
              break;
            }
          }
        }
      }

      return entrees;
    } catch (e) {
      print('Erreur dans _getEntreesEntrepot: $e');
      return [];
    }
  }

  /// Récupérer les sorties du produit dans l'entrepôt
  Future<List<Map<String, dynamic>>> _getSortiesEntrepot({
    required String entrepotId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer toutes les sorties dans la période qui ne sont pas annulées
      QuerySnapshot sortiesSnapshot = await _firestore
          .collection(_collectionPath)
          .doc(entrepotId)
          .collection('sorties')
          .where('dateSortie', isGreaterThanOrEqualTo: timestampDebut)
          .where('dateSortie', isLessThanOrEqualTo: timestampFin)
          .where('isValide', isEqualTo: true)
          .get();

      List<Map<String, dynamic>> sorties = [];

      // Parcourir chaque sortie
      for (var sortieDoc in sortiesSnapshot.docs) {
        Map<String, dynamic> sortieData =
            sortieDoc.data() as Map<String, dynamic>;

        // Vérifier si la sortie contient le produit recherché
        if (sortieData.containsKey('produits') &&
            sortieData['produits'] is List) {
          List<dynamic> produits = sortieData['produits'];

          // Chercher le produit dans la liste
          for (var produit in produits) {
            if (produit['idProduit'] == produitId) {
              // Produit trouvé dans cette sortie
              sorties.add({
                'date': sortieData['dateSortie'] ?? Timestamp.now(),
                'quantite': produit['quantite'] ?? 0,
                'codeSortie': sortieData['codeSortie'] ?? '',
                'destinataire': sortieData['destinataire'],
                'typeSortie': sortieData['typeSortie'] ?? 'Export',
                'prixUnitaire': produit['prixUnitaire'] ?? 0,
              });
              break;
            }
          }
        }
      }

      return sorties;
    } catch (e) {
      print('Erreur dans _getSortiesEntrepot: $e');
      return [];
    }
  }

  /// Récupérer les ajustements de stock du produit dans l'entrepôt
  Future<List<Map<String, dynamic>>> _getAjustementsEntrepot({
    required String entrepotId,
    required String produitId,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer tous les ajustements dans la période
      QuerySnapshot ajustementsSnapshot = await _firestore
          .collection(_collectionPath)
          .doc(entrepotId)
          .collection('ajustements')
          .where('dateAjustement', isGreaterThanOrEqualTo: timestampDebut)
          .where('dateAjustement', isLessThanOrEqualTo: timestampFin)
          .where('isActif', isEqualTo: true)
          .get();

      List<Map<String, dynamic>> ajustements = [];

      // Parcourir chaque ajustement
      for (var ajustementDoc in ajustementsSnapshot.docs) {
        Map<String, dynamic> ajustementData =
            ajustementDoc.data() as Map<String, dynamic>;

        // Vérifier si l'ajustement contient le produit recherché
        if (ajustementData.containsKey('produitsAjustes') &&
            ajustementData['produitsAjustes'] is List) {
          List<dynamic> produits = ajustementData['produitsAjustes'];

          // Chercher le produit dans la liste
          for (var produit in produits) {
            if (produit['idProduit'] == produitId) {
              // Calculer la différence d'ajustement
              final typeAjustement = produit['typeAjustement'] ?? 'ajout';
              final quantiteAjustee = produit['quantiteAjustee'] ?? 0;
              final difference = typeAjustement == 'ajout'
                  ? quantiteAjustee
                  : -quantiteAjustee;

              ajustements.add({
                'date': ajustementData['dateAjustement'] ?? Timestamp.now(),
                'quantiteAjustee': difference,
                'codeAjustement': ajustementData['codeAjustement'] ?? '',
                'typeAjustement': typeAjustement,
                'motifAjustement': produit['motifAjustement'] ?? '',
                'originAjustement':
                    ajustementData['originAjustement'] ?? 'manuel',
              });
              break;
            }
          }
        }
      }

      return ajustements;
    } catch (e) {
      print('Erreur dans _getAjustementsEntrepot: $e');
      return [];
    }
  }

  /// Générer le tableau quotidien des mouvements pour l'entrepôt
  Future<List<Map<String, dynamic>>> _genererTableauMouvementsEntrepot({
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
          'sorties': 0,
          'ajustements': 0,
          'details': {
            'entreesDetails': <Map<String, dynamic>>[],
            'sortiesDetails': <Map<String, dynamic>>[],
            'ajustementsDetails': <Map<String, dynamic>>[],
          },
        };

        currentDate = currentDate.add(Duration(days: 1));
      }

      // Agréger les entrées par jour
      for (var entree in mouvements['entrees']) {
        DateTime date = (entree['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['entrees'] =
              (mouvementsParJour[dateKey]!['entrees'] ?? 0) +
                  (entree['quantite'] ?? 0);

          // Ajouter les détails
          (mouvementsParJour[dateKey]!['details']['entreesDetails'] as List)
              .add({
            'quantite': entree['quantite'],
            'codeEntree': entree['codeEntree'],
            'fournisseur': entree['fournisseur'],
            'typeEntree': entree['typeEntree'],
          });
        }
      }

      // Agréger les sorties par jour
      for (var sortie in mouvements['sorties']) {
        DateTime date = (sortie['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['sorties'] =
              (mouvementsParJour[dateKey]!['sorties'] ?? 0) +
                  (sortie['quantite'] ?? 0);

          // Ajouter les détails
          (mouvementsParJour[dateKey]!['details']['sortiesDetails'] as List)
              .add({
            'quantite': sortie['quantite'],
            'codeSortie': sortie['codeSortie'],
            'destinataire': sortie['destinataire'],
            'typeSortie': sortie['typeSortie'],
            'prixUnitaire': sortie['prixUnitaire'],
          });
        }
      }

      // Agréger les ajustements par jour
      for (var ajustement in mouvements['ajustements']) {
        DateTime date = (ajustement['date'] as Timestamp).toDate();
        String dateKey = DateFormat('yyyy-MM-dd').format(date);

        if (mouvementsParJour.containsKey(dateKey)) {
          mouvementsParJour[dateKey]!['ajustements'] =
              (mouvementsParJour[dateKey]!['ajustements'] ?? 0) +
                  (ajustement['quantiteAjustee'] ?? 0);

          // Ajouter les détails
          (mouvementsParJour[dateKey]!['details']['ajustementsDetails'] as List)
              .add({
            'quantiteAjustee': ajustement['quantiteAjustee'],
            'codeAjustement': ajustement['codeAjustement'],
            'typeAjustement': ajustement['typeAjustement'],
            'motifAjustement': ajustement['motifAjustement'],
            'originAjustement': ajustement['originAjustement'],
          });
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
            (ligne['sorties'] ?? 0) +
            (ligne['ajustements'] ?? 0);

        stockCourant += mouvementNet;
        if (stockCourant < 0) stockCourant = 0; // Éviter les stocks négatifs

        ligne['stockFin'] = stockCourant;
        ligne['mouvementNet'] = mouvementNet;

        // Calculer les statistiques du jour
        ligne['nombreOperations'] =
            (ligne['details']['entreesDetails'] as List).length +
                (ligne['details']['sortiesDetails'] as List).length +
                (ligne['details']['ajustementsDetails'] as List).length;
      }

      return tableauResultat;
    } catch (e) {
      print('Erreur dans _genererTableauMouvementsEntrepot: $e');
      return [];
    }
  }

  /// Méthode pour récupérer les mouvements de tous les produits d'un entrepôt pour une période
  Future<Map<String, dynamic>> getMouvementsTousProduitsEntrepot({
    required String entrepotId,
    DateTime? dateDebut,
    DateTime? dateFin,
    String? categorieId,
  }) async {
    try {
      // Si les dates ne sont pas fournies, utiliser le mois en cours
      final now = DateTime.now();
      dateDebut ??= DateTime(now.year, now.month, 1);
      dateFin ??= DateTime(now.year, now.month + 1, 0);

      // Récupérer les produits de l'entrepôt
      Query produitsQuery = _firestore
          .collection(_collectionPath)
          .doc(entrepotId)
          .collection('produits_stock')
          .where('isActif', isEqualTo: true);

      // Filtrer par catégorie si spécifiée
      if (categorieId != null && categorieId.isNotEmpty) {
        produitsQuery =
            produitsQuery.where('categorieId', isEqualTo: categorieId);
      }

      QuerySnapshot produitsSnapshot = await produitsQuery.get();

      // Récupérer les informations de l'entrepôt
      DocumentSnapshot entrepotDoc =
          await _firestore.collection(_collectionPath).doc(entrepotId).get();

      String nomEntrepot = 'Entrepôt inconnu';
      if (entrepotDoc.exists) {
        Map<String, dynamic> entrepotData =
            entrepotDoc.data() as Map<String, dynamic>;
        nomEntrepot = entrepotData['nom'] ?? 'Entrepôt inconnu';
      }

      // Résultat pour tous les produits
      List<Map<String, dynamic>> resultatsParProduit = [];

      // Pour chaque produit, récupérer ses mouvements
      for (var produitDoc in produitsSnapshot.docs) {
        String idProduit = produitDoc.id;

        Map<String, dynamic> resultatProduit =
            await getMouvementsQuotidiensProduitEntrepot(
          entrepotId: entrepotId,
          produitId: idProduit,
          dateDebut: dateDebut,
          dateFin: dateFin,
        );

        if (resultatProduit['success'] == true) {
          resultatsParProduit.add(resultatProduit);
        }
      }

      // Compiler les statistiques globales de l'entrepôt
      Map<String, dynamic> statistiquesEntrepot =
          _calculerStatistiquesEntrepot(resultatsParProduit);

      return {
        'success': true,
        'entrepot': {
          'id': entrepotId,
          'nom': nomEntrepot,
          'type': 'Entrepôt d\'Export',
        },
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'genereA': DateTime.now(),
        'produits': resultatsParProduit,
        'statistiques': statistiquesEntrepot,
      };
    } catch (e) {
      print('Erreur dans getMouvementsTousProduitsEntrepot: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des mouvements: $e',
      };
    }
  }

  /// Calculer les statistiques globales pour un entrepôt d'export
  Map<String, dynamic> _calculerStatistiquesEntrepot(
      List<Map<String, dynamic>> resultatsParProduit) {
    try {
      int nombreProduits = resultatsParProduit.length;
      num totalStock = 0;
      num totalEntrees = 0;
      num totalSorties = 0;
      num totalAjustements = 0;
      int produitsEnDessousSeuil = 0;
      num valeurTotaleSorties = 0;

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
          totalSorties += ligne['sorties'] ?? 0;
          totalAjustements += ligne['ajustements'] ?? 0;

          // Calculer la valeur des sorties
          if (ligne['details'] != null &&
              ligne['details']['sortiesDetails'] != null) {
            for (var sortieDetail in ligne['details']['sortiesDetails']) {
              valeurTotaleSorties += (sortieDetail['quantite'] ?? 0) *
                  (sortieDetail['prixUnitaire'] ?? 0);
            }
          }
        }
      }

      return {
        'nombreProduits': nombreProduits,
        'totalStock': totalStock,
        'totalEntrees': totalEntrees,
        'totalSorties': totalSorties,
        'totalAjustements': totalAjustements,
        'valeurTotaleSorties': valeurTotaleSorties,
        'produitsEnDessousSeuil': produitsEnDessousSeuil,
        'rotationStock': totalSorties > 0 && totalStock > 0
            ? (totalSorties / totalStock) * 100
            : 0,
        'tauxAjustement': totalEntrees > 0
            ? (totalAjustements.abs() / totalEntrees) * 100
            : 0,
      };
    } catch (e) {
      print('Erreur dans _calculerStatistiquesEntrepot: $e');
      return {
        'error': 'Erreur lors du calcul des statistiques',
      };
    }
  }

  /// Récupérer la liste des entrepôts d'export et leurs produits
  Future<Map<String, dynamic>> getListeEntrepotsEtProduits() async {
    try {
      // Récupérer uniquement les entrepôts d'export
      QuerySnapshot entrepotsSnapshot = await _firestore
          .collection(_collectionPath)
          .where('typeMagasin', isEqualTo: 'Entrepôt d\'Export')
          .where('actif', isEqualTo: true)
          .orderBy('dateCreation', descending: true)
          .get();

      List<Map<String, dynamic>> resultats = [];

      for (var entrepotDoc in entrepotsSnapshot.docs) {
        String idEntrepot = entrepotDoc.id;
        Map<String, dynamic> entrepotData =
            entrepotDoc.data() as Map<String, dynamic>;
        String nomEntrepot = entrepotData['nom'] ?? 'Entrepôt inconnu';

        // Récupérer les produits actifs de cet entrepôt
        QuerySnapshot produitsSnapshot = await _firestore
            .collection(_collectionPath)
            .doc(idEntrepot)
            .collection('produits_stock')
            .where('isActif', isEqualTo: true)
            .get();

        List<Map<String, dynamic>> produits =
            produitsSnapshot.docs.map((produitDoc) {
          Map<String, dynamic> produitData =
              produitDoc.data() as Map<String, dynamic>;
          return {
            'id': produitDoc.id,
            'nom': produitData['nomProduit'] ?? 'Produit inconnu',
            'categorie': produitData['categorieNom'] ?? 'Non catégorisé',
            'stockActuel': produitData['quantiteEnStock'] ?? 0,
            'unite': produitData['unite'] ?? 'pcs',
            'marque': produitData['marque'],
            'modele': produitData['modele'],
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
          'id': idEntrepot,
          'nom': nomEntrepot,
          'type': entrepotData['typeMagasin'] ?? 'Entrepôt d\'Export',
          'adresse': entrepotData['adresse'],
          'responsable': entrepotData['responsable'],
          'telephone': entrepotData['telephone'],
          'produitsCount': produits.length,
          'categories': categories,
          'capaciteStockage': entrepotData['capaciteStockage'],
          'surfaceStockage': entrepotData['surfaceStockage'],
        });
      }

      return {
        'success': true,
        'entrepots': resultats,
        'nombreEntrepots': resultats.length,
      };
    } catch (e) {
      print('Erreur dans getListeEntrepotsEtProduits: $e');
      return {
        'success': false,
        'message':
            'Erreur lors de la récupération des entrepôts d\'export et produits: $e',
      };
    }
  }

  /// Obtenir le tableau de bord des performances d'un entrepôt d'export
  Future<Map<String, dynamic>> getTableauBordEntrepot({
    required String entrepotId,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      final now = DateTime.now();
      dateDebut ??= DateTime(now.year, now.month, 1);
      dateFin ??= now;

      // Récupérer les informations de l'entrepôt
      DocumentSnapshot entrepotDoc =
          await _firestore.collection(_collectionPath).doc(entrepotId).get();

      if (!entrepotDoc.exists) {
        return {
          'success': false,
          'message': 'Entrepôt d\'export non trouvé',
        };
      }

      final entrepotData = entrepotDoc.data() as Map<String, dynamic>;

      // Obtenir les mouvements de tous les produits
      final mouvementsResultat = await getMouvementsTousProduitsEntrepot(
        entrepotId: entrepotId,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );

      if (mouvementsResultat['success'] != true) {
        return mouvementsResultat;
      }

      final statistiques = mouvementsResultat['statistiques'];
      final produits = mouvementsResultat['produits'];

      // Calculs supplémentaires pour le tableau de bord
      int produitsEnRupture = 0;
      int produitsAlerte = 0;
      List<Map<String, dynamic>> topProduitsSortis = [];
      List<Map<String, dynamic>> produitsProblematiques = [];

      for (var produitResultat in produits) {
        final infosProduit = produitResultat['infosProduit'];
        final stockActuel = infosProduit['stockActuel'] ?? 0;
        final seuilAlerte = infosProduit['seuilAlerte'] ?? 0;

        if (stockActuel <= 0) {
          produitsEnRupture++;
          produitsProblematiques.add({
            'nom': infosProduit['nom'],
            'probleme': 'Rupture de stock',
            'stockActuel': stockActuel,
          });
        } else if (stockActuel <= seuilAlerte) {
          produitsAlerte++;
          produitsProblematiques.add({
            'nom': infosProduit['nom'],
            'probleme': 'Stock critique',
            'stockActuel': stockActuel,
            'seuilAlerte': seuilAlerte,
          });
        }

        // Calculer les sorties totales pour ce produit
        final tableauMouvements = produitResultat['tableauMouvements'];
        num sortiesTotal = 0;
        for (var ligne in tableauMouvements) {
          sortiesTotal += ligne['sorties'] ?? 0;
        }

        if (sortiesTotal > 0) {
          topProduitsSortis.add({
            'nom': infosProduit['nom'],
            'quantiteSortie': sortiesTotal,
            'unite': infosProduit['unite'],
          });
        }
      }

      // Trier les top produits par quantité sortie
      topProduitsSortis.sort((a, b) =>
          (b['quantiteSortie'] as num).compareTo(a['quantiteSortie'] as num));
      topProduitsSortis = topProduitsSortis.take(10).toList();

      return {
        'success': true,
        'entrepot': {
          'id': entrepotId,
          'nom': entrepotData['nom'],
          'type': 'Entrepôt d\'Export',
          'responsable': entrepotData['responsable'],
        },
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'indicateurs': {
          'nombreProduits': statistiques['nombreProduits'],
          'stockTotal': statistiques['totalStock'],
          'sortiesTotal': statistiques['totalSorties'],
          'entreesTotal': statistiques['totalEntrees'],
          'valeurSorties': statistiques['valeurTotaleSorties'],
          'rotationStock': statistiques['rotationStock'],
          'tauxAjustement': statistiques['tauxAjustement'],
        },
        'alertes': {
          'produitsEnRupture': produitsEnRupture,
          'produitsEnAlerte': produitsAlerte,
          'produitsProblematiques': produitsProblematiques,
        },
        'analyses': {
          'topProduitsSortis': topProduitsSortis,
          'efficaciteStockage': statistiques['totalStock'] > 0
              ? (statistiques['totalSorties'] / statistiques['totalStock']) *
                  100
              : 0,
        },
        'genereA': DateTime.now(),
      };
    } catch (e) {
      print('Erreur dans getTableauBordEntrepot: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la génération du tableau de bord: $e',
      };
    }
  }

  /// Méthode utilitaire pour filtrer les mouvements des jours déjà passés
  List<Map<String, dynamic>> filtrerMouvementsDejaRealises(
      List<Map<String, dynamic>> mouvements) {
    final DateTime maintenant = DateTime.now();
    final DateTime aujourdhui =
        DateTime(maintenant.year, maintenant.month, maintenant.day);

    return mouvements.where((mouvement) {
      final DateTime dateJour = (mouvement['date'] as DateTime);
      return !dateJour.isAfter(aujourdhui);
    }).toList();
  }

  /// Obtenir les statistiques comparatives entre plusieurs entrepôts
  Future<Map<String, dynamic>> getStatistiquesComparatives({
    required List<String> entrepotsIds,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      final now = DateTime.now();
      dateDebut ??= DateTime(now.year, now.month, 1);
      dateFin ??= now;

      List<Map<String, dynamic>> statistiquesEntrepots = [];

      for (String entrepotId in entrepotsIds) {
        final tableauBord = await getTableauBordEntrepot(
          entrepotId: entrepotId,
          dateDebut: dateDebut,
          dateFin: dateFin,
        );

        if (tableauBord['success'] == true) {
          statistiquesEntrepots.add({
            'entrepot': tableauBord['entrepot'],
            'indicateurs': tableauBord['indicateurs'],
            'alertes': tableauBord['alertes'],
          });
        }
      }

      return {
        'success': true,
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'entrepots': statistiquesEntrepots,
        'comparaison': _calculerComparaison(statistiquesEntrepots),
        'genereA': DateTime.now(),
      };
    } catch (e) {
      print('Erreur dans getStatistiquesComparatives: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la comparaison: $e',
      };
    }
  }

  /// Calculer les métriques de comparaison entre entrepôts
  Map<String, dynamic> _calculerComparaison(
      List<Map<String, dynamic>> statistiquesEntrepots) {
    if (statistiquesEntrepots.isEmpty) return {};

    // Trouver les meilleurs et moins bons performants
    Map<String, dynamic> meilleurRotation = {'rotation': 0};
    Map<String, dynamic> meilleureSorties = {'sorties': 0};
    Map<String, dynamic> plusProblematique = {'alertes': 0};

    for (var stat in statistiquesEntrepots) {
      final indicateurs = stat['indicateurs'];
      final alertes = stat['alertes'];

      if (indicateurs['rotationStock'] > meilleurRotation['rotation']) {
        meilleurRotation = {
          'entrepot': stat['entrepot']['nom'],
          'rotation': indicateurs['rotationStock'],
        };
      }

      if (indicateurs['sortiesTotal'] > meilleureSorties['sorties']) {
        meilleureSorties = {
          'entrepot': stat['entrepot']['nom'],
          'sorties': indicateurs['sortiesTotal'],
        };
      }

      final totalAlertes =
          alertes['produitsEnRupture'] + alertes['produitsEnAlerte'];
      if (totalAlertes > plusProblematique['alertes']) {
        plusProblematique = {
          'entrepot': stat['entrepot']['nom'],
          'alertes': totalAlertes,
        };
      }
    }

    return {
      'meilleurRotationStock': meilleurRotation,
      'meilleuresSorties': meilleureSorties,
      'plusProblematique': plusProblematique,
    };
  }
}
