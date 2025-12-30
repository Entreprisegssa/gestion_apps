import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Service optimisé pour générer un tableau de mouvements quotidiens de stock
/// pour les entrepôts de stockage où les entreprises stockent leurs produits
/// STRUCTURE CORRIGÉE: utilise les collections entreprises_yedie/{idEntreprise}/produits_stock_idMagasin
class MouvementsEntrepotStockageService {
  // Singleton pattern
  static final MouvementsEntrepotStockageService _instance =
      MouvementsEntrepotStockageService._internal();

  factory MouvementsEntrepotStockageService() => _instance;

  MouvementsEntrepotStockageService._internal();

  // Firebase instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection path pour les magasins/entrepôts
  static const String _collectionPath = 'magasins';

  /// Récupère la liste des entrepôts de stockage actifs
  Future<Map<String, dynamic>> getListeEntrepotsStockage() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('typeMagasin', isEqualTo: 'Entrepôt de Stockage')
          .where('actif', isEqualTo: true)
          .orderBy('dateCreation', descending: true)
          .get();

      List<Map<String, dynamic>> entrepots = [];

      for (var entrepotDoc in snapshot.docs) {
        String idEntrepot = entrepotDoc.id;
        Map<String, dynamic> entrepotData =
            entrepotDoc.data() as Map<String, dynamic>;
        String nomEntrepot = entrepotData['nom'] ?? 'Entrepôt inconnu';

        // Compter les entreprises qui stockent dans cet entrepôt
        int nombreEntreprises = await _compterEntreprisesStockantes(idEntrepot);

        // Compter les produits totaux stockés
        int nombreProduitsTotal = await _compterProduitsStockes(idEntrepot);

        entrepots.add({
          'id': idEntrepot,
          'nom': nomEntrepot,
          'type': entrepotData['typeMagasin'] ?? 'Entrepôt de Stockage',
          'adresse': entrepotData['adresse'],
          'responsable': entrepotData['responsable'],
          'telephone': entrepotData['telephone'],
          'nombreEntreprises': nombreEntreprises,
          'nombreProduitsTotal': nombreProduitsTotal,
          'capaciteStockage': entrepotData['capaciteStockage'],
          'surfaceStockage': entrepotData['surfaceStockage'],
          'dateCreation': entrepotData['dateCreation'],
        });
      }

      return {
        'success': true,
        'entrepots': entrepots,
        'nombreEntrepots': entrepots.length,
      };
    } catch (e) {
      print('Erreur dans getListeEntrepotsStockage: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des entrepôts: $e',
      };
    }
  }

  /// MÉTHODE CORRIGÉE - Récupère la liste des entreprises qui stockent dans un entrepôt donné
  /// Utilise maintenant la logique inverse : chercher dans toutes les entreprises
  Future<Map<String, dynamic>> getEntreprisesParEntrepot({
    required String idEntrepot,
  }) async {
    try {
      // Récupérer les informations de l'entrepôt
      DocumentSnapshot entrepotDoc =
          await _firestore.collection(_collectionPath).doc(idEntrepot).get();

      if (!entrepotDoc.exists) {
        return {
          'success': false,
          'message': 'Entrepôt non trouvé',
        };
      }

      Map<String, dynamic> entrepotData =
          entrepotDoc.data() as Map<String, dynamic>;
      String nomEntrepot = entrepotData['nom'] ?? 'Entrepôt inconnu';

      // ✅ NOUVELLE LOGIQUE: Chercher dans toutes les entreprises actives
      QuerySnapshot entreprisesSnapshot = await _firestore
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      // Map pour regrouper les entreprises trouvées
      Map<String, Map<String, dynamic>> entreprisesMap = {};

      // Pour chaque entreprise, vérifier si elle a des produits dans cet entrepôt
      for (var entrepriseDoc in entreprisesSnapshot.docs) {
        String idEntreprise = entrepriseDoc.id;
        Map<String, dynamic> entrepriseData = 
            entrepriseDoc.data() as Map<String, dynamic>;
        String nomEntreprise = entrepriseData['nomEntreprise'] ?? 'Entreprise inconnue';

        // ✅ CORRECTION: Utiliser la collection dans l'entreprise
        String collectionStock = 'produits_stock_$idEntrepot';

        try {
          // Récupérer les produits de cette entreprise dans cet entrepôt
          QuerySnapshot produitsStockSnapshot = await _firestore
              .collection('entreprises_yedie')
              .doc(idEntreprise)
              .collection(collectionStock) // ✅ Collection dans l'entreprise
              .where('isActif', isEqualTo: true)
              .where('quantiteEnStock', isGreaterThan: 0)
              .where('idMagasin', isEqualTo: idEntrepot) // Vérifier que c'est bien cet entrepôt
              .get();

          if (produitsStockSnapshot.docs.isNotEmpty) {
            // Cette entreprise a des produits dans cet entrepôt
            entreprisesMap[idEntreprise] = {
              'idEntreprise': idEntreprise,
              'nomEntreprise': nomEntreprise,
              'nombreProduits': produitsStockSnapshot.docs.length,
              'stockTotal': 0,
              'categories': <String>{},
              'produits': <Map<String, dynamic>>[],
            };

            // Calculer les statistiques
            for (var produitDoc in produitsStockSnapshot.docs) {
              Map<String, dynamic> produitData =
                  produitDoc.data() as Map<String, dynamic>;

              entreprisesMap[idEntreprise]!['stockTotal'] =
                  (entreprisesMap[idEntreprise]!['stockTotal'] as num) +
                      (produitData['quantiteEnStock'] ?? 0);

              String? categorie = produitData['categorieNom'];
              if (categorie != null && categorie.isNotEmpty) {
                (entreprisesMap[idEntreprise]!['categories'] as Set<String>)
                    .add(categorie);
              }

              (entreprisesMap[idEntreprise]!['produits']
                      as List<Map<String, dynamic>>)
                  .add({
                'idProduit': produitDoc.id,
                'nomProduit': produitData['nomProduit'],
                'quantiteEnStock': produitData['quantiteEnStock'],
                'unite': produitData['unite'],
                'categorieNom': produitData['categorieNom'],
              });
            }
          }
        } catch (e) {
          print('Erreur lors de la vérification entreprise $idEntreprise: $e');
          // Continuer avec les autres entreprises
        }
      }// Enrichir les données des entreprises trouvées
      List<Map<String, dynamic>> entreprisesStockantes = [];

      for (String idEntreprise in entreprisesMap.keys) {
        try {
          DocumentSnapshot entrepriseDoc = await _firestore
              .collection('entreprises_yedie')
              .doc(idEntreprise)
              .get();

          Map<String, dynamic> entrepriseData = {};
          if (entrepriseDoc.exists) {
            entrepriseData = entrepriseDoc.data() as Map<String, dynamic>;
          }

          Map<String, dynamic> entrepriseInfo = entreprisesMap[idEntreprise]!;
          Set<String> categories = entrepriseInfo['categories'] as Set<String>;

          entreprisesStockantes.add({
            'idEntreprise': idEntreprise,
            'nomEntreprise': entrepriseData['nomEntreprise'] ??
                entrepriseInfo['nomEntreprise'],
            'secteurActivite': entrepriseData['secteurActivite'],
            'typeEntreprise': entrepriseData['typeEntreprise'],
            'telephone': entrepriseData['telephone'],
            'email': entrepriseData['email'],
            'nombreProduits': entrepriseInfo['nombreProduits'],
            'stockTotal': entrepriseInfo['stockTotal'],
            'nombreCategories': categories.length,
            'categories': categories.toList(),
            'dateDebutContrat': entrepriseData['dateDebutContrat'],
            'statutContrat': entrepriseData['statutContrat'] ?? 'actif',
            'espaceUtilise': entrepriseData['espaceUtilise'] ?? 0,
            'espaceAlloue': entrepriseData['espaceAlloue'],
            'listeProduits': entrepriseInfo['produits'],
          });
        } catch (e) {
          print('Erreur lors de l\'enrichissement entreprise $idEntreprise: $e');
          // Continuer avec les données partielles
          Map<String, dynamic> entrepriseInfo = entreprisesMap[idEntreprise]!;
          Set<String> categories = entrepriseInfo['categories'] as Set<String>;

          entreprisesStockantes.add({
            'idEntreprise': idEntreprise,
            'nomEntreprise': entrepriseInfo['nomEntreprise'],
            'secteurActivite': null,
            'typeEntreprise': null,
            'telephone': null,
            'email': null,
            'nombreProduits': entrepriseInfo['nombreProduits'],
            'stockTotal': entrepriseInfo['stockTotal'],
            'nombreCategories': categories.length,
            'categories': categories.toList(),
            'dateDebutContrat': null,
            'statutContrat': 'inconnu',
            'espaceUtilise': 0,
            'espaceAlloue': null,
            'listeProduits': entrepriseInfo['produits'],
          });
        }
      }

      // Trier par nombre de produits décroissant
      entreprisesStockantes.sort((a, b) =>
          (b['nombreProduits'] as int).compareTo(a['nombreProduits'] as int));

      return {
        'success': true,
        'entrepot': {
          'id': idEntrepot,
          'nom': nomEntrepot,
          'type': entrepotData['typeMagasin'] ?? 'Entrepôt de Stockage',
          'adresse': entrepotData['adresse'],
          'responsable': entrepotData['responsable'],
        },
        'entreprises': entreprisesStockantes,
        'nombreEntreprises': entreprisesStockantes.length,
        'collectionUtilisee': 'entreprises_yedie/{id}/produits_stock_$idEntrepot',
        'genereA': DateTime.now(),
      };
    } catch (e) {
      print('Erreur dans getEntreprisesParEntrepot: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des entreprises: $e',
      };
    }
  }

  /// MÉTHODE CORRIGÉE - Récupère la liste des produits d'une entreprise dans un entrepôt
  /// Utilise maintenant la collection entreprises_yedie/{idEntreprise}/produits_stock_idMagasin
  Future<Map<String, dynamic>> getProduitsEntrepriseParEntrepot({
    required String idEntrepot,
    required String idEntreprise,
    String? categorieId,
  }) async {
    try {
      // Récupérer les informations de l'entrepôt et de l'entreprise
      DocumentSnapshot entrepotDoc =
          await _firestore.collection(_collectionPath).doc(idEntrepot).get();

      DocumentSnapshot entrepriseDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .get();

      if (!entrepotDoc.exists || !entrepriseDoc.exists) {
        return {
          'success': false,
          'message': 'Entrepôt ou entreprise non trouvé',
        };
      }

      Map<String, dynamic> entrepotData =
          entrepotDoc.data() as Map<String, dynamic>;
      Map<String, dynamic> entrepriseData =
          entrepriseDoc.data() as Map<String, dynamic>;

      // ✅ CORRECTION: Utiliser la collection dans l'entreprise
      String collectionStock = 'produits_stock_$idEntrepot';

      // Construire la requête pour les produits
      Query produitsQuery = _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(collectionStock) // ✅ Collection dans l'entreprise
          .where('isActif', isEqualTo: true)
          .where('idMagasin', isEqualTo: idEntrepot); // Vérifier que c'est bien cet entrepôt

      // Filtrer par catégorie si spécifiée
      if (categorieId != null && categorieId.isNotEmpty) {
        produitsQuery =
            produitsQuery.where('categorieId', isEqualTo: categorieId);
      }

      QuerySnapshot produitsSnapshot = await produitsQuery.get();

      List<Map<String, dynamic>> produits = [];

      for (var produitDoc in produitsSnapshot.docs) {
        Map<String, dynamic> produitData =
            produitDoc.data() as Map<String, dynamic>;

        produits.add({
          'idProduit': produitDoc.id,
          'nomProduit': produitData['nomProduit'] ?? 'Produit inconnu',
          'description': produitData['description'],
          'marque': produitData['marque'],
          'modele': produitData['modele'],
          'unite': produitData['unite'] ?? 'pcs',
          'categorieNom': produitData['categorieNom'] ?? 'Non catégorisé',
          'categorieId': produitData['categorieId'],
          'quantiteEnStock': produitData['quantiteEnStock'] ?? 0,
          'quantiteCritique': produitData['quantiteCritique'] ?? 0,
          'emplacement': produitData['emplacement'],
          'datePeremption': produitData['datePeremption'],
          'imageUrl': produitData['imageUrl'],
          'dateCreation': produitData['dateCreation'],
          'lastModified': produitData['lastModified'],
          // Informations du magasin (déjà présentes dans les données)
          'idMagasin': produitData['idMagasin'] ?? idEntrepot,
          'nomMagasin': produitData['nomMagasin'] ?? entrepotData['nom'],
        });
      }

      // Regrouper par catégorie
      Map<String, List<Map<String, dynamic>>> produitsParCategorie = {};
      for (var produit in produits) {
        String categorie = produit['categorieNom'];
        if (!produitsParCategorie.containsKey(categorie)) {
          produitsParCategorie[categorie] = [];
        }
        produitsParCategorie[categorie]!.add(produit);
      }

      return {
        'success': true,
        'entrepot': {
          'id': idEntrepot,
          'nom': entrepotData['nom'] ?? 'Entrepôt inconnu',
          'type': entrepotData['typeMagasin'] ?? 'Entrepôt de Stockage',
        },
        'entreprise': {
          'id': idEntreprise,
          'nom': entrepriseData['nomEntreprise'] ?? 'Entreprise inconnue',
          'secteurActivite': entrepriseData['secteurActivite'],
          'typeEntreprise': entrepriseData['typeEntreprise'],
        },
        'produits': produits,
        'produitsParCategorie': produitsParCategorie,
        'nombreProduits': produits.length,
        'nombreCategories': produitsParCategorie.length,
        'collectionUtilisee': 'entreprises_yedie/$idEntreprise/produits_stock_$idEntrepot',
        'genereA': DateTime.now(),
      };
    } catch (e) {
      print('Erreur dans getProduitsEntrepriseParEntrepot: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des produits: $e',
      };
    }
  }/// MÉTHODE CORRIGÉE - Méthode principale pour obtenir les mouvements quotidiens d'un produit
  /// d'une entreprise dans un entrepôt pour une période donnée
  Future<Map<String, dynamic>>
      getMouvementsQuotidiensProduitEntrepriseEntrepot({
    required String idEntrepot,
    required String idEntreprise,
    required String idProduit,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      // Si les dates ne sont pas fournies, utiliser le mois en cours
      final now = DateTime.now();
      dateDebut ??= DateTime(now.year, now.month, 1);
      dateFin ??= DateTime(now.year, now.month + 1, 0); // Dernier jour du mois

      print(
          'Récupération des mouvements pour entreprise $idEntreprise, produit $idProduit dans entrepôt $idEntrepot');
      print(
          'Période: ${DateFormat('dd/MM/yyyy').format(dateDebut)} - ${DateFormat('dd/MM/yyyy').format(dateFin)}');

      // ✅ CORRECTION: Utiliser la collection dans l'entreprise
      String collectionStock = 'produits_stock_$idEntrepot';

      // 1. Récupérer les informations de base du produit dans l'entrepôt
      DocumentSnapshot produitDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(collectionStock) // ✅ Collection dans l'entreprise
          .doc(idProduit)
          .get();

      if (!produitDoc.exists) {
        return {
          'success': false,
          'message':
              'Produit non trouvé dans cet entrepôt pour cette entreprise',
        };
      }

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;

      // Vérifier que le produit appartient bien à l'entrepôt
      if (produitData['idMagasin'] != idEntrepot) {
        return {
          'success': false,
          'message': 'Ce produit n\'appartient pas à cet entrepôt',
        };
      }

      String nomProduit = produitData['nomProduit'] ?? 'Produit inconnu';
      String unite = produitData['unite'] ?? 'pcs';

      // 2. Récupérer le stock initial au début de la période
      num stockInitial = await _calculerStockInitialEntrepriseEntrepot(
        idEntrepot: idEntrepot,
        idEntreprise: idEntreprise,
        idProduit: idProduit,
        dateReference: dateDebut,
      );

      // 3. Récupérer tous les mouvements de stock pour la période sélectionnée
      Map<String, dynamic> mouvements =
          await _recupererMouvementsEntrepriseEntrepot(
        idEntrepot: idEntrepot,
        idEntreprise: idEntreprise,
        idProduit: idProduit,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );

      // 4. Générer le tableau de mouvements quotidiens
      List<Map<String, dynamic>> tableauMouvements =
          await _genererTableauMouvementsEntrepriseEntrepot(
        stockInitial: stockInitial,
        mouvements: mouvements,
        dateDebut: dateDebut,
        dateFin: dateFin,
        produitData: produitData,
      );

      // 5. Récupérer les informations de l'entrepôt et de l'entreprise
      DocumentSnapshot entrepotDoc =
          await _firestore.collection(_collectionPath).doc(idEntrepot).get();
      DocumentSnapshot entrepriseDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .get();

      Map<String, dynamic> entrepotData =
          entrepotDoc.exists ? entrepotDoc.data() as Map<String, dynamic> : {};
      Map<String, dynamic> entrepriseData = entrepriseDoc.exists
          ? entrepriseDoc.data() as Map<String, dynamic>
          : {};

      // 6. Préparer la réponse
      return {
        'success': true,
        'entrepot': {
          'id': idEntrepot,
          'nom': entrepotData['nom'] ?? 'Entrepôt inconnu',
          'type': entrepotData['typeMagasin'] ?? 'Entrepôt de Stockage',
          'adresse': entrepotData['adresse'],
        },
        'entreprise': {
          'id': idEntreprise,
          'nom': entrepriseData['nomEntreprise'] ?? 'Entreprise inconnue',
          'secteurActivite': entrepriseData['secteurActivite'],
          'typeEntreprise': entrepriseData['typeEntreprise'],
        },
        'infosProduit': {
          'id': idProduit,
          'nom': nomProduit,
          'unite': unite,
          'stockActuel': produitData['quantiteEnStock'] ?? 0,
          'seuilCritique': produitData['quantiteCritique'] ?? 0,
          'categorie': produitData['categorieNom'] ?? 'Non catégorisé',
          'marque': produitData['marque'],
          'modele': produitData['modele'],
          'emplacement': produitData['emplacement'],
          'idMagasin': produitData['idMagasin'] ?? idEntrepot,
          'nomMagasin': produitData['nomMagasin'] ?? entrepotData['nom'],
        },
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'tableauMouvements': tableauMouvements,
        'collectionUtilisee': 'entreprises_yedie/$idEntreprise/produits_stock_$idEntrepot',
        'genereA': DateTime.now(),
      };
    } catch (e) {
      print('Erreur dans getMouvementsQuotidiensProduitEntrepriseEntrepot: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la récupération des mouvements: $e',
      };
    }
  }

  /// MÉTHODE CORRIGÉE - Calcule le stock initial à une date de référence pour un produit d'une entreprise
  /// Utilise maintenant la collection entreprises_yedie/{idEntreprise}/produits_stock_idMagasin
  Future<num> _calculerStockInitialEntrepriseEntrepot({
    required String idEntrepot,
    required String idEntreprise,
    required String idProduit,
    required DateTime dateReference,
  }) async {
    try {
      // ✅ CORRECTION: Utiliser la collection dans l'entreprise
      String collectionStock = 'produits_stock_$idEntrepot';

      // Obtenir le stock actuel
      DocumentSnapshot produitDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(collectionStock) // ✅ Collection dans l'entreprise
          .doc(idProduit)
          .get();

      if (!produitDoc.exists) return 0;

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;

      // Vérifier que le produit appartient à l'entrepôt
      if (produitData['idMagasin'] != idEntrepot) return 0;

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
      Map<String, dynamic> mouvements =
          await _recupererMouvementsEntrepriseEntrepot(
        idEntrepot: idEntrepot,
        idEntreprise: idEntreprise,
        idProduit: idProduit,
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
      print('Erreur dans _calculerStockInitialEntrepriseEntrepot: $e');
      return 0;
    }
  }

  /// Récupérer tous les mouvements de stock pour une période donnée
  /// Cette méthode reste identique car elle interroge les collections des entreprises
  Future<Map<String, dynamic>> _recupererMouvementsEntrepriseEntrepot({
    required String idEntrepot,
    required String idEntreprise,
    required String idProduit,
    required DateTime dateDebut,
    required DateTime dateFin,
  }) async {
    try {
      // Convertir les dates en Timestamp pour Firestore
      final timestampDebut = Timestamp.fromDate(dateDebut);
      final timestampFin = Timestamp.fromDate(
          dateFin.add(Duration(days: 1))); // Inclure la date de fin

      // Récupérer les entrées en stock pour cette entreprise
      List<Map<String, dynamic>> entrees = await _getEntreesEntrepriseEntrepot(
        idEntrepot: idEntrepot,
        idEntreprise: idEntreprise,
        idProduit: idProduit,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les sorties pour cette entreprise
      List<Map<String, dynamic>> sorties = await _getSortiesEntrepriseEntrepot(
        idEntrepot: idEntrepot,
        idEntreprise: idEntreprise,
        idProduit: idProduit,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      // Récupérer les ajustements pour cette entreprise
      List<Map<String, dynamic>> ajustements =
          await _getAjustementsEntrepriseEntrepot(
        idEntrepot: idEntrepot,
        idEntreprise: idEntreprise,
        idProduit: idProduit,
        timestampDebut: timestampDebut,
        timestampFin: timestampFin,
      );

      return {
        'entrees': entrees,
        'sorties': sorties,
        'ajustements': ajustements,
      };
    } catch (e) {
      print('Erreur dans _recupererMouvementsEntrepriseEntrepot: $e');
      return {
        'entrees': [],
        'sorties': [],
        'ajustements': [],
      };
    }
  }/// Récupérer les entrées en stock pour une entreprise spécifique
  /// Cette méthode reste identique car elle interroge les collections des entreprises
  Future<List<Map<String, dynamic>>> _getEntreesEntrepriseEntrepot({
    required String idEntrepot,
    required String idEntreprise,
    required String idProduit,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer toutes les entrées de l'entreprise dans la période
      QuerySnapshot entreesSnapshot = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('entrees')
          .where('idMagasin', isEqualTo: idEntrepot) // Filtrer par entrepôt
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
            if (produit['idProduit'] == idProduit) {
              // Produit trouvé dans cette entrée
              entrees.add({
                'date': entreeData['dateEntree'] ?? Timestamp.now(),
                'quantite': produit['quantite'] ?? 0,
                'codeEntree': entreeData['codeEntree'] ?? '',
                'fournisseur': entreeData['fournisseur'],
                'typeEntree': entreeData['typeEntree'] ?? 'achat',
                'numeroFacture': entreeData['numeroFacture'],
              });
              break;
            }
          }
        }
      }

      return entrees;
    } catch (e) {
      print('Erreur dans _getEntreesEntrepriseEntrepot: $e');
      return [];
    }
  }

  /// Récupérer les sorties pour une entreprise spécifique
  /// Cette méthode reste identique car elle interroge les collections des entreprises
  Future<List<Map<String, dynamic>>> _getSortiesEntrepriseEntrepot({
    required String idEntrepot,
    required String idEntreprise,
    required String idProduit,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer toutes les sorties de l'entreprise dans la période qui ne sont pas annulées
      QuerySnapshot sortiesSnapshot = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('sorties')
          .where('idMagasin', isEqualTo: idEntrepot) // Filtrer par entrepôt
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
            if (produit['idProduit'] == idProduit) {
              // Produit trouvé dans cette sortie
              sorties.add({
                'date': sortieData['dateSortie'] ?? Timestamp.now(),
                'quantite': produit['quantite'] ?? 0,
                'codeSortie': sortieData['codeSortie'] ?? '',
                'destinataire': sortieData['destinataire'],
                'typeSortie': sortieData['typeSortie'] ?? 'vente',
                'prixUnitaire': produit['prixUnitaire'] ?? 0,
                'numeroCommande': sortieData['numeroCommande'],
              });
              break;
            }
          }
        }
      }

      return sorties;
    } catch (e) {
      print('Erreur dans _getSortiesEntrepriseEntrepot: $e');
      return [];
    }
  }

  /// Récupérer les ajustements de stock pour une entreprise spécifique
  /// Cette méthode reste identique car elle interroge les collections des entreprises
  Future<List<Map<String, dynamic>>> _getAjustementsEntrepriseEntrepot({
    required String idEntrepot,
    required String idEntreprise,
    required String idProduit,
    required Timestamp timestampDebut,
    required Timestamp timestampFin,
  }) async {
    try {
      // Récupérer tous les ajustements de l'entreprise dans la période
      QuerySnapshot ajustementsSnapshot = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('ajustements')
          .where('idMagasin', isEqualTo: idEntrepot) // Filtrer par entrepôt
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
            if (produit['idProduit'] == idProduit) {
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
      print('Erreur dans _getAjustementsEntrepriseEntrepot: $e');
      return [];
    }
  }

  /// Générer le tableau quotidien des mouvements
  /// Cette méthode reste identique car elle traite les données déjà récupérées
  Future<List<Map<String, dynamic>>>
      _genererTableauMouvementsEntrepriseEntrepot({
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
            'numeroFacture': entree['numeroFacture'],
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
            'numeroCommande': sortie['numeroCommande'],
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
      print('Erreur dans _genererTableauMouvementsEntrepriseEntrepot: $e');
      return [];
    }
  }/// MÉTHODE CORRIGÉE - Compter les entreprises qui stockent dans un entrepôt
  /// Utilise maintenant la logique inverse : chercher dans toutes les entreprises
  Future<int> _compterEntreprisesStockantes(String idEntrepot) async {
    try {
      // Récupérer toutes les entreprises actives
      QuerySnapshot entreprisesSnapshot = await _firestore
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      Set<String> entreprisesUniques = {};
      String collectionStock = 'produits_stock_$idEntrepot';

      // Pour chaque entreprise, vérifier si elle a des produits dans cet entrepôt
      for (var entrepriseDoc in entreprisesSnapshot.docs) {
        String idEntreprise = entrepriseDoc.id;

        try {
          QuerySnapshot snapshot = await _firestore
              .collection('entreprises_yedie')
              .doc(idEntreprise)
              .collection(collectionStock) // ✅ Collection dans l'entreprise
              .where('isActif', isEqualTo: true)
              .where('quantiteEnStock', isGreaterThan: 0)
              .where('idMagasin', isEqualTo: idEntrepot)
              .limit(1) // On a juste besoin de savoir s'il y en a au moins un
              .get();

          if (snapshot.docs.isNotEmpty) {
            entreprisesUniques.add(idEntreprise);
          }
        } catch (e) {
          print('Erreur lors de la vérification entreprise $idEntreprise: $e');
          // Continuer avec les autres entreprises
        }
      }

      return entreprisesUniques.length;
    } catch (e) {
      print('Erreur dans _compterEntreprisesStockantes: $e');
      return 0;
    }
  }

  /// MÉTHODE CORRIGÉE - Compter les produits stockés dans un entrepôt
  /// Utilise maintenant la logique inverse : chercher dans toutes les entreprises
  Future<int> _compterProduitsStockes(String idEntrepot) async {
    try {
      // Récupérer toutes les entreprises actives
      QuerySnapshot entreprisesSnapshot = await _firestore
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      int totalProduits = 0;
      String collectionStock = 'produits_stock_$idEntrepot';

      // Pour chaque entreprise, compter ses produits dans cet entrepôt
      for (var entrepriseDoc in entreprisesSnapshot.docs) {
        String idEntreprise = entrepriseDoc.id;

        try {
          QuerySnapshot snapshot = await _firestore
              .collection('entreprises_yedie')
              .doc(idEntreprise)
              .collection(collectionStock) // ✅ Collection dans l'entreprise
              .where('isActif', isEqualTo: true)
              .where('quantiteEnStock', isGreaterThan: 0)
              .where('idMagasin', isEqualTo: idEntrepot)
              .get();

          totalProduits += snapshot.docs.length;
        } catch (e) {
          print('Erreur lors du comptage entreprise $idEntreprise: $e');
          // Continuer avec les autres entreprises
        }
      }

      return totalProduits;
    } catch (e) {
      print('Erreur dans _compterProduitsStockes: $e');
      return 0;
    }
  }

  /// MÉTHODE CORRIGÉE - Obtenir le tableau de bord des performances d'un entrepôt de stockage
  /// Utilise maintenant la logique corrigée
  Future<Map<String, dynamic>> getTableauBordEntrepot({
    required String idEntrepot,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      final now = DateTime.now();
      dateDebut ??= DateTime(now.year, now.month, 1);
      dateFin ??= now;

      // Récupérer les informations de l'entrepôt
      DocumentSnapshot entrepotDoc =
          await _firestore.collection(_collectionPath).doc(idEntrepot).get();

      if (!entrepotDoc.exists) {
        return {
          'success': false,
          'message': 'Entrepôt de stockage non trouvé',
        };
      }

      final entrepotData = entrepotDoc.data() as Map<String, dynamic>;

      // Obtenir les entreprises stockantes (utilise la méthode corrigée)
      final entreprisesResult =
          await getEntreprisesParEntrepot(idEntrepot: idEntrepot);
      if (entreprisesResult['success'] != true) {
        return entreprisesResult;
      }

      final entreprises =
          entreprisesResult['entreprises'] as List<Map<String, dynamic>>;

      // Calculer les statistiques globales
      int totalProduits = 0;
      num stockTotalGlobal = 0;
      int produitsEnRupture = 0;
      int produitsEnAlerte = 0;
      List<Map<String, dynamic>> topEntreprises = [];
      List<Map<String, dynamic>> produitsProblematiques = [];

      for (var entreprise in entreprises) {
        totalProduits += entreprise['nombreProduits'] as int;
        stockTotalGlobal += entreprise['stockTotal'] as num;

        // Vérifier les produits en rupture/alerte pour cette entreprise
        String idEntreprise = entreprise['idEntreprise'];
        String collectionStock = 'produits_stock_$idEntrepot';

        try {
          QuerySnapshot produitsSnapshot = await _firestore
              .collection('entreprises_yedie')
              .doc(idEntreprise)
              .collection(collectionStock) // ✅ Collection dans l'entreprise
              .where('isActif', isEqualTo: true)
              .where('idMagasin', isEqualTo: idEntrepot)
              .get();

          for (var produitDoc in produitsSnapshot.docs) {
            Map<String, dynamic> produitData =
                produitDoc.data() as Map<String, dynamic>;
            final stockActuel = produitData['quantiteEnStock'] ?? 0;
            final seuilCritique = produitData['quantiteCritique'] ?? 0;

            if (stockActuel <= 0) {
              produitsEnRupture++;
              produitsProblematiques.add({
                'entreprise': entreprise['nomEntreprise'],
                'produit': produitData['nomProduit'],
                'probleme': 'Rupture de stock',
                'stockActuel': stockActuel,
              });
            } else if (stockActuel <= seuilCritique && seuilCritique > 0) {
              produitsEnAlerte++;
              produitsProblematiques.add({
                'entreprise': entreprise['nomEntreprise'],
                'produit': produitData['nomProduit'],
                'probleme': 'Stock critique',
                'stockActuel': stockActuel,
                'seuilCritique': seuilCritique,
              });
            }
          }
        } catch (e) {
          print('Erreur lors de l\'analyse entreprise $idEntreprise: $e');
        }

        // Ajouter aux top entreprises
        topEntreprises.add({
          'nomEntreprise': entreprise['nomEntreprise'],
          'nombreProduits': entreprise['nombreProduits'],
          'stockTotal': entreprise['stockTotal'],
          'secteurActivite': entreprise['secteurActivite'],
        });
      }

      // Trier les top entreprises par stock total
      topEntreprises.sort(
          (a, b) => (b['stockTotal'] as num).compareTo(a['stockTotal'] as num));
      topEntreprises = topEntreprises.take(10).toList();

      // Calculer le taux d'occupation
      final capaciteStockage = entrepotData['capaciteStockage'] ?? 0;
      final tauxOccupation = capaciteStockage > 0
          ? (stockTotalGlobal / capaciteStockage) * 100
          : 0;

      return {
        'success': true,
        'entrepot': {
          'id': idEntrepot,
          'nom': entrepotData['nom'],
          'type': 'Entrepôt de Stockage',
          'responsable': entrepotData['responsable'],
          'capaciteStockage': capaciteStockage,
          'surfaceStockage': entrepotData['surfaceStockage'],
        },
        'periode': {
          'debut': dateDebut,
          'fin': dateFin,
        },
        'indicateurs': {
          'nombreEntreprises': entreprises.length,
          'nombreProduits': totalProduits,
          'stockTotalGlobal': stockTotalGlobal,
          'tauxOccupation': tauxOccupation,
        },
        'alertes': {
          'produitsEnRupture': produitsEnRupture,
          'produitsEnAlerte': produitsEnAlerte,
          'produitsProblematiques': produitsProblematiques.take(20).toList(),
        },
        'analyses': {
          'topEntreprises': topEntreprises,
          'repartitionParSecteur': _calculerRepartitionParSecteur(entreprises),
        },
        'collectionUtilisee': 'entreprises_yedie/{id}/produits_stock_$idEntrepot',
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

  /// Calculer la répartition par secteur d'activité
  Map<String, int> _calculerRepartitionParSecteur(
      List<Map<String, dynamic>> entreprises) {
    Map<String, int> repartition = {};

    for (var entreprise in entreprises) {
      String secteur = entreprise['secteurActivite'] ?? 'Non défini';
      repartition[secteur] = (repartition[secteur] ?? 0) + 1;
    }

    return repartition;
  }

  /// Méthode utilitaire pour obtenir le nom de la collection de stock d'un magasin
  static String getCollectionStockName(String idMagasin) {
    return 'produits_stock_$idMagasin';
  }

  /// Méthode utilitaire pour valider qu'un produit appartient à une entreprise dans un magasin
  Future<bool> validateProduitEntrepriseRelation({
    required String idEntrepot,
    required String idEntreprise,
    required String idProduit,
  }) async {
    try {
      String collectionStock = 'produits_stock_$idEntrepot';

      DocumentSnapshot produitDoc = await _firestore
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection(collectionStock)
          .doc(idProduit)
          .get();

      if (!produitDoc.exists) return false;

      Map<String, dynamic> produitData =
          produitDoc.data() as Map<String, dynamic>;
      return produitData['idMagasin'] == idEntrepot;
    } catch (e) {
      print('Erreur dans validateProduitEntrepriseRelation: $e');
      return false;
    }
  }
}