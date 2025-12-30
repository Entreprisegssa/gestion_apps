import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_categorie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:gestion_apps/yedie/model%20yedie/panier_sortie_yedie.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_produit_sortie_stock.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_selection_entreprise_pour_la_sortie.dart';


class SortiesYedieOrdi extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String? magasinId;
  final String? entrepriseId; // 🆕 NOUVEAU: Ajouter l'ID de l'entreprise
  const SortiesYedieOrdi(
      {super.key, this.userData, this.magasinId, this.entrepriseId});

  @override
  State<SortiesYedieOrdi> createState() => _SortiesYedieOrdiState();
}

class _SortiesYedieOrdiState extends State<SortiesYedieOrdi> {
  // Controller pour le champ de recherche
  final TextEditingController _searchController = TextEditingController();

  // Services
   final ServiceSortieProduitsYedie _sortieService =
      ServiceSortieProduitsYedie();
  final YedieCategoriesService _categoriesService = YedieCategoriesService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // État pour la catégorie sélectionnée
  String _selectedCategory = 'Tous';

  // État pour la recherche
  String _searchQuery = '';

  // Liste des entreprises
  List<EntrepriseYedie> _entreprises = [];

  // Liste des produits en stock
  List<StockProduitYedie> _produitsEnStock = [];

  // Liste filtrée des produits
  List<StockProduitYedie> _produitsFiltres = [];

  // Liste des catégories
  List<String> _categories = ['Tous'];

  // Liste des produits dans le panier de sortie
  List<Map<String, dynamic>> _produitsSelectionnes =
      []; // {produit: StockProduitYedie, quantite: num}

  // État de chargement
  bool _isLoading = false;
  bool _isLoadingProduits = false;

  // Entreprise sélectionnée
  EntrepriseYedie? _entrepriseSelectionnee;

  // Données utilisateur
  Map<String, dynamic> _userData = {};
  String? _userId;
  String? _userName;
  // ===== DONNÉES UTILISATEUR ET MAGASIN =====
  String? _magasinId;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    _initializeUserData();
    _chargerEntreprises();
    _searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearch);
    _searchController.dispose();
    super.dispose();
  } // Initialiser les données utilisateur

  void _initializeUserData() {
    _userData = widget.userData!;
    _magasinId = widget.magasinId; // ✅ ASSIGNATION IMMÉDIATE

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('🏪 Ajustement initialisé pour magasin ID: $_magasinId');

    // ✅ CHARGEMENT ASYNCHRONE DU NOM EN ARRIÈRE-PLAN
    _loadMagasinName();
  }

// 2. NOUVELLE MÉTHODE SÉPARÉE pour charger le nom du magasin
  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {}); // Rafraîchir l'UI avec le nom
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

  // Charger les entreprises
  Future<void> _chargerEntreprises() async {
    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot = await _firestore
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      _entreprises = snapshot.docs
          .map((doc) => EntrepriseYedie.fromMap({
                'idEntreprise': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // Tri par nom
      _entreprises.sort((a, b) => a.nomEntreprise
          .toLowerCase()
          .compareTo(b.nomEntreprise.toLowerCase()));

      setState(() {});
      print('Entreprises chargées: ${_entreprises.length}');
    } catch (e) {
      print('Erreur lors du chargement des entreprises: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement des entreprises: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Charger les produits en stock pour l'entreprise sélectionnée
 
  // Mettre à jour la liste des produits filtrés
  void _updateFilteredProducts() {
    if (_searchQuery.isEmpty && _selectedCategory == 'Tous') {
      // Aucun filtre actif
      _produitsFiltres = List.from(_produitsEnStock);
    } else {
      // Appliquer les filtres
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

  // Gérer la sélection d'une entreprise
  void _onEntrepriseSelected(EntrepriseYedie entreprise) {
    setState(() {
      _entrepriseSelectionnee = entreprise;
      // Réinitialiser les données lors du changement d'entreprise
      _produitsEnStock.clear();
      _produitsFiltres.clear();
      _produitsSelectionnes.clear();
      _categories = ['Tous'];
      _selectedCategory = 'Tous';
      _searchQuery = '';
      _searchController.clear();
    });

    // Charger les produits de cette entreprise
    _chargerProduitsEnStock(entreprise.idEntreprise);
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
  } // Ajouter un produit au panier de sortie

  void _onProductTap(StockProduitYedie produit) {
    if (_entrepriseSelectionnee == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner une entreprise'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Vérifier si le produit est déjà dans le panier
    final index = _produitsSelectionnes.indexWhere((item) =>
        (item['produit'] as StockProduitYedie).idProduit == produit.idProduit);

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
  void _onQuantityChanged(StockProduitYedie produit, num newQuantity) {
    final index = _produitsSelectionnes.indexWhere((item) =>
        (item['produit'] as StockProduitYedie).idProduit == produit.idProduit);

    if (index >= 0) {
      if (newQuantity <= 0) {
        // Supprimer le produit si la quantité est 0 ou négative
        setState(() {
          _produitsSelectionnes.removeAt(index);
        });
      } else if (newQuantity <= produit.quantiteEnStock) {
        // Mettre à jour la quantité
        setState(() {
          _produitsSelectionnes[index]['quantite'] = newQuantity;
        });
      } else {
        // Quantité trop élevée, afficher une erreur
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
  void _onRemoveProduct(StockProduitYedie produit) {
    setState(() {
      _produitsSelectionnes.removeWhere((item) =>
          (item['produit'] as StockProduitYedie).idProduit ==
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

  // 🔧 CORRECTION: Méthode _onCreateSortie avec gestion d'état améliorée

  // 2. Dans SortiesYedieOrdi - Méthode _onCreateSortie corrigée
void _onCreateSortie() {
  // 🔄 CORRECTION: Vider le panier et rafraîchir l'état
  setState(() {
    _produitsSelectionnes.clear();
  });
  
  // 🔄 CORRECTION: Rafraîchir les produits en stock
  if (_entrepriseSelectionnee != null) {
    _chargerProduitsEnStock(_entrepriseSelectionnee!.idEntreprise);
  }
  
  // Message de confirmation (optionnel car déjà affiché dans le panier)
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


// 🔄 CORRECTION: Méthode _chargerProduitsEnStock avec meilleure gestion d'erreur
Future<void> _chargerProduitsEnStock(String idEntreprise) async {
  if (!mounted) return; // 🆕 NOUVEAU: Vérifier si monté
  
  setState(() {
    _isLoadingProduits = true;
  });

  try {
    if (widget.magasinId != null) {
      _produitsEnStock = await _sortieService.getProduitsEnStockByMagasin(
        idEntreprise: idEntreprise,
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

    // 🆕 NOUVEAU: Vérifier si monté avant setState
    if (mounted) {
      setState(() {
        _categories = categoriesSet.toList();
        _updateFilteredProducts();
      });
    }

    print('✅ Produits en stock chargés: ${_produitsEnStock.length}');
  } catch (e) {
    print('❌ Erreur lors du chargement des produits pour magasin ${widget.magasinId}: $e');
    
    // 🆕 NOUVEAU: Vérifier si monté avant afficher l'erreur
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement des produits: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } finally {
    // 🔄 CORRECTION: TOUJOURS arrêter le chargement dans finally
    if (mounted) {
      setState(() {
        _isLoadingProduits = false;
      });
    }
  }
}

  // 🔧 CORRECTION: Méthode _onCreateSortie avec gestion d'état améliorée

// 🔄 CORRECTION: Widget build avec indicateur de chargement amélioré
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
                      // Section gauche - Sélection entreprise, recherche, filtres et produits
                      Expanded(
                        flex: 6,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4, right: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Widget de sélection d'entreprise
                              WidgetSelectionEntrepriseSortie(
                                entreprises: _entreprises,
                                selectedEntrepriseId:
                                    _entrepriseSelectionnee?.idEntreprise,
                                onEntrepriseSelected: _onEntrepriseSelected,
                                primaryColor: AppColors.vert,
                                isLoading: _isLoading,
                              ),

                              const SizedBox(height: 10),

                              // Section produits
                              if (_entrepriseSelectionnee != null) ...[
                                // Champ de recherche
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(8, 4, 8, 4),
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
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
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
                                          color:
                                              AppColors.orange.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.filter_list,
                                                size: 16,
                                                color: AppColors.orange),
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
                                                      color:
                                                          Colors.grey.shade400),
                                                  const SizedBox(height: 16),
                                                  Text(
                                                    'Aucun produit en stock trouvé',
                                                    style: TextStyle(
                                                        fontSize: 16,
                                                        color: Colors
                                                            .grey.shade600),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    'dans le magasin ${_nomMagasin ?? widget.magasinId}',
                                                    style: TextStyle(
                                                        fontSize: 14,
                                                        color: Colors
                                                            .grey.shade500),
                                                  ),
                                                  if (_selectedCategory !=
                                                          'Tous' ||
                                                      _searchQuery.isNotEmpty)
                                                    TextButton(
                                                      onPressed: () {
                                                        setState(() {
                                                          _selectedCategory =
                                                              'Tous';
                                                          _searchQuery = '';
                                                          _searchController
                                                              .clear();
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
                                              itemCount:
                                                  _produitsFiltres.length,
                                              itemBuilder: (context, index) {
                                                final produit =
                                                    _produitsFiltres[index];
                                                return WidgetProduitStockSortie(
                                                  produit: produit,
                                                  onTap: () =>
                                                      _onProductTap(produit),
                                                  primaryColor:
                                                      AppColors.orange,
                                                  showCategorie: true,
                                                  showEmplacement: false,
                                                );
                                              },
                                            ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      // Section droite - Panier de sortie
                      Expanded(
                        flex: 2,
                        child: PanierSortieYedie(
                          produitsSelectionnes: _produitsSelectionnes,
                          onQuantityChanged: _onQuantityChanged,
                          onRemove: _onRemoveProduct,
                          onCreateSortie: _onCreateSortie,
                          nomUtilisateur: _userName ?? 'Utilisateur',
                          idUtilisateur: _userId ?? '',
                          idEntreprise:
                              _entrepriseSelectionnee?.idEntreprise ?? '',
                          nomEntreprise:
                              _entrepriseSelectionnee?.nomEntreprise ?? '',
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

        // 🔄 CORRECTION: Indicateur de chargement global amélioré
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
