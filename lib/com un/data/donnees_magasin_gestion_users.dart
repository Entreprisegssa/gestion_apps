import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/ilhami_user_service.dart';

import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';

class DonneesMagasins {
  // Instance singleton
  static final DonneesMagasins _instance = DonneesMagasins._internal();

  factory DonneesMagasins() {
    return _instance;
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final String _collectionPath = 'magasins';
  final AppsUserService _userService = AppsUserService();

  DonneesMagasins._internal();

  // ==================== NOUVELLES MÉTHODES UTILITAIRES ====================

  /// Vérifier si un type d'établissement nécessite l'initialisation des produits avec prix
  bool shouldInitializeProducts(String typeEtablissement) {
    return typeEtablissement == 'Magasin Principal' ||
        typeEtablissement == 'Magasin Central' ||
        typeEtablissement == 'Sous magasin';
  }

  /// Déterminer la catégorie d'un établissement
  String getEtablissementCategory(String typeEtablissement) {
    if (typeEtablissement.toLowerCase().contains('magasin')) {
      return 'magasin';
    } else if (typeEtablissement.toLowerCase().contains('entrepôt')) {
      return 'entrepot';
    }
    return 'autre';
  }

  /// Obtenir le label approprié pour un type d'établissement
  String getEtablissementLabel(String typeEtablissement) {
    if (typeEtablissement.toLowerCase().contains('magasin')) {
      return 'Magasin';
    } else if (typeEtablissement.toLowerCase().contains('entrepôt')) {
      return 'Entrepôt';
    }
    return 'Établissement';
  }

  /// Obtenir les types d'établissements disponibles
  List<String> getTypesEtablissementsDisponibles() {
    return [
      'Magasin Principal',
      'Magasin Central',
      'Sous magasin',
      'Entrepôt de Stockage',
      'Entrepôt d\'Export'
    ];
  }

  // ==================== NOUVELLES MÉTHODES DE RÉCUPÉRATION PAR CATÉGORIE ====================

  /// Récupérer tous les magasins de vente (Magasin Principal, Magasin Central, Sous magasin)
  Future<List<Magasin>> getMagasinsDeVenteAsync() async {
    try {
      List<String> typesMagasinsVente = [
        'Magasin Principal',
        'Magasin Central',
        'Sous magasin'
      ];

      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('typeMagasin', whereIn: typesMagasinsVente)
          .where('actif', isEqualTo: true)
          .orderBy('dateCreation', descending: true)
          .get();

      return _buildMagasinListFromSnapshot(snapshot);
    } catch (e) {
      debugPrint('Erreur lors de la récupération des magasins de vente: $e');
      return [];
    }
  }

  /// Récupérer tous les entrepôts de stockage
  Future<List<Magasin>> getEntrepotsDeStockageAsync() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('typeMagasin', isEqualTo: 'Entrepôt de Stockage')
          .where('actif', isEqualTo: true)
          .orderBy('dateCreation', descending: true)
          .get();

      return _buildMagasinListFromSnapshot(snapshot);
    } catch (e) {
      debugPrint(
          'Erreur lors de la récupération des entrepôts de stockage: $e');
      return [];
    }
  }

  /// Récupérer tous les entrepôts d'export
  Future<List<Magasin>> getEntrepotsExportAsync() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('typeMagasin', isEqualTo: 'Entrepôt d\'Export')
          .where('actif', isEqualTo: true)
          .orderBy('dateCreation', descending: true)
          .get();

      return _buildMagasinListFromSnapshot(snapshot);
    } catch (e) {
      debugPrint('Erreur lors de la récupération des entrepôts d\'export: $e');
      return [];
    }
  }

  /// Méthode utilitaire pour construire la liste de magasins à partir d'un snapshot
  List<Magasin> _buildMagasinListFromSnapshot(QuerySnapshot snapshot) {
    List<Magasin> magasins = [];

    for (var doc in snapshot.docs) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      // Récupérer directement la liste des IDs d'employés
      List<String> employerIds = [];
      if (data['employes'] != null) {
        employerIds = List<String>.from(data['employes']);
      }

      // Créer l'objet Magasin
      Magasin magasin = Magasin(
        id: doc.id,
        nom: data['nom'] ?? 'Sans nom',
        ville: data['ville'] ?? '',
        type: data['typeMagasin'] ?? 'Sous magasin',
        nombreEmployes: data['nombreEmployes'] ?? 0,
        employers: employerIds,
        photo: data['image'] ?? '',
        setupComplete: data['setupComplete'] ?? false,
        produits: [],
      );

      magasins.add(magasin);
    }

    return magasins;
  }

  // ==================== MÉTHODES PRINCIPALES ====================

  /// Récupérer tous les magasins depuis Firestore
  Future<List<Magasin>> getTousMagasinsAsync() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('actif', isEqualTo: true)
          .orderBy('dateCreation', descending: true)
          .get();

      List<Magasin> magasins = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Récupérer directement la liste des IDs d'employés
        List<String> employerIds = [];
        if (data['employes'] != null) {
          employerIds = List<String>.from(data['employes']);
        }

        // Créer l'objet Magasin
        Magasin magasin = Magasin(
          id: doc.id,
          nom: data['nom'] ?? 'Sans nom',
          ville: data['ville'] ?? '',
          type: data['typeMagasin'] ??
              'Sous magasin', // Valeur par défaut corrigée
          nombreEmployes: data['nombreEmployes'] ?? 0,
          employers: employerIds,
          photo: data['image'] ?? '',
          setupComplete: data['setupComplete'] ?? false,
          produits: [], // Sera rempli par _chargerProduitsMagasin si nécessaire
        );

        magasins.add(magasin);
      }

      return magasins;
    } catch (e) {
      debugPrint('Erreur lors de la récupération des magasins: $e');
      return [];
    }
  }

  /// Récupérer un magasin par son ID
  Future<Magasin?> getMagasinParIdAsync(String id) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection(_collectionPath).doc(id).get();

      if (!doc.exists) {
        return null;
      }

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      // Récupérer directement la liste des IDs d'employés
      List<String> employerIds = [];
      if (data['employes'] != null) {
        employerIds = List<String>.from(data['employes']);
      }

      // Créer l'objet Magasin
      Magasin magasin = Magasin(
        id: doc.id,
        nom: data['nom'] ?? 'Sans nom',
        ville: data['ville'] ?? '',
        type:
            data['typeMagasin'] ?? 'Sous magasin', // Valeur par défaut corrigée
        nombreEmployes: data['nombreEmployes'] ?? 0,
        employers: employerIds,
        photo: data['image'] ?? '',
        setupComplete: data['setupComplete'] ?? false,
        produits: [], // Sera rempli par _chargerProduitsMagasin si nécessaire
      );

      return magasin;
    } catch (e) {
      debugPrint('Erreur lors de la récupération du magasin: $e');
      return null;
    }
  }

  /// Récupérer les magasins par type
  Future<List<Magasin>> getMagasinsParTypeAsync(String type) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('typeMagasin', isEqualTo: type)
          .where('actif', isEqualTo: true)
          .get();

      List<Magasin> magasins = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Récupérer directement la liste des IDs d'employés
        List<String> employerIds = [];
        if (data['employes'] != null) {
          employerIds = List<String>.from(data['employes']);
        }

        // Créer l'objet Magasin
        Magasin magasin = Magasin(
          id: doc.id,
          nom: data['nom'] ?? 'Sans nom',
          ville: data['ville'] ?? '',
          type: data['typeMagasin'] ?? 'Sous magasin',
          nombreEmployes: data['nombreEmployes'] ?? 0,
          employers: employerIds,
          photo: data['image'] ?? '',
          setupComplete: data['setupComplete'] ?? false,
          produits: [], // Sera rempli si nécessaire
        );

        magasins.add(magasin);
      }

      return magasins;
    } catch (e) {
      debugPrint('Erreur lors de la récupération des magasins par type: $e');
      return [];
    }
  }

  /// Récupérer les magasins par ville
  Future<List<Magasin>> getMagasinsParVilleAsync(String ville) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('ville', isEqualTo: ville)
          .where('actif', isEqualTo: true)
          .get();

      List<Magasin> magasins = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Récupérer directement la liste des IDs d'employés
        List<String> employerIds = [];
        if (data['employes'] != null) {
          employerIds = List<String>.from(data['employes']);
        }

        // Créer l'objet Magasin
        Magasin magasin = Magasin(
          id: doc.id,
          nom: data['nom'] ?? 'Sans nom',
          ville: data['ville'] ?? '',
          type: data['typeMagasin'] ?? 'Sous magasin',
          nombreEmployes: data['nombreEmployes'] ?? 0,
          employers: employerIds,
          photo: data['image'] ?? '',
          setupComplete: data['setupComplete'] ?? false,
          produits: [], // Sera rempli si nécessaire
        );

        magasins.add(magasin);
      }

      return magasins;
    } catch (e) {
      debugPrint('Erreur lors de la récupération des magasins par ville: $e');
      return [];
    }
  }

  /// Obtenir tous les types de magasins uniques
  Future<List<String>> getMagasinTypesAsync() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('actif', isEqualTo: true)
          .get();

      // Utiliser un Set pour éviter les doublons
      Set<String> types = {};

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        if (data['typeMagasin'] != null) {
          types.add(data['typeMagasin']);
        }
      }

      return types.toList()..sort();
    } catch (e) {
      debugPrint('Erreur lors de la récupération des types de magasins: $e');
      return getTypesEtablissementsDisponibles(); // Fallback vers les types par défaut
    }
  }

  /// Rechercher des magasins
  Future<List<Magasin>> rechercherMagasinsAsync(String terme) async {
    try {
      if (terme.isEmpty) {
        return await getTousMagasinsAsync();
      }

      // Récupérer tous les magasins puis filtrer côté client
      List<Magasin> allMagasins = await getTousMagasinsAsync();

      String termeRecherche = terme.toLowerCase();

      return allMagasins
          .where((magasin) =>
              magasin.nom.toLowerCase().contains(termeRecherche) ||
              magasin.ville.toLowerCase().contains(termeRecherche) ||
              magasin.type.toLowerCase().contains(termeRecherche))
          .toList();
    } catch (e) {
      debugPrint('Erreur lors de la recherche de magasins: $e');
      return [];
    }
  }

  /// Obtenir le nombre total de magasins
  Future<int> getNombreTotalAsync() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('actif', isEqualTo: true)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      debugPrint(
          'Erreur lors de la récupération du nombre total de magasins: $e');
      return 0;
    }
  }

  /// Obtenir les magasins pour un utilisateur donné
  Future<List<Magasin>> getMagasinsPourUtilisateurAsync(String userId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('employes', arrayContains: userId)
          .where('actif', isEqualTo: true)
          .get();

      List<Magasin> magasins = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Récupérer directement la liste des IDs d'employés
        List<String> employerIds = [];
        if (data['employes'] != null) {
          employerIds = List<String>.from(data['employes']);
        }

        // Créer l'objet Magasin
        Magasin magasin = Magasin(
          id: doc.id,
          nom: data['nom'] ?? 'Sans nom',
          ville: data['ville'] ?? '',
          type: data['typeMagasin'] ?? 'Sous magasin',
          nombreEmployes: data['nombreEmployes'] ?? 0,
          employers: employerIds,
          photo: data['image'] ?? '',
          setupComplete: data['setupComplete'] ?? false,
          produits: [], // Sera rempli si nécessaire
        );

        magasins.add(magasin);
      }

      return magasins;
    } catch (e) {
      debugPrint(
          'Erreur lors de la récupération des magasins pour l\'utilisateur: $e');
      return [];
    }
  }

  /// Marquer un magasin comme configuré
  Future<bool> marquerMagasinCommeConfigureAsync(String magasinId) async {
    try {
      await _firestore.collection(_collectionPath).doc(magasinId).update({
        'setupComplete': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint(
          'Erreur lors de la mise à jour du statut de configuration: $e');
      return false;
    }
  }

  /// Obtenir les magasins non configurés
  Future<List<Magasin>> getMagasinsNonConfiguresAsync() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(_collectionPath)
          .where('actif', isEqualTo: true)
          .where('setupComplete', isEqualTo: false)
          .get();

      List<Magasin> magasins = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        List<String> employerIds = [];
        if (data['employes'] != null) {
          employerIds = List<String>.from(data['employes']);
        }

        Magasin magasin = Magasin(
          id: doc.id,
          nom: data['nom'] ?? 'Sans nom',
          ville: data['ville'] ?? '',
          type: data['typeMagasin'] ?? 'Sous magasin',
          nombreEmployes: data['nombreEmployes'] ?? 0,
          employers: employerIds,
          photo: data['image'] ?? '',
          setupComplete: data['setupComplete'] ?? false,
          produits: [],
        );

        magasins.add(magasin);
      }

      return magasins;
    } catch (e) {
      debugPrint(
          'Erreur lors de la récupération des magasins non configurés: $e');
      return [];
    }
  }

  // ==================== MÉTHODES DE COMPATIBILITÉ (DÉPRÉCIÉES) ====================

  @Deprecated('Utilisez getTousMagasinsAsync() à la place')
  List<Magasin> getTousMagasins() {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez getTousMagasinsAsync()');
    return [];
  }

  @Deprecated('Utilisez getMagasinParIdAsync() à la place')
  Magasin? getMagasinParId(String id) {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez getMagasinParIdAsync()');
    return null;
  }

  @Deprecated('Utilisez getMagasinTypesAsync() à la place')
  List<String> getMagasinParType() {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez getMagasinTypesAsync()');
    return getTypesEtablissementsDisponibles();
  }

  @Deprecated('Utilisez getMagasinsParTypeAsync() à la place')
  List<Magasin> getMagasinsParType(String type) {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez getMagasinsParTypeAsync()');
    return [];
  }

  @Deprecated('Utilisez getMagasinsParVilleAsync() à la place')
  List<Magasin> getMagasinsParVille(String ville) {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez getMagasinsParVilleAsync()');
    return [];
  }

  @Deprecated('Utilisez rechercherMagasinsAsync() à la place')
  List<Magasin> rechercherMagasins(String terme) {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez rechercherMagasinsAsync()');
    return [];
  }

  @Deprecated('Utilisez getProduitsMagasinAsync() à la place')
  List<ProduitCentreDeContole>? getProduitsMagasin(String idMagasin) {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez getProduitsMagasinAsync()');
    return null;
  }

  @Deprecated('Utilisez updateProduitMagasinAsync() à la place')
  bool updateProduitMagasin(String idMagasin, String idProduit,
      {bool? isActif, num? prixVente, num? qte}) {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez updateProduitMagasinAsync()');
    return false;
  }

  @Deprecated('Utilisez getNombreTotalAsync() à la place')
  int get nombreTotal {
    debugPrint(
        'ATTENTION: Propriété synchrone dépréciée. Utilisez getNombreTotalAsync()');
    return 0;
  }

  @Deprecated('Utilisez ajouterMagasinAsync() à la place')
  void ajouterMagasin(Magasin magasin) {
    debugPrint(
        'ATTENTION: Méthode synchrone dépréciée. Utilisez ajouterMagasinAsync()');
  }
}
