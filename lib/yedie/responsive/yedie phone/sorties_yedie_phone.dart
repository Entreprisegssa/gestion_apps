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


class SortiesYediePhone extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String? magasinId;
  final String? entrepriseId; // 🆕 NOUVEAU: Ajouter l'ID de l'entreprise
  const SortiesYediePhone(
      {super.key, this.userData, this.magasinId, this.entrepriseId});

  @override
  State<SortiesYediePhone> createState() => _SortiesYediePhoneState();
}

class _SortiesYediePhoneState extends State<SortiesYediePhone> {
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

  // Notifier pour le panier - adaptation mobile
  final ValueNotifier<List<Map<String, dynamic>>> _panierNotifier =
      ValueNotifier([]);

  // Notifier pour le total des quantités
  final ValueNotifier<num> _quantiteTotaleNotifier = ValueNotifier(0);

  // État de chargement
  bool _isLoading = false;
  bool _isLoadingProduits = false;

  // Entreprise sélectionnée
  EntrepriseYedie? _entrepriseSelectionnee;

  // Données utilisateur
  Map<String, dynamic> _userData = {};
  String? _userId;
  String? _userName;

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
    _panierNotifier.dispose();
    _quantiteTotaleNotifier.dispose();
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

  // 🔄 CORRECTION: Charger les produits en stock pour le magasin spécifique
  Future<void> _chargerProduitsEnStock(String idEntreprise) async {
    setState(() {
      _isLoadingProduits = true;
    });

    try {
      // 🔄 CORRECTION: Utiliser la méthode spécifique au magasin
      if (widget.magasinId != null) {
        _produitsEnStock = await _sortieService.getProduitsEnStockByMagasin(
          idEntreprise: idEntreprise,
          idMagasin: widget.magasinId!,
        );

        print(
            '🏪 Produits en stock chargés pour magasin ${widget.magasinId}: ${_produitsEnStock.length}');
      } else {
        // Fallback si pas de magasin spécifié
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

      setState(() {
        _categories = categoriesSet.toList();
        _updateFilteredProducts();
      });

      print('✅ Produits en stock chargés: ${_produitsEnStock.length}');
    } catch (e) {
      print(
          '❌ Erreur lors du chargement des produits pour magasin ${widget.magasinId}: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement des produits: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoadingProduits = false;
      });
    }
  }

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
      _panierNotifier.value = [];
      _quantiteTotaleNotifier.value = 0;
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
  }

  // Mettre à jour la quantité totale du panier
  void _updateQuantiteTotale(List<Map<String, dynamic>> produits) {
    _quantiteTotaleNotifier.value =
        produits.fold(0, (sum, item) => sum + (item['quantite'] as num));
  }

  // Ajouter un produit au panier de sortie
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

    // Créer une nouvelle liste
    final newList = List<Map<String, dynamic>>.from(_panierNotifier.value);

    // Vérifier si le produit est déjà dans le panier
    final index = newList.indexWhere((item) =>
        (item['produit'] as StockProduitYedie).idProduit == produit.idProduit);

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
  void _onQuantityChanged(StockProduitYedie produit, num newQuantity) {
    final newList = List<Map<String, dynamic>>.from(_panierNotifier.value);
    final index = newList.indexWhere((item) =>
        (item['produit'] as StockProduitYedie).idProduit == produit.idProduit);

    if (index >= 0) {
      if (newQuantity <= 0) {
        // Supprimer le produit si la quantité est 0 ou négative
        newList.removeAt(index);
      } else if (newQuantity <= produit.quantiteEnStock) {
        // Mettre à jour la quantité
        newList[index] = {
          'produit': newList[index]['produit'],
          'quantite': newQuantity,
        };
      } else {
        // Quantité trop élevée, afficher une erreur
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
  void _onRemoveProduct(StockProduitYedie produit) {
    final newList = List<Map<String, dynamic>>.from(_panierNotifier.value);
    newList.removeWhere((item) =>
        (item['produit'] as StockProduitYedie).idProduit == produit.idProduit);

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
    // Capturer le contexte actuel explicitement au début de la fonction
    final BuildContext currentContext = context;

    if (_entrepriseSelectionnee == null) {
      ScaffoldMessenger.of(currentContext).showSnackBar(
        const SnackBar(
          content: Text('Aucune entreprise sélectionnée'),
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
        final produit = item['produit'] as StockProduitYedie;
        final quantite = item['quantite'] as num;
        return {
          'idProduit': produit.idProduit,
          'quantite': quantite,
          'prixUnitaire': 0, // Pas de prix pour les sorties Yedie
        };
      }).toList();

      // Créer la sortie via le service
      // 🔄 CORRECTION: Utiliser la méthode avec les paramètres magasin
      final result = await _sortieService.creerSortieStock(
        idEntreprise: _entrepriseSelectionnee!.idEntreprise,
        nomEntreprise: _entrepriseSelectionnee!.nomEntreprise,
        idMagasin: widget.magasinId!, // 🆕 NOUVEAU: Paramètre requis
        nomMagasin: _nomMagasin ?? '', // 🆕 NOUVEAU: Paramètre requis
        produitsARetirer: produitsARetirer,
        saisiePar: _userName,
        saisieParId: _userId,
        typeSortie: 'sortie_manuelle',
      );

      if (result['success']) {
        // Sortie créée avec succès
        if (mounted) {
          ScaffoldMessenger.of(currentContext).showSnackBar(
            SnackBar(
              content: Text(
                  'Sortie créée avec succès (Code: ${result['codeSortie']})'),
              backgroundColor: AppColors.vert,
            ),
          );
        }

        // Vider le panier et recharger les produits
        _panierNotifier.value = [];
        _quantiteTotaleNotifier.value = 0;

        // Attendre un peu avant de recharger les produits
        await Future.delayed(Duration(milliseconds: 500));

        if (!mounted) return;

        // Recharger les produits pour mettre à jour les stocks
        await _chargerProduitsEnStock(_entrepriseSelectionnee!.idEntreprise);
      } else {
        // Erreur lors de la création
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

  // Afficher le panneau du panier (adaptation mobile - pleine largeur)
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
                // Pleine largeur pour le mobile (95% de l'écran)
                width: MediaQuery.of(dialogContext).size.width * 0.95,
                color: Colors.white,
                child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                  valueListenable: _panierNotifier,
                  builder: (context, produits, _) {
                    return PanierSortieYedie(
                      produitsSelectionnes: produits,
                      onQuantityChanged: _onQuantityChanged,
                      magasinId: widget.magasinId,
                      onRemove: _onRemoveProduct,
                      onCreateSortie: () {
                        Navigator.pop(dialogContext); // Fermer le dialogue
                        _onCreateSortie();
                      },
                      nomUtilisateur: _userName ?? 'Utilisateur',
                      idUtilisateur: _userId ?? '',
                      idEntreprise: _entrepriseSelectionnee?.idEntreprise ?? '',
                      nomEntreprise:
                          _entrepriseSelectionnee?.nomEntreprise ?? '',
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Widget de sélection d'entreprise
                WidgetSelectionEntrepriseSortie(
                  entreprises: _entreprises,
                  selectedEntrepriseId: _entrepriseSelectionnee?.idEntreprise,
                  onEntrepriseSelected: _onEntrepriseSelected,
                  primaryColor: AppColors.vert,
                  isLoading: _isLoading,
                ),

                const SizedBox(height: 16),

                // Section produits (visible seulement si entreprise sélectionnée)
                if (_entrepriseSelectionnee != null) ...[
                  // Champ de recherche
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: ModelChampsDeRecherche(
                            controller: _searchController,
                            hintText: 'Rechercher un produit...',
                            onChanged: (query) => _onSearch(),
                            height: 50,
                            borderRadius: 10,
                            backgroundColor: Colors.white,
                            iconColor: AppColors.vert,
                            hintColor: Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 4),

                        // Filtres par catégorie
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
                          fontSize: 16, // Un peu plus petit que sur tablette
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
                            child: CircularProgressIndicator(
                              color: AppColors.orange,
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
                                  crossAxisCount:
                                      1, // Une seule colonne pour mobile
                                  childAspectRatio: 3,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: _produitsFiltres.length,
                                itemBuilder: (context, index) {
                                  final produit = _produitsFiltres[index];
                                  return WidgetProduitStockSortie(
                                    produit: produit,
                                    onTap: () => _onProductTap(produit),
                                    primaryColor: AppColors.orange,
                                    showCategorie: true,
                                    showEmplacement: false,
                                  );
                                },
                              ),
                  ),
                ] else ...[
                  // Message d'invitation à sélectionner une entreprise
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.business_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Sélectionnez une entreprise\npour gérer les sorties',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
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
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          color: AppColors.orange,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Traitement en cours...',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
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
