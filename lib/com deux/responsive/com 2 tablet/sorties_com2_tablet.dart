import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_categoriecom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/donnees_produits_magasincom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_sorties.dart';
import 'package:gestion_apps/com%20deux/model_com2/panier_sortie_com2.dart';
import 'package:gestion_apps/com%20deux/model_com2/widget_produit_sortie_stock.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/variable/couleur.dart';

class SortiesCom2Tablet extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;
  
  const SortiesCom2Tablet({
    super.key, 
    required this.userData, 
    required this.magasinId
  });

  @override
  State<SortiesCom2Tablet> createState() => _SortiesCom2TabletState();
}

class _SortiesCom2TabletState extends State<SortiesCom2Tablet> {
  // Controller pour le champ de recherche
  final TextEditingController _searchController = TextEditingController();

  // Services
  final ServiceSortieProduitscom2 _sortieService = ServiceSortieProduitscom2();
  final com2CategoriesService _categoriesService = com2CategoriesService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // État pour la catégorie sélectionnée
  String _selectedCategory = 'Tous';

  // État pour la recherche
  String _searchQuery = '';

  // Liste des produits en stock
  List<StockProduitcom2> _produitsEnStock = [];

  // Liste filtrée des produits
  List<StockProduitcom2> _produitsFiltres = [];

  // Liste des catégories
  List<String> _categories = ['Tous'];

  // Notifier pour le panier - adaptation tablette
  final ValueNotifier<List<Map<String, dynamic>>> _panierNotifier =
      ValueNotifier([]);

  // Notifier pour le total des quantités
  final ValueNotifier<num> _quantiteTotaleNotifier = ValueNotifier(0);

  // État de chargement
  bool _isLoading = false;
  bool _isLoadingProduits = false;

  // Données utilisateur et magasin
  Map<String, dynamic> _userData = {};
  String? _userId;
  String? _userName;
  String? _magasinId;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    _initializeUserData();
    _chargerProduitsEnStock();
    _searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearch);
    _searchController.dispose();
    _panierNotifier.dispose();
    _quantiteTotaleNotifier.dispose();
    super.dispose();
  }

  // Initialiser les données utilisateur
  void _initializeUserData() {
    _userData = widget.userData;
    _magasinId = widget.magasinId;

    if (_userData.isNotEmpty) {
      _userId = _userData['userId'] ?? _userData['id'];
      _userName = _userData['nom'] ?? _userData['name'] ?? 'Utilisateur';
    }

    print('🏪 Sorties tablette initialisées pour magasin ID: $_magasinId');

    // Chargement asynchrone du nom en arrière-plan
    _loadMagasinName();
  }

  // Méthode pour charger le nom du magasin
  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        print('❌ Erreur récupération nom magasin: $e');
        _nomMagasin = 'Magasin $_magasinId';
        if (mounted) {
          setState(() {});
        }
      }
    } else {
      _nomMagasin = 'Magasin Inconnu';
      if (mounted) {
        setState(() {});
      }
    }
  }

  // Charger les produits en stock du magasin
  Future<void> _chargerProduitsEnStock() async {
    if (!mounted) return;
    
    setState(() {
      _isLoadingProduits = true;
    });

    try {
      if (_magasinId != null) {
        _produitsEnStock = await _sortieService.getProduitsEnStockByMagasin(
          idMagasin: _magasinId!,
        );

        print('🏪 Produits en stock chargés pour magasin $_magasinId: ${_produitsEnStock.length}');
      } else {
        _produitsEnStock = [];
        print('⚠️ Aucun magasin spécifié pour charger les produits');
      }

      // Extraire les catégories uniques
      Set<String> categoriesSet = {'Tous'};
      for (var produit in _produitsEnStock) {
        if (produit.categorieNom != null && produit.categorieNom!.isNotEmpty) {
          categoriesSet.add(produit.categorieNom!);
        }
      }

      if (mounted) {
        setState(() {
          _categories = categoriesSet.toList();
          _updateFilteredProducts();
        });
      }

      print('✅ Produits en stock chargés: ${_produitsEnStock.length}');
    } catch (e) {
      print('❌ Erreur lors du chargement des produits pour magasin $_magasinId: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des produits: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProduits = false;
        });
      }
    }
  }

  // Mettre à jour la liste des produits filtrés
  void _updateFilteredProducts() {
    if (_searchQuery.isEmpty && _selectedCategory == 'Tous') {
      _produitsFiltres = List.from(_produitsEnStock);
    } else {
      _produitsFiltres = _produitsEnStock.where((produit) {
        bool matchCategory = _selectedCategory == 'Tous' ||
            (produit.categorieNom != null &&
                produit.categorieNom == _selectedCategory);
        bool matchSearch = _searchQuery.isEmpty ||
            produit.nomProduit
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()) ||
            (produit.marque != null &&
                produit.marque!
                    .toLowerCase()
                    .contains(_searchQuery.toLowerCase()));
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
  void _onSearch() {
    setState(() {
      _searchQuery = _searchController.text;
      _updateFilteredProducts();
    });
  }

  // Mettre à jour la quantité totale du panier
  void _updateQuantiteTotale(List<Map<String, dynamic>> produits) {
    _quantiteTotaleNotifier.value =
        produits.fold(0, (sum, item) => sum + (item['quantite'] as num));
  }

  // Ajouter un produit au panier de sortie
  void _onProductTap(StockProduitcom2 produit) {
    if (_magasinId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur: Aucun magasin spécifié'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Créer une nouvelle liste
    final newList = List<Map<String, dynamic>>.from(_panierNotifier.value);

    // Vérifier si le produit est déjà dans le panier
    final index = newList.indexWhere((item) =>
        (item['produit'] as StockProduitcom2).idProduit == produit.idProduit);

    if (index >= 0) {
      // Le produit existe déjà, incrémenter la quantité
      final quantiteActuelle = newList[index]['quantite'] as num;
      final nouvelleQuantite = quantiteActuelle + 1;

      if (nouvelleQuantite <= produit.quantiteEnStock) {
        newList[index] = {
          'produit': newList[index]['produit'],
          'quantite': nouvelleQuantite,
        };
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Stock insuffisant. Maximum disponible: ${produit.quantiteEnStock}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    } else {
      // Nouveau produit, l'ajouter avec quantité 1
      if (produit.quantiteEnStock > 0) {
        newList.add({
          'produit': produit,
          'quantite': 1,
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ce produit est en rupture de stock'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    // Mettre à jour le panier
    _panierNotifier.value = newList;
    _updateQuantiteTotale(newList);

    // Afficher un message de confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${produit.nomProduit} ajouté au panier'),
        backgroundColor: AppColors.orange,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // Modifier la quantité d'un produit dans le panier
  void _onQuantityChanged(StockProduitcom2 produit, num newQuantity) {
    final newList = List<Map<String, dynamic>>.from(_panierNotifier.value);
    final index = newList.indexWhere((item) =>
        (item['produit'] as StockProduitcom2).idProduit == produit.idProduit);

    if (index >= 0) {
      if (newQuantity <= 0) {
        newList.removeAt(index);
      } else if (newQuantity <= produit.quantiteEnStock) {
        newList[index] = {
          'produit': newList[index]['produit'],
          'quantite': newQuantity,
        };
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Stock insuffisant. Maximum disponible: ${produit.quantiteEnStock}'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      _panierNotifier.value = newList;
      _updateQuantiteTotale(newList);
    }
  }

  // Supprimer un produit du panier
  void _onRemoveProduct(StockProduitcom2 produit) {
    final newList = List<Map<String, dynamic>>.from(_panierNotifier.value);
    newList.removeWhere((item) =>
        (item['produit'] as StockProduitcom2).idProduit == produit.idProduit);

    _panierNotifier.value = newList;
    _updateQuantiteTotale(newList);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${produit.nomProduit} supprimé du panier'),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // Créer la sortie de stock
  void _onCreateSortie() async {
    final BuildContext currentContext = context;

    if (_magasinId == null) {
      ScaffoldMessenger.of(currentContext).showSnackBar(
        const SnackBar(
          content: Text('Erreur: Aucun magasin spécifié'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_panierNotifier.value.isEmpty) {
      ScaffoldMessenger.of(currentContext).showSnackBar(
        const SnackBar(
          content: Text('Le panier est vide'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Préparer les données des produits pour la sortie
      List<Map<String, dynamic>> produitsARetirer =
          _panierNotifier.value.map((item) {
        final produit = item['produit'] as StockProduitcom2;
        final quantite = item['quantite'] as num;
        return {
          'idProduit': produit.idProduit,
          'quantite': quantite,
          'prixUnitaire': 0,
        };
      }).toList();

      // Créer la sortie via le service
      final result = await _sortieService.creerSortieStock(
        idMagasin: _magasinId!,
        nomMagasin: _nomMagasin ?? '',
        produitsARetirer: produitsARetirer,
        saisiePar: _userName,
        saisieParId: _userId,
        typeSortie: 'sortie_manuelle',
      );

      if (result['success']) {
        // Vider le panier et recharger les produits
        _panierNotifier.value = [];
        _quantiteTotaleNotifier.value = 0;

        // Forcer la fermeture du dialogue
        if (mounted) {
          Navigator.of(currentContext, rootNavigator: true).pop();

          ScaffoldMessenger.of(currentContext).showSnackBar(
            SnackBar(
              content: Text(
                  'Sortie créée avec succès (Code: ${result['codeSortie']})'),
              backgroundColor: AppColors.vert,
            ),
          );
        }

        await Future.delayed(Duration(milliseconds: 500));

        if (!mounted) return;

        // Recharger les produits après sortie réussie
        await _chargerProduitsEnStock();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(currentContext).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('Erreur lors de la création de la sortie: $e');
      if (mounted) {
        ScaffoldMessenger.of(currentContext).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Afficher le panneau du panier (modal tablette - 70% largeur)
  void _showCartPanel() {
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) => Stack(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(dialogContext),
            child: Container(color: Colors.transparent),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: Material(
              child: Container(
                // 70% de largeur pour tablette (entre mobile 95% et desktop fixe)
                width: MediaQuery.of(dialogContext).size.width * 0.5,
                color: Colors.white,
                child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                  valueListenable: _panierNotifier,
                  builder: (context, produits, _) {
                    return PanierSortiecom2(
                      produitsSelectionnes: produits,
                      onQuantityChanged: _onQuantityChanged,
                      magasinId: _magasinId,
                      onRemove: _onRemoveProduct,
                      onCreateSortie: () {
                        // Utilisez le contexte du dialogue
                        _onCreateSortie();
                      },
                      nomUtilisateur: _userName ?? 'Utilisateur',
                      idUtilisateur: _userId ?? '',
                      userData: _userData,
                      showCloseButton: true,
                      onClose: () => Navigator.pop(dialogContext),
                    );
                  },
                ),
              ),
            ),
          ),
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.orange),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre de la page avec info magasin
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Row(
                      children: [
                        Text(
                          'Sorties de Stock',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.store,
                                size: 16,
                                color: AppColors.orange,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _nomMagasin ?? 'Chargement...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.orange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Champ de recherche et filtres
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 500, // Largeur adaptée pour tablette
                          child: ModelChampsDeRecherche(
                            controller: _searchController,
                            hintText: 'Rechercher un produit...',
                            onChanged: (query) => _onSearch(),
                            height: 50,
                            borderRadius: 8,
                            backgroundColor: Colors.white,
                            iconColor: AppColors.vert,
                            hintColor: Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 16),
                        FiltreSimple(
                          options: _categories,
                          selectedOption: _selectedCategory,
                          onOptionSelected: _onCategorySelected,
                          iconColor: AppColors.vert,
                        ),
                      ],
                    ),
                  ),

                  // En-tête de la liste des produits
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Produits en stock (${_produitsFiltres.length})',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.orange,
                        ),
                      ),
                      if (_selectedCategory != 'Tous' || _searchQuery.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.filter_list,
                                size: 16,
                                color: AppColors.orange,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Filtré',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.orange,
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
                    child: _isLoadingProduits
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(
                                  color: AppColors.orange,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Chargement des produits du magasin ${_nomMagasin ?? _magasinId}...',
                                  style: TextStyle(color: AppColors.orange),
                                ),
                              ],
                            ),
                          )
                        : _produitsFiltres.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.inventory_outlined,
                                      size: 64,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Aucun produit en stock trouvé',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'dans le magasin ${_nomMagasin ?? _magasinId}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade500,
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
                                  crossAxisCount: 2, // 2 colonnes pour tablette
                                  childAspectRatio: 3,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: _produitsFiltres.length,
                                itemBuilder: (context, index) {
                                  final produit = _produitsFiltres[index];
                                  return WidgetProduitStockSortiecom2(
                                    produit: produit,
                                    onTap: () => _onProductTap(produit),
                                    primaryColor: AppColors.orange,
                                    showCategorie: true,
                                    showEmplacement: false,
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ValueListenableBuilder<List<Map<String, dynamic>>>(
        valueListenable: _panierNotifier,
        builder: (context, produits, _) {
          final nombreProduits = produits.length;

          return FloatingActionButton(
            onPressed: nombreProduits > 0 ? _showCartPanel : null,
            backgroundColor:
                nombreProduits > 0 ? AppColors.orange : Colors.grey,
            child: Stack(
              children: [
                const Icon(
                  Icons.shopping_cart,
                  color: Colors.white,
                ),
                if (nombreProduits > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        nombreProduits.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}