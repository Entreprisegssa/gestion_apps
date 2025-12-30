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
  final TextEditingController _searchController = TextEditingController();
  final GestionnaireProduitsMagasin _gestionnaireProduits =
      GestionnaireProduitsMagasin();
  final _prixUtils = PrixUtils();
  final _serviceVente = ServiceVente();
  final _iconesManager = IconesProduitsForestiersPulverisation();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _selectedCategory = 'Tous';
  String _magasinNom = 'Magasin';
  String _searchQuery = '';
  List<ProduitMagasin> _produits = [];
  List<ProduitMagasin> _filteredProducts = [];
  List<String> _categories = ['Tous'];
  Map<String, IconData> _categoryIcons = {};
  List<ModelProduitVentes> _cartProducts = [];
  bool _isLoading = false;
  String? _currentMagasinId;
  Map<String, dynamic> _userData = {};

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _isVendeur = false;
  bool _isGerant = false;

  void _verifierRole() async {
    try {
      var profilResult = await _profilService.getCurrentUserProfile();

      if (profilResult['success'] &&
          profilResult['data'] != null &&
          profilResult['data']['roleFlags'] != null) {
        _roleFlags = Map<String, bool>.from(profilResult['data']['roleFlags']);
      } else {
        _roleFlags = {'isAdmin': false, 'isGerant': false, 'isVendeur': false};
      }

      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
        _isVendeur = _roleFlags['isVendeur'] ?? false;
      });
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
    }
  }

  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Vous n\'avez pas les droits pour effectuer cette action',
        ),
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

  Future<void> _initUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      firebase_auth.User? currentUser =
          firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Veuillez vous connecter pour accéder à cette fonctionnalité',
            ),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }

      DocumentSnapshot userDoc = await _firestore
          .collection('appsusers')
          .doc(currentUser.uid)
          .get();

      _userData = userDoc.data() as Map<String, dynamic>;

      String? magasinId = _userData['currentMagasinId'];

      if (magasinId == null || magasinId.isEmpty) {
        magasinId = _userData['magasinId'];
      }

      if (magasinId == null || magasinId.isEmpty) {
        if (_userData.containsKey('magasins') &&
            _userData['magasins'] is List &&
            (_userData['magasins'] as List).isNotEmpty) {
          var magasins = _userData['magasins'] as List;
          if (magasins[0] is String) {
            magasinId = magasins[0];
          } else if (magasins[0] is Map) {
            magasinId = magasins[0]['id'];
          }
        }
      }

      _currentMagasinId = magasinId;
      print('MagasinId trouvé: $_currentMagasinId');

      if (_currentMagasinId == null || _currentMagasinId!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Aucun magasin associé à votre compte. Veuillez contacter un administrateur.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        await _fetchMagasinInfo(_currentMagasinId!);
        _initCategoryIcons();
        await _chargerProduits(_currentMagasinId!);
      }
    } catch (e) {
      print('Erreur lors de l\'initialisation des données utilisateur: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _fetchMagasinInfo(String magasinId) async {
    try {
      DocumentSnapshot magasinDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .get();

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

  void _initCategoryIcons() {
    _categoryIcons = {'Tous': Icons.category};

    final categories = _iconesManager.getCategories();
    for (var category in categories) {
      final icones = _iconesManager.getIconesByCategorie(category);
      if (icones.isNotEmpty) {
        _categoryIcons[category] = icones.first.icone;
      }
    }
  }

  Future<void> _chargerProduits(String magasinId) async {
    try {
      _produits = await _gestionnaireProduits.getProduitsMagasin(magasinId);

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

  void _updateFilteredProducts() {
    if (_searchQuery.isEmpty && _selectedCategory == 'Tous') {
      _filteredProducts = List.from(_produits);
    } else {
      _filteredProducts = _produits.where((produit) {
        bool matchCategory =
            _selectedCategory == 'Tous' ||
            produit.categorie == _selectedCategory;
        bool matchSearch =
            _searchQuery.isEmpty ||
            produit.nomProduit.toLowerCase().contains(
              _searchQuery.toLowerCase(),
            ) ||
            produit.reference.toLowerCase().contains(
              _searchQuery.toLowerCase(),
            );
        return matchCategory && matchSearch;
      }).toList();
    }
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
      _updateFilteredProducts();
    });
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      _updateFilteredProducts();
    });
  }

  IconData getCategoryIcon(String category) {
    if (_categoryIcons.containsKey(category)) {
      return _categoryIcons[category]!;
    }

    IconData? iconData = _iconesManager.findSimilarIcon(category);
    _categoryIcons[category] = iconData;

    return iconData;
  }

  void _onProductTap(ProduitMagasin product) {
    bool canEdit = _isAdmin || _isGerant || _isVendeur;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    num prixVente = 0;
    if (product.prixVente.isNotEmpty) {
      final prixTriesParDate =
          List<Map<String, dynamic>>.from(product.prixVente)..sort((a, b) {
            final dateA = a['dateEntreeVigueur'];
            final dateB = b['dateEntreeVigueur'];

            if (dateA == null && dateB == null) return 0;
            if (dateA == null) return 1;
            if (dateB == null) return -1;

            return (dateB as Timestamp).compareTo(dateA as Timestamp);
          });

      if (prixTriesParDate.isNotEmpty &&
          prixTriesParDate.first['prixVente'] != null) {
        prixVente = prixTriesParDate.first['prixVente'];
      }
    }

    List<ModelProduitVentes> newCartProducts = [];
    bool productExists = false;

    for (var cartProduct in _cartProducts) {
      if (cartProduct.idProduit == product.idProduit) {
        var updatedProduct = ModelProduitVentes(
          idProduit: cartProduct.idProduit,
          nomProduit: cartProduct.nomProduit,
          qteProduit: cartProduct.qteProduit + 1,
          prixVente: cartProduct.prixVente,
          prixTotalProduit:
              (cartProduct.qteProduit + 1) * cartProduct.prixVente,
          unite: cartProduct.unite,
        );
        newCartProducts.add(updatedProduct);
        productExists = true;
      } else {
        newCartProducts.add(cartProduct);
      }
    }

    if (!productExists) {
      num? prixAchat;
      if (product.prixAchat.isNotEmpty) {
        final prixAchatTriesParDate =
            List<Map<String, dynamic>>.from(product.prixAchat)..sort((a, b) {
              final dateA = a['dateEntreeVigueur'];
              final dateB = b['dateEntreeVigueur'];

              if (dateA == null && dateB == null) return 0;
              if (dateA == null) return 1;
              if (dateB == null) return -1;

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

    setState(() {
      _cartProducts = newCartProducts;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.nomProduit} ajouté au panier'),
        backgroundColor: AppColors.vert,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _onQuantityChanged(ModelProduitVentes product, num newQuantity) {
    final newCartProducts = List<ModelProduitVentes>.from(_cartProducts);

    final index = newCartProducts.indexWhere(
      (item) => item.idProduit == product.idProduit,
    );

    if (index >= 0) {
      newCartProducts[index].qteProduit = newQuantity;
      newCartProducts[index].prixTotalProduit =
          newQuantity * newCartProducts[index].prixVente;
    }

    setState(() {
      _cartProducts = newCartProducts;
    });
  }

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

    if (_currentMagasinId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vous devez être dans un magasin pour effectuer une vente',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (vente.montantVerse < vente.totalVente) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Le montant versé est insuffisant. Minimum requis: ${vente.totalVente} FCFA',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    Map<String, dynamic> userDataModifie = Map.from(_userData);
    userDataModifie['isAffectedToMagasin'] = true;
    userDataModifie['affecterMagasin'] = true;
    userDataModifie['currentMagasinId'] = _currentMagasinId;

    try {
      final result = await _serviceVente.realiserVente(
        magasinId: vente.idMagasin,
        produits: vente.produits,
        montantVerse: vente.montantVerse,
        userData: userDataModifie,
        idClient: vente.idClient,
        nomClient: vente.nomClient,
        contactClient: vente.contactClient,
      );

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: AppColors.vert,
          ),
        );

        setState(() {
          _cartProducts = [];
        });

        await Future.delayed(Duration(milliseconds: 500));
        await _chargerProduits(_currentMagasinId!);
      } else {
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
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendeurId = _userData['id'] ?? '';
    final vendeurNom = _userData['nom'] ?? 'Vendeur';
    final magasinNom = _magasinNom;

    return Stack(
      children: [
        Scaffold(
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
                                  horizontal: 10,
                                  vertical: 4,
                                ),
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

                        ListeDesFiltres(
                          options: _categories,
                          selectedOption: _selectedCategory,
                          onOptionSelected: _onCategorySelected,
                          height: 50,
                          showMoreButton: true,
                        ),

                        const SizedBox(height: 16),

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
                            if (_selectedCategory != 'Tous' ||
                                _searchQuery.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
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

                        Expanded(
                          child: _isLoading
                              ? Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.orange,
                                  ),
                                )
                              : _filteredProducts.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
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
                                            'Réinitialiser les filtres',
                                          ),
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
                                    final product = _filteredProducts[index];
                                    return _buildProductCard(product);
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Section droite - Panier avec support client
                Expanded(
                  flex: 2,
                  child: ModelPanierVente(
                    produits: _cartProducts,
                    onAjoutProduit: (product) {
                      if (product is ModelProduitVentes) {
                        setState(() {
                          final index = _cartProducts.indexWhere(
                            (item) => item?.idProduit == product.idProduit,
                          );

                          if (index >= 0 && _cartProducts[index] != null) {
                            final existingProduct = _cartProducts[index];
                            _onQuantityChanged(
                              existingProduct,
                              existingProduct.qteProduit + product.qteProduit,
                            );
                          } else {
                            _cartProducts.add(product);
                          }
                        });
                      }
                    },
                    totalVente: _cartProducts.fold(
                      0,
                      (total, product) => total + product.prixTotalProduit,
                    ),
                    onQuantityChanged: _onQuantityChanged,
                    onRemoveProduct: _onRemoveProduct,
                    onEnregistrerVente: _onEnregistrerVente,
                    nomVendeur: vendeurNom,
                    idVendeur: vendeurId,
                    idMagasin: _currentMagasinId ?? '',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(ProduitMagasin product) {
    num prixVente = 0;
    if (product.prixVente.isNotEmpty) {
      final prixTriesParDate =
          List<Map<String, dynamic>>.from(product.prixVente)..sort((a, b) {
            final dateA = a['dateEntreeVigueur'];
            final dateB = b['dateEntreeVigueur'];

            if (dateA == null && dateB == null) return 0;
            if (dateA == null) return 1;
            if (dateB == null) return -1;

            return (dateB as Timestamp).compareTo(dateA as Timestamp);
          });

      prixVente = prixTriesParDate.first['prixVente'] ?? 0;
    }
    final formattedPrice = _prixUtils.formatPrice(prixVente.toDouble());
    final stock = product.qte;
    final unite = product.unite;

    final isLowStock = stock <= 5;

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
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(categoryIcon, size: 18, color: categoryColor),
              ),
              const SizedBox(width: 12),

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
                        Text(
                          '$formattedPrice FCFA',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.vert,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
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

              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: const Icon(Icons.add, size: 18),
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
