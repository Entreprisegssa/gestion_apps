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

class Sortiescom2Ordi extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;
  const Sortiescom2Ordi({super.key, required this.userData, required this.magasinId});

  @override
  State<Sortiescom2Ordi> createState() => _Sortiescom2OrdiState();
}

class _Sortiescom2OrdiState extends State<Sortiescom2Ordi> {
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

  // Liste des produits dans le panier de sortie
  List<Map<String, dynamic>> _produitsSelectionnes = [];

  // État de chargement
  bool _isLoading = false;
  bool _isLoadingProduits = false;

  // Données utilisateur
  Map<String, dynamic> _userData = {};
  String? _userId;
  String? _userName;
  
  // Données magasin
  String? _magasinId;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    _initializeUserData();
    _chargerProduitsEnStock(); // Charger directement les produits du magasin
    _searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearch);
    _searchController.dispose();
    super.dispose();
  }

  // Initialiser les données utilisateur
  void _initializeUserData() {
    _userData = widget.userData!;
    _magasinId = widget.magasinId;

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('🏪 Gestion initialisée pour magasin ID: $_magasinId');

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
      if (widget.magasinId != null) {
        _produitsEnStock = await _sortieService.getProduitsEnStockByMagasin(
          idMagasin: widget.magasinId!,
        );

        print('🏪 Produits en stock chargés pour magasin ${widget.magasinId}: ${_produitsEnStock.length}');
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
      print('❌ Erreur lors du chargement des produits pour magasin ${widget.magasinId}: $e');
      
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

  // Ajouter un produit au panier de sortie
  void _onProductTap(StockProduitcom2 produit) {
    // Vérifier si le produit est déjà dans le panier
    final index = _produitsSelectionnes.indexWhere((item) =>
        (item['produit'] as StockProduitcom2).idProduit == produit.idProduit);

    if (index >= 0) {
      // Le produit existe déjà, incrémenter la quantité
      final quantiteActuelle = _produitsSelectionnes[index]['quantite'] as num;
      final nouvelleQuantite = quantiteActuelle + 1;

      if (nouvelleQuantite <= produit.quantiteEnStock) {
        setState(() {
          _produitsSelectionnes[index]['quantite'] = nouvelleQuantite;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Stock insuffisant. Maximum disponible: ${produit.quantiteEnStock}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      // Nouveau produit, l'ajouter avec quantité 1
      if (produit.quantiteEnStock > 0) {
        setState(() {
          _produitsSelectionnes.add({
            'produit': produit,
            'quantite': 1,
          });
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
    final index = _produitsSelectionnes.indexWhere((item) =>
        (item['produit'] as StockProduitcom2).idProduit == produit.idProduit);

    if (index >= 0) {
      if (newQuantity <= 0) {
        setState(() {
          _produitsSelectionnes.removeAt(index);
        });
      } else if (newQuantity <= produit.quantiteEnStock) {
        setState(() {
          _produitsSelectionnes[index]['quantite'] = newQuantity;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Stock insuffisant. Maximum disponible: ${produit.quantiteEnStock}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Supprimer un produit du panier
  void _onRemoveProduct(StockProduitcom2 produit) {
    setState(() {
      _produitsSelectionnes.removeWhere((item) =>
          (item['produit'] as StockProduitcom2).idProduit ==
          produit.idProduit);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${produit.nomProduit} supprimé du panier'),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // Créer une sortie
  void _onCreateSortie() {
    // Vider le panier et rafraîchir l'état
    setState(() {
      _produitsSelectionnes.clear();
    });
    
    // Rafraîchir les produits en stock
    _chargerProduitsEnStock();
    
    // Message de confirmation
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sortie créée avec succès !'),
          backgroundColor: AppColors.vert,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // Contenu principal
                Expanded(
                  child: Row(
                    children: [
                      // Section gauche - Recherche, filtres et produits
                      Expanded(
                        flex: 6,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4, right: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 20),

                              // En-tête du magasin
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.vert.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.vert.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.store,
                                      color: AppColors.vert,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Magasin de sortie',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: AppColors.vert,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _nomMagasin ?? widget.magasinId ?? 'Magasin Inconnu',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Champ de recherche et filtre
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 700,
                                      child: ModelChampsDeRecherche(
                                        controller: _searchController,
                                        hintText:
                                            'Rechercher un produit dans le magasin ${_nomMagasin ?? widget.magasinId}...',
                                        onChanged: (query) => _onSearch(),
                                        height: 50,
                                        borderRadius: 8,
                                        backgroundColor: Colors.white,
                                        iconColor: AppColors.vert,
                                        hintColor: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    FiltreSimple(
                                      options: _categories,
                                      selectedOption: _selectedCategory,
                                      onOptionSelected: _onCategorySelected,
                                      iconColor: AppColors.vert,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // En-tête de la liste des produits
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Produits en stock (${_produitsFiltres.length}) - ${_nomMagasin ?? widget.magasinId}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                  // Indicateur de filtrage
                                  if (_selectedCategory != 'Tous' ||
                                      _searchQuery.isNotEmpty)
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
                                          Icon(Icons.filter_list,
                                              size: 16, color: AppColors.orange),
                                          const SizedBox(width: 4),
                                          Text('Filtré',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.orange)),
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
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            CircularProgressIndicator(
                                                color: AppColors.orange),
                                            const SizedBox(height: 16),
                                            Text(
                                              'Chargement des produits du magasin ${_nomMagasin ?? widget.magasinId}...',
                                              style: TextStyle(
                                                  color: AppColors.orange),
                                            ),
                                          ],
                                        ),
                                      )
                                    : _produitsFiltres.isEmpty
                                        ? Center(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.inventory_outlined,
                                                    size: 64,
                                                    color: Colors.grey.shade400),
                                                const SizedBox(height: 16),
                                                Text(
                                                  'Aucun produit en stock trouvé',
                                                  style: TextStyle(
                                                      fontSize: 16,
                                                      color:
                                                          Colors.grey.shade600),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  'dans le magasin ${_nomMagasin ?? widget.magasinId}',
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          Colors.grey.shade500),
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
                      ),

                      // Section droite - Panier de sortie
                      Expanded(
                        flex: 2,
                        child: PanierSortiecom2(
                          produitsSelectionnes: _produitsSelectionnes,
                          onQuantityChanged: _onQuantityChanged,
                          onRemove: _onRemoveProduct,
                          onCreateSortie: _onCreateSortie,
                          nomUtilisateur: _userName ?? 'Utilisateur',
                          idUtilisateur: _userId ?? '',
                          magasinId: widget.magasinId ?? '',
                          userData: _userData,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Indicateur de chargement global
        if (_isLoading)
          Container(
            color: Colors.black.withOpacity(0.3),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppColors.orange),
                    const SizedBox(height: 16),
                    Text(
                      'Traitement en cours...',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Magasin: ${_nomMagasin ?? widget.magasinId}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}