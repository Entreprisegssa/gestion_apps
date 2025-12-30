import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/class_rapport_by_fonction_cloud.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';


/// Classe pour gérer l'initialisation des produits dans les magasins
class GestionProduitsMagasin {
  // Singleton pattern
  static final GestionProduitsMagasin _instance =
      GestionProduitsMagasin._internal();
  factory GestionProduitsMagasin() => _instance;
  GestionProduitsMagasin._internal();

  // Helpers Firebase
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Instance du service de reporting
  final ServiceReportingOptimise _reportingService =
      ServiceReportingOptimise();

  // Types d'établissements qui peuvent vendre (et donc gérer les prix)
  static const List<String> _typesAvecVente = [
    'magasin principal',
    'magasin central',
    'sous magasin'
  ];

  // Types d'établissements qui font du stockage uniquement
  static const List<String> _typesEntrepots = [
    'entrepôt de stockage',
    'entrepôt d\'export'
  ];

  /// Vérifier si un établissement peut initialiser des produits
  Future<bool> _peutInitialiserProduits(String idMagasin) async {
    final magasinDoc = await FirebaseFirestore.instance
        .collection('magasins')
        .doc(idMagasin)
        .get();
    
    if (!magasinDoc.exists) return false;
    
    final data = magasinDoc.data() as Map<String, dynamic>;
    final typeMagasin = data['typeMagasin']?.toString().toLowerCase() ?? '';
    
    return _typesAvecVente.contains(typeMagasin);
  }

  /// Vérifier si un établissement peut gérer les prix
  Future<bool> _peutGererPrix(String idMagasin) async {
    final magasinDoc = await FirebaseFirestore.instance
        .collection('magasins')
        .doc(idMagasin)
        .get();
    
    if (!magasinDoc.exists) return false;
    
    final data = magasinDoc.data() as Map<String, dynamic>;
    final typeMagasin = data['typeMagasin']?.toString().toLowerCase() ?? '';
    
    // Seuls les magasins avec vente peuvent gérer les prix
    return _typesAvecVente.contains(typeMagasin);
  }

  /// Vérifier si un établissement peut gérer les quantités
  Future<bool> _peutGererQuantites(String idMagasin) async {
    final magasinDoc = await FirebaseFirestore.instance
        .collection('magasins')
        .doc(idMagasin)
        .get();
    
    if (!magasinDoc.exists) return false;
    
    final data = magasinDoc.data() as Map<String, dynamic>;
    final typeMagasin = data['typeMagasin']?.toString().toLowerCase() ?? '';
    
    // Tous les types peuvent gérer les quantités (magasins et entrepôts)
    return _typesAvecVente.contains(typeMagasin) || _typesEntrepots.contains(typeMagasin);
  }

  /// Obtenir le type d'un établissement
  Future<String> _getTypeMagasin(String idMagasin) async {
    final magasinDoc = await FirebaseFirestore.instance
        .collection('magasins')
        .doc(idMagasin)
        .get();
    
    if (!magasinDoc.exists) return 'inconnu';
    
    final data = magasinDoc.data() as Map<String, dynamic>;
    return data['typeMagasin']?.toString().toLowerCase() ?? 'inconnu';
  }

  /// Initialiser les produits d'un magasin nouvellement créé
  Future<void> initialiserProduitsMagasin(String idMagasin) async {
    try {
      // Vérifier si ce type d'établissement peut initialiser des produits
      final peutInitialiser = await _peutInitialiserProduits(idMagasin);
      if (!peutInitialiser) {
        final typeMagasin = await _getTypeMagasin(idMagasin);
        print("L'établissement de type '$typeMagasin' ne peut pas initialiser de produits");
        return;
      }

      // 1. Récupérer les données des produits
      final donneesService = DonneesProduitEcranDeGestionEtCategoriproduit();

      // S'assurer que les produits sont chargés
      await donneesService.chargerProduits();

      // Récupérer la liste des produits
      final produits = donneesService.produits;

      print("Nombre de produits à initialiser: ${produits.length}");

      // 2. Pour chaque produit, créer un document dans la sous-collection du magasin
      for (var produit in produits) {
        await _ajouterProduitAuMagasin(idMagasin, produit);
      }

      print("Initialisation des produits terminée pour le magasin $idMagasin");
    } catch (e) {
      print("Erreur lors de l'initialisation des produits du magasin: $e");
      throw e;
    }
  }

  /// Obtenir le prix de vente actuel (le plus récent) d'un produit
  PrixDeVenteProduit? _getPrixVenteActuel(
      ModelPorduitEcranDeLecranDeGestion produit) {
    if (produit.historiquePrixDeVente == null ||
        produit.historiquePrixDeVente!.isEmpty) return null;

    return produit.historiquePrixDeVente!.reduce((a, b) =>
        a.dateCreation.toDate().isAfter(b.dateCreation.toDate()) ? a : b);
  }

  /// Obtenir le prix d'achat actuel (le plus récent) d'un produit
  PrixDeAchatProduit? _getPrixAchatActuel(
      ModelPorduitEcranDeLecranDeGestion produit) {
    if (produit.historiquePrixDachat == null ||
        produit.historiquePrixDachat!.isEmpty) return null;

    return produit.historiquePrixDachat!.reduce((a, b) =>
        a.dateCreation.toDate().isAfter(b.dateCreation.toDate()) ? a : b);
  }

  /// Ajouter un produit à la sous-collection du magasin
  Future<void> _ajouterProduitAuMagasin(
      String idMagasin, ModelPorduitEcranDeLecranDeGestion produit) async {
    try {
      // Obtenir les prix actuels
      final prixVenteActuel = _getPrixVenteActuel(produit);
      final prixAchatActuel = _getPrixAchatActuel(produit);

      // Créer les listes pour les prix
      List<Map<String, dynamic>> prixVenteList = [];
      List<Map<String, dynamic>> prixAchatList = [];

      // Ajouter le prix de vente actuel s'il existe
      if (prixVenteActuel != null) {
        prixVenteList.add({
          'prixVente': prixVenteActuel.prixVente,
          'dateCreation': prixVenteActuel.dateCreation,
          'creePar': prixVenteActuel.creePar ?? 'Système',
          'creerParId': prixVenteActuel.creerParId ?? '',
          'note': prixVenteActuel.note ?? '',
          'dateEntreeVigueur': prixVenteActuel.dateEntreEnVigueur,
          'isActif': true
        });
      }

      // Ajouter le prix d'achat actuel s'il existe
      if (prixAchatActuel != null) {
        prixAchatList.add({
          'prixAchat': prixAchatActuel.prixAchat,
          'dateCreation': prixAchatActuel.dateCreation,
          'creePar': prixAchatActuel.creePar ?? 'Système',
          'creerParId': prixAchatActuel.creerParId ?? '',
          'note': prixAchatActuel.note ?? '',
          'fournisseurId': prixAchatActuel.fournisseurId ?? ''
        });
      }

      // Obtenir la catégorie
      String categorie = 'Non catégorisé';
      String categorieId = '';
      if (produit.categorieproduit.isNotEmpty) {
        categorie = produit.categorieproduit.first.nomCategorie;
        categorieId = produit.categorieproduit.first.idCategorie;
      }

      // Créer un map à partir du produit pour Firestore
      final Map<String, dynamic> produitMap = {
        'idProduit': produit.id,
        'nomProduit': produit.nomProduit,
        'categorie': categorie,
        'categorieId': categorieId,
        'unite': produit.unites,
        'reference': produit.reference ?? '',
        'prixVente': prixVenteList,
        'prixAchat': prixAchatList,
        'isActif': true,
        'qteCritique': produit.qteCritique ?? 0,
        'qte': 0, // Quantité initiale à zéro
        'dateAjout': Timestamp.now(),
      };

      // Ajouter le produit à la sous-collection du magasin
      await _firebaseHelper.addDocument(
        collectionPath: 'magasins/$idMagasin/produits',
        documentId: produit.id,
        data: produitMap,
      );

      print("Produit ${produit.nomProduit} ajouté au magasin $idMagasin");
    } catch (e) {
      print("Erreur lors de l'ajout du produit au magasin: $e");
      throw e;
    }
  }

  /// Mettre à jour la quantité d'un produit dans un magasin
  Future<void> mettreAJourQuantite(
      String idMagasin, String idProduit, num nouvelleQuantite,
      {String? userId, String? userName}) async {
    try {
      // Vérifier si ce type d'établissement peut gérer les quantités
      final peutGererQuantites = await _peutGererQuantites(idMagasin);
      if (!peutGererQuantites) {
        final typeMagasin = await _getTypeMagasin(idMagasin);
        throw Exception("L'établissement de type '$typeMagasin' ne peut pas gérer les quantités");
      }

      // Récupérer les informations du produit
      DocumentSnapshot produitDoc = await _firebaseHelper.getDocument(
        collectionPath: 'magasins/$idMagasin/produits',
        documentId: idProduit,
      );

      if (!produitDoc.exists) {
        throw Exception("Le produit n'existe pas dans cet établissement");
      }

      final data = produitDoc.data() as Map<String, dynamic>;
      num ancienneQuantite = data['qte'] ?? 0;

      // Mise à jour de la quantité
      await _firebaseHelper.updateDocument(
        collectionPath: 'magasins/$idMagasin/produits',
        documentId: idProduit,
        data: {'qte': nouvelleQuantite},
      );

      print("Quantité mise à jour: $ancienneQuantite → $nouvelleQuantite pour le produit $idProduit dans l'établissement $idMagasin");
    } catch (e) {
      print("Erreur lors de la mise à jour de la quantité: $e");
      throw e;
    }
  }

  /// Ajouter un nouveau prix de vente pour un produit dans un magasin
  Future<void> ajouterPrixVente(String idMagasin, String idProduit,
      double nouveauPrix, String creePar, String creerParId, DateTime date,
      {String note = '', String? userName}) async {
    try {
      // Vérifier si ce type d'établissement peut gérer les prix
      final peutGererPrix = await _peutGererPrix(idMagasin);
      if (!peutGererPrix) {
        final typeMagasin = await _getTypeMagasin(idMagasin);
        throw Exception("L'établissement de type '$typeMagasin' ne peut pas gérer les prix de vente. Seuls les magasins avec vente peuvent modifier les prix.");
      }

      // 1. Récupérer le document du produit
      DocumentSnapshot produitDoc = await _firebaseHelper.getDocument(
        collectionPath: 'magasins/$idMagasin/produits',
        documentId: idProduit,
      );

      if (!produitDoc.exists) {
        throw Exception("Le produit n'existe pas dans ce magasin");
      }

      final data = produitDoc.data() as Map<String, dynamic>;
      String nomProduit = data['nomProduit'] ?? 'Produit';

      // 2. Récupérer la liste actuelle des prix de vente
      List<Map<String, dynamic>> prixVente = [];

      if (data.containsKey('prixVente')) {
        // Convertir la liste depuis Firestore
        final listeFirestore = data['prixVente'] as List<dynamic>;
        prixVente = listeFirestore
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();

        // Désactiver tous les prix existants
        for (var prix in prixVente) {
          prix['isActif'] = false;
        }
      }

      // 3. Ajouter le nouveau prix
      prixVente.add({
        'prixVente': nouveauPrix,
        'dateCreation': Timestamp.now(),
        'dateEntreeVigueur': date,
        'creePar': creePar,
        'creerParId': creerParId,
        'note': note,
        'isActif': true
      });

      // 4. Mettre à jour le document
      await _firebaseHelper.updateDocument(
        collectionPath: 'magasins/$idMagasin/produits',
        documentId: idProduit,
        data: {'prixVente': prixVente},
      );

      print("Prix de vente mis à jour: $nouveauPrix pour le produit $nomProduit dans le magasin $idMagasin");
    } catch (e) {
      print("Erreur lors de l'ajout du prix de vente: $e");
      throw e;
    }
  }

  /// Ajouter un nouveau prix d'achat pour un produit dans un magasin
  Future<void> ajouterPrixAchat(String idMagasin, String idProduit,
      double nouveauPrix, String creePar, String creerParId,
      {String note = '', String? fournisseurId, String? userName}) async {
    try {
      // Vérifier si ce type d'établissement peut gérer les prix
      final peutGererPrix = await _peutGererPrix(idMagasin);
      if (!peutGererPrix) {
        final typeMagasin = await _getTypeMagasin(idMagasin);
        throw Exception("L'établissement de type '$typeMagasin' ne peut pas gérer les prix d'achat. Seuls les magasins avec vente peuvent modifier les prix.");
      }

      // 1. Récupérer le document du produit
      DocumentSnapshot produitDoc = await _firebaseHelper.getDocument(
        collectionPath: 'magasins/$idMagasin/produits',
        documentId: idProduit,
      );

      if (!produitDoc.exists) {
        throw Exception("Le produit n'existe pas dans ce magasin");
      }

      final data = produitDoc.data() as Map<String, dynamic>;
      String nomProduit = data['nomProduit'] ?? 'Produit';

      // 2. Récupérer la liste actuelle des prix d'achat
      List<Map<String, dynamic>> prixAchat = [];

      if (data.containsKey('prixAchat')) {
        // Convertir la liste depuis Firestore
        final listeFirestore = data['prixAchat'] as List<dynamic>;
        prixAchat = listeFirestore
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }

      // 3. Ajouter le nouveau prix
      prixAchat.add({
        'prixAchat': nouveauPrix,
        'dateCreation': Timestamp.now(),
        'creePar': creePar,
        'creerParId': creerParId,
        'note': note,
        'fournisseurId': fournisseurId ?? '',
      });

      // 4. Mettre à jour le document
      await _firebaseHelper.updateDocument(
        collectionPath: 'magasins/$idMagasin/produits',
        documentId: idProduit,
        data: {'prixAchat': prixAchat},
      );

      print("Prix d'achat mis à jour: $nouveauPrix pour le produit $nomProduit dans le magasin $idMagasin");
    } catch (e) {
      print("Erreur lors de l'ajout du prix d'achat: $e");
      throw e;
    }
  }

  // / Vérifier si un établissement peut gérer les produits (méthode publique utilitaire)
  Future<Map<String, bool>> verifierCapacites(String idMagasin) async {
    return {
      'peutInitialiserProduits': await _peutInitialiserProduits(idMagasin),
      'peutGererPrix': await _peutGererPrix(idMagasin),
      'peutGererQuantites': await _peutGererQuantites(idMagasin),
    };
  }

  /// Obtenir le type d'établissement (méthode publique utilitaire)
  Future<String> getTypeEtablissement(String idMagasin) async {
    return await _getTypeMagasin(idMagasin);
  }
}