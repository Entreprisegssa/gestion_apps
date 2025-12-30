import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/directs/model_panier_vente.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_produit_magasin.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_vente.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/variable/couleur.dart';

class VendreOrdi extends StatefulWidget {
  const VendreOrdi({super.key});

  @override
  State<VendreOrdi> createState() => _VendreOrdiState();
}

class _VendreOrdiState extends State<VendreOrdi> {
  // Controller pour le champ de recherche
  final TextEditingController _searchController = TextEditingController();

  // Gestionnaire des produits du magasin
  final GestionnaireProduitsMagasin _gestionnaireProduits =
      GestionnaireProduitsMagasin();

  // Utilitaire pour formatter les prix
  final _prixUtils = PrixUtils();

  // Service de vente
  final _serviceVente = ServiceVente();

  // Gestionnaire d'icônes
  final _iconesManager = IconesProduitsForestiersPulverisation();

  // Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // État pour la catégorie sélectionnée
  String _selectedCategory = 'Tous';
// Nom du magasin
  String _magasinNom = 'Magasin';
  // État pour la recherche
  String _searchQuery = '';

  // Liste des produits
  List<ProduitMagasin> _produits = [];

  // Liste filtrée des produits
  List<ProduitMagasin> _filteredProducts = [];

  // Liste des catégories
  List<String> _categories = ['Tous'];

  // Map qui associe les noms de catégories aux informations d'icônes
  Map<String, IconData> _categoryIcons = {};

  // Liste des produits dans le panier
  List<ModelProduitVentes> _cartProducts = [];

  // État de chargement
  bool _isLoading = false;

  // ID du magasin courant
  String? _currentMagasinId;

  // Données utilisateur et magasin
  Map<String, dynamic> _userData = {};

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _isVendeur = false;
  bool _isGerant = false;

  // Vérifier le rôle de l'utilisateur et ses permissions
  void _verifierRole() async {
    try {
      // Récupérer le profil de l'utilisateur connecté
      var profilResult = await _profilService.getCurrentUserProfile();

      if (profilResult['success'] &&
          profilResult['data'] != null &&
          profilResult['data']['roleFlags'] != null) {
        _roleFlags = Map<String, bool>.from(profilResult['data']['roleFlags']);
      } else {
        // Valeurs par défaut si impossible d'obtenir les roleFlags
        _roleFlags = {
          'isAdmin': false,
          'isGerant': false,
          'isVendeur': false,
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
        _isVendeur = _roleFlags['isVendeur'] ?? false;
      });

      // Initialiser la liste locale avec les utilisateurs existants
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      // Charger quand même les données en cas d'erreur
    }
  }

// Afficher un message quand l'utilisateur n'a pas la permission
  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Vous n\'avez pas les droits pour effectuer cette action'),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _initUserData();
    _verifierRole();
  }

  // Initialiser les données utilisateur et charger les produits
  Future<void> _initUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Récupérer l'utilisateur actuel
      firebase_auth.User? currentUser =
          firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Veuillez vous connecter pour accéder à cette fonctionnalité'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Récupérer les données de l'utilisateur depuis Firestore
      DocumentSnapshot userDoc =
          await _firestore.collection('appsusers').doc(currentUser.uid).get();

      // Convertir le document en Map
      _userData = userDoc.data() as Map<String, dynamic>;

      // Essayer d'abord de récupérer le magasin actuel à partir de currentMagasinId
      String? magasinId = _userData['currentMagasinId'];

      // Si currentMagasinId n'existe pas, vérifier magasinId
      if (magasinId == null || magasinId.isEmpty) {
        magasinId = _userData['magasinId'];
      }

      // Si on a toujours pas de magasinId, vérifier le champ magasins
      if (magasinId == null || magasinId.isEmpty) {
        // Certaines applications utilisent un tableau de magasins
        if (_userData.containsKey('magasins') &&
            _userData['magasins'] is List &&
            (_userData['magasins'] as List).isNotEmpty) {
          // Utiliser le premier magasin de la liste
          var magasins = _userData['magasins'] as List;
          if (magasins[0] is String) {
            magasinId = magasins[0];
          } else if (magasins[0] is Map) {
            magasinId = magasins[0]['id'];
          }
        }
      }

      _currentMagasinId = magasinId;
      print('MagasinId trouvé: $_currentMagasinId'); // Debug

      if (_currentMagasinId == null || _currentMagasinId!.isEmpty) {
        // Si aucun magasin n'est associé à l'utilisateur
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Aucun magasin associé à votre compte. Veuillez contacter un administrateur.'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        // Initialiser le map des icônes de catégories
        await _fetchMagasinInfo(_currentMagasinId!);

        _initCategoryIcons();

        // Charger les produits du magasin
        await _chargerProduits(_currentMagasinId!);
      }
    } catch (e) {
      print('Erreur lors de l\'initialisation des données utilisateur: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() {
      _isLoading = false;
    });
  }

  // Nouvelle méthode pour récupérer les informations du magasin
  Future<void> _fetchMagasinInfo(String magasinId) async {
    try {
      DocumentSnapshot magasinDoc =
          await _firestore.collection('magasins').doc(magasinId).get();

      if (magasinDoc.exists) {
        Map<String, dynamic> magasinData =
            magasinDoc.data() as Map<String, dynamic>;

        setState(() {
          _magasinNom =
              magasinData['nom'] ?? magasinData['nomMagasin'] ?? 'Magasin';
        });

        print('Nom du magasin récupéré: $_magasinNom');
      } else {
        print('Le document du magasin n\'existe pas');
      }
    } catch (e) {
      print('Erreur lors de la récupération des informations du magasin: $e');
    }
  }

  // Initialiser les icônes de catégories
  void _initCategoryIcons() {
    // Pré-remplir la map avec des icônes par défaut pour des catégories communes
    _categoryIcons = {
      'Tous': Icons.category,
    };

    // Utiliser notre gestionnaire d'icônes pour avoir des icônes plus spécifiques
    final categories = _iconesManager.getCategories();
    for (var category in categories) {
      final icones = _iconesManager.getIconesByCategorie(category);
      if (icones.isNotEmpty) {
        // Utiliser la première icône de chaque catégorie comme icône représentative
        _categoryIcons[category] = icones.first.icone;
      }
    }
  }

  // Charger les produits du magasin
  Future<void> _chargerProduits(String magasinId) async {
    try {
      // Récupérer les produits du magasin
      _produits = await _gestionnaireProduits.getProduitsMagasin(magasinId);

      // Extraire les catégories uniques
      Set<String> categoriesSet = {'Tous'};
      for (var produit in _produits) {
        if (produit.categorie.isNotEmpty) {
          categoriesSet.add(produit.categorie);
        }
      }

      setState(() {
        _categories = categoriesSet.toList();
        _updateFilteredProducts();
      });

      print('Produits chargés: ${_produits.length}');
    } catch (e) {
      print('Erreur lors du chargement des produits: $e');
    }
  }

  // Mettre à jour la liste des produits filtrés
  void _updateFilteredProducts() {
    if (_searchQuery.isEmpty && _selectedCategory == 'Tous') {
      // Aucun filtre actif
      _filteredProducts = List.from(_produits);
    } else {
      // Appliquer les filtres
      _filteredProducts = _produits.where((produit) {
        bool matchCategory = _selectedCategory == 'Tous' ||
            produit.categorie == _selectedCategory;
        bool matchSearch = _searchQuery.isEmpty ||
            produit.nomProduit
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()) ||
            produit.reference
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
        return matchCategory && matchSearch;
      }).toList();
    }
  }

  // Gérer la sélection d'une catégorie
  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
      _updateFilteredProducts();
    });
  }

  // Gérer la recherche
  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      _updateFilteredProducts();
    });
  }

  // Obtenir l'icône pour une catégorie donnée
  IconData getCategoryIcon(String category) {
    // D'abord, vérifier si nous avons déjà l'icône dans notre map
    if (_categoryIcons.containsKey(category)) {
      return _categoryIcons[category]!;
    }

    // Sinon, essayer de trouver une icône similaire
    IconData? iconData = _iconesManager.findSimilarIcon(category);

    // Mettre en cache pour utilisation future
    _categoryIcons[category] = iconData;

    return iconData;
  }

  // Ajouter un produit au panier
  void _onProductTap(ProduitMagasin product) {
    bool canEdit = _isAdmin || _isGerant || _isVendeur;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }
    // Obtenir le prix de vente le plus récent
    num prixVente = 0;
    if (product.prixVente.isNotEmpty) {
      // Trier les prix par date (du plus récent au plus ancien)
      final prixTriesParDate =
          List<Map<String, dynamic>>.from(product.prixVente)
            ..sort((a, b) {
              // Vérifier si les valeurs existent et sont des Timestamp
              final dateA = a['dateEntreeVigueur'];
              final dateB = b['dateEntreeVigueur'];

              // Si l'une des dates est null, la mettre à la fin de la liste
              if (dateA == null && dateB == null) return 0;
              if (dateA == null) return 1; // a va à la fin
              if (dateB == null) return -1; // b va à la fin

              // Si les deux sont des Timestamp, les comparer
              return (dateB as Timestamp).compareTo(dateA as Timestamp);
            });

      // Prendre le premier élément ou utiliser 0 si vide ou pas de prix
      if (prixTriesParDate.isNotEmpty &&
          prixTriesParDate.first['prixVente'] != null) {
        prixVente = prixTriesParDate.first['prixVente'];
      }
    }

    // Créer une nouvelle liste vide
    List<ModelProduitVentes> newCartProducts = [];

    // Vérifier si le produit est déjà dans le panier
    bool productExists = false;

    // Copier tous les produits existants, en mettant à jour celui qui correspond
    for (var cartProduct in _cartProducts) {
      if (cartProduct.idProduit == product.idProduit) {
        // Créer un nouvel objet ModelProduitVentes
        var updatedProduct = ModelProduitVentes(
          idProduit: cartProduct.idProduit,
          nomProduit: cartProduct.nomProduit,
          qteProduit: cartProduct.qteProduit + 1, // incrémenter la quantité
          prixVente: cartProduct.prixVente,
          prixTotalProduit:
              (cartProduct.qteProduit + 1) * cartProduct.prixVente,
          unite: cartProduct.unite,
        );
        newCartProducts.add(updatedProduct);
        productExists = true;
      } else {
        // Ajouter le produit existant tel quel
        newCartProducts.add(cartProduct);
      }
    }

    // Si le produit n'existe pas encore, l'ajouter
    if (!productExists) {
      // Obtenir le prix d'achat le plus récent
      num? prixAchat;
      if (product.prixAchat.isNotEmpty) {
        final prixAchatTriesParDate =
            List<Map<String, dynamic>>.from(product.prixAchat)
              ..sort((a, b) {
                // Handle null values in the comparison
                final dateA = a['dateEntreeVigueur'];
                final dateB = b['dateEntreeVigueur'];

                // If both are null, consider them equal
                if (dateA == null && dateB == null) return 0;
                // Null values come last when sorting (considering them as "oldest")
                if (dateA == null) return 1;
                if (dateB == null) return -1;

                // Safe cast now that we know they're not null
                return (dateB as Timestamp).compareTo(dateA as Timestamp);
              });

        prixAchat = prixAchatTriesParDate.first['prixVente'];
      }
      final newCartProduct = ModelProduitVentes(
        idProduit: product.idProduit,
        nomProduit: product.nomProduit,
        prixTotalProduit: prixVente,
        unite: product.unite,
        qteProduit: 1,
        prixVente: prixVente,
        prixAchat: prixAchat,
      );
      newCartProducts.add(newCartProduct);
    }

    // Mettre à jour l'état avec la nouvelle liste
    setState(() {
      _cartProducts = newCartProducts;
    });

    // Afficher un message de confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.nomProduit} ajouté au panier'),
        backgroundColor: AppColors.vert,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // Modifier la quantité d'un produit dans le panier
  void _onQuantityChanged(ModelProduitVentes product, num newQuantity) {
    // Créer une copie complète de la liste actuelle
    final newCartProducts = List<ModelProduitVentes>.from(_cartProducts);

    final index = newCartProducts
        .indexWhere((item) => item.idProduit == product.idProduit);

    if (index >= 0) {
      newCartProducts[index].qteProduit = newQuantity;
      newCartProducts[index].prixTotalProduit =
          newQuantity * newCartProducts[index].prixVente;
    }

    setState(() {
      _cartProducts = newCartProducts;
    });
  }

  // Supprimer un produit du panier
  void _onRemoveProduct(ModelProduitVentes product) {
    setState(() {
      _cartProducts.removeWhere((item) => item.idProduit == product.idProduit);
    });
  }

  void _onEnregistrerVente(Ventes vente) async {
    bool canEdit = _isAdmin || _isGerant || _isVendeur;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }
    // Vérifier si l'utilisateur est connecté à un magasin
    if (_currentMagasinId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Vous devez être dans un magasin pour effectuer une vente'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Vérifier si le montant versé est suffisant AVANT d'envoyer la requête
    if (vente.montantVerse < vente.totalVente) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Le montant versé est insuffisant. Minimum requis: ${vente.totalVente} FCFA'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    // Préparer les données utilisateur pour la vérification du magasin
    Map<String, dynamic> userDataModifie = Map.from(_userData);
    userDataModifie['isAffectedToMagasin'] = true;
    userDataModifie['affecterMagasin'] = true;
    userDataModifie['currentMagasinId'] = _currentMagasinId;

    try {
      // Utiliser le service de vente pour réaliser la vente
      final result = await _serviceVente.realiserVente(
        magasinId: vente.idMagasin,
        produits: vente.produits,
        montantVerse: vente.montantVerse,
        userData: userDataModifie,
      );

      // UNIQUEMENT afficher un message en fonction du résultat
      if (result['success']) {
        // Vente réussie
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: AppColors.vert,
          ),
        );

        // Vider le panier après l'enregistrement réussi
        setState(() {
          _cartProducts = [];
        });

        // Ajouter une petite temporisation avant de recharger les produits
        await Future.delayed(Duration(milliseconds: 500));

        // Recharger les produits pour mettre à jour les stocks
        await _chargerProduits(_currentMagasinId!);
      } else {
        // Erreur lors de la vente
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Erreur lors de l\'enregistrement de la vente: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Récupérer les informations utilisateur
    final vendeurId = _userData['id'] ?? '';
    final vendeurNom = _userData['nom'] ?? 'Vendeur';
    final magasinNom = _magasinNom;

    return Stack(
      children: [
        Scaffold(
          // Sans AppBar comme demandé
          body: SafeArea(
            child: Row(
              children: [
                // Section gauche - Recherche, filtres et produits
                Expanded(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Titre de la page avec info magasin
                        Padding(
                          padding: const EdgeInsets.only(bottom: 1.0),
                          child: Row(
                            children: [
                              Text(
                                'Nouvelle Vente',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.vert,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.vert.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.store,
                                      size: 16,
                                      color: AppColors.vert,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      magasinNom,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.vert,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Champ de recherche
                        ModelChampsDeRecherche(
                          controller: _searchController,
                          hintText: 'Rechercher un produit...',
                          onChanged: _onSearch,
                          height: 50,
                          borderRadius: 25,
                          backgroundColor: Colors.white,
                          iconColor: AppColors.vert,
                          hintColor: Colors.grey,
                        ),

                        const SizedBox(height: 16),

                        // Filtres par catégorie
                        ListeDesFiltres(
                          options: _categories,
                          selectedOption: _selectedCategory,
                          onOptionSelected: _onCategorySelected,
                          height: 50,
                          showMoreButton: true,
                        ),

                        const SizedBox(height: 16),

                        // En-tête de la liste des produits
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Produits disponibles (${_filteredProducts.length})',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.vert,
                              ),
                            ),
                            // Indicateur de filtrage
                            if (_selectedCategory != 'Tous' ||
                                _searchQuery.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.vert.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.filter_list,
                                      size: 16,
                                      color: AppColors.vert,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Filtré',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.vert,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Liste des produits
                        Expanded(
                          child: _isLoading
                              ? Center(
                                  child: CircularProgressIndicator(
                                  color: AppColors.orange,
                                ))
                              : _filteredProducts.isEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.search_off,
                                            size: 64,
                                            color: Colors.grey.shade400,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'Aucun produit trouvé',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          if (_selectedCategory != 'Tous' ||
                                              _searchQuery.isNotEmpty)
                                            TextButton(
                                              onPressed: () {
                                                setState(() {
                                                  _selectedCategory = 'Tous';
                                                  _searchQuery = '';
                                                  _searchController.clear();
                                                  _updateFilteredProducts();
                                                });
                                              },
                                              child: const Text(
                                                  'Réinitialiser les filtres'),
                                            ),
                                        ],
                                      ),
                                    )
                                  : GridView.builder(
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        childAspectRatio: 3,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                      ),
                                      itemCount: _filteredProducts.length,
                                      itemBuilder: (context, index) {
                                        final product =
                                            _filteredProducts[index];
                                        return _buildProductCard(product);
                                      },
                                    ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Section droite - Panier
                Expanded(
                  flex: 2,
                  child: ModelPanierVente(
                    produits: _cartProducts,
                    onAjoutProduit: (product) {
                      // Cast et vérification en une seule étape
                      if (product is ModelProduitVentes) {
                        setState(() {
                          // Vérifier si le produit existe déjà
                          final index = _cartProducts.indexWhere(
                              (item) => item?.idProduit == product.idProduit);

                          if (index >= 0 && _cartProducts[index] != null) {
                            // Le produit existe, mettre à jour sa quantité
                            final existingProduct = _cartProducts[index];
                            _onQuantityChanged(
                                existingProduct,
                                existingProduct.qteProduit +
                                    product.qteProduit);
                          } else {
                            // Le produit n'existe pas, l'ajouter
                            _cartProducts.add(product);
                          }
                        });
                      }
                    },
                    totalVente: _cartProducts.fold(0,
                        (total, product) => total + product.prixTotalProduit),
                    onQuantityChanged: _onQuantityChanged,
                    onRemoveProduct: _onRemoveProduct,
                    onEnregistrerVente: _onEnregistrerVente,
                    nomVendeur: vendeurNom,
                    idVendeur: vendeurId,
                    idMagasin: _currentMagasinId ?? '',
                  ),
                )
              ],
            ),
          ),
        ),

        // Indicateur de chargement global
      ],
    );
  }

  // Widget pour la carte produit
  Widget _buildProductCard(ProduitMagasin product) {
    // Obtenir le prix de vente le plus récent
    num prixVente = 0;
    if (product.prixVente.isNotEmpty) {
      // Trier les prix par date (du plus récent au plus ancien)
      final prixTriesParDate =
          List<Map<String, dynamic>>.from(product.prixVente)
            ..sort((a, b) {
              // Handle null values in the comparison
              final dateA = a['dateEntreeVigueur'];
              final dateB = b['dateEntreeVigueur'];

              // If both are null, consider them equal
              if (dateA == null && dateB == null) return 0;
              // Null values come last when sorting (considering them as "oldest")
              if (dateA == null) return 1;
              if (dateB == null) return -1;

              // Safe cast now that we know they're not null
              return (dateB as Timestamp).compareTo(dateA as Timestamp);
            });

      prixVente = prixTriesParDate.first['prixVente'] ?? 0;
    }
    final formattedPrice = _prixUtils.formatPrice(prixVente.toDouble());
    final stock = product.qte;
    final unite = product.unite;

    // Déterminer si le stock est faible (à adapter selon vos besoins)
    final isLowStock = stock <= 5; // Exemple: stock critique à 5 unités

    // Utiliser notre nouvelle méthode pour obtenir l'icône appropriée
    IconData categoryIcon = getCategoryIcon(product.categorie);
    Color categoryColor = _prixUtils.getCategoryColor(product.categorie);

    return InkWell(
      onTap: () => _onProductTap(product),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Icône de catégorie
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  categoryIcon,
                  size: 18,
                  color: categoryColor,
                ),
              ),
              const SizedBox(width: 12),

              // Informations du produit
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      product.nomProduit,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        // Prix
                        Text(
                          '$formattedPrice FCFA',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.vert,
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Stock
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isLowStock
                                ? Colors.red.withOpacity(0.1)
                                : Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Stock: $stock $unite',
                            style: TextStyle(
                              fontSize: 12,
                              color: isLowStock
                                  ? Colors.red
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Bouton d'ajout
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.add,
                    size: 18,
                  ),
                  color: AppColors.vert,
                  padding: EdgeInsets.zero,
                  onPressed: () => _onProductTap(product),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
