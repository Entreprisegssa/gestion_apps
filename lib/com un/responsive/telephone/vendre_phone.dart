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

class VendrePhone extends StatefulWidget {
  const VendrePhone({super.key});

  @override
  State<VendrePhone> createState() => _VendrePhoneState();
}

class _VendrePhoneState extends State<VendrePhone> {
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

  // Gestionnaire de panier avec ValueNotifier
  final ValueNotifier<List<ModelProduitVentes>> cartNotifier =
      ValueNotifier([]);
  final ValueNotifier<num> _totalNotifier = ValueNotifier(0);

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
        // Récupérer les informations du magasin
        await _fetchMagasinInfo(_currentMagasinId!);

        // Initialiser le map des icônes de catégories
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

    // Créer une nouvelle liste
    final newList = List.from(cartNotifier.value);

    // Vérifier si le produit est déjà dans le panier
    final index =
        newList.indexWhere((item) => item.idProduit == product.idProduit);

    if (index >= 0) {
      // Mettre à jour la quantité si le produit existe déjà
      final updatedProduct = ModelProduitVentes(
        idProduit: newList[index].idProduit,
        nomProduit: newList[index].nomProduit,
        qteProduit: newList[index].qteProduit + 1,
        prixVente: newList[index].prixVente,
        prixTotalProduit:
            (newList[index].qteProduit + 1) * newList[index].prixVente,
        unite: newList[index].unite,
        prixAchat: newList[index].prixAchat,
      );
      newList[index] = updatedProduct;
    } else {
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

      // Ajouter le nouveau produit
      final newProduct = ModelProduitVentes(
        idProduit: product.idProduit,
        nomProduit: product.nomProduit,
        prixTotalProduit: prixVente,
        unite: product.unite,
        qteProduit: 1,
        prixVente: prixVente,
        prixAchat: prixAchat,
      );
      newList.add(newProduct);
    }

    // Mettre à jour le panier
    cartNotifier.value = newList.cast<ModelProduitVentes>();

    // Mettre à jour le total
    _updateTotal(cartNotifier.value);

    // Afficher un message de confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.nomProduit} ajouté au panier'),
        backgroundColor: AppColors.vert,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // Mettre à jour le total du panier
  void _updateTotal(List<ModelProduitVentes> produits) {
    _totalNotifier.value =
        produits.fold(0, (sum, product) => sum + product.prixTotalProduit);
  }

  // Modifier la quantité d'un produit dans le panier
  void _onQuantityChanged(ModelProduitVentes product, num newQuantity) {
    final newList = List.from(cartNotifier.value);
    final index =
        newList.indexWhere((item) => item.idProduit == product.idProduit);

    if (index >= 0) {
      final updatedProduct = ModelProduitVentes(
        idProduit: product.idProduit,
        nomProduit: product.nomProduit,
        qteProduit: newQuantity,
        prixVente: product.prixVente,
        prixTotalProduit: newQuantity * product.prixVente,
        unite: product.unite,
        prixAchat: product.prixAchat,
      );
      newList[index] = updatedProduct;
      cartNotifier.value = newList.cast<ModelProduitVentes>();
      _updateTotal(cartNotifier.value);
    }
  }

  // Supprimer un produit du panier
  void _onRemoveProduct(ModelProduitVentes product) {
    cartNotifier.value = cartNotifier.value
        .where((p) => p.idProduit != product.idProduit)
        .toList();
    _updateTotal(cartNotifier.value);
  }

  void _onEnregistrerVente(Ventes vente) async {
    bool canEdit = _isAdmin || _isGerant || _isVendeur;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }
    // Capturer le contexte actuel explicitement au début de la fonction
    final BuildContext currentContext = context;

    // Vérifier si l'utilisateur est connecté à un magasin
    if (_currentMagasinId == null) {
      ScaffoldMessenger.of(currentContext).showSnackBar(
        const SnackBar(
          content:
              Text('Vous devez être dans un magasin pour effectuer une vente'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Vérifier si le montant versé est suffisant
    if (vente.montantVerse < vente.totalVente) {
      ScaffoldMessenger.of(currentContext).showSnackBar(
        SnackBar(
          content: Text(
              'Le montant versé est insuffisant. Minimum requis: ${vente.totalVente} FCFA'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    // Préparer les données utilisateur
    Map<String, dynamic> userDataModifie = Map.from(_userData);
    userDataModifie['isAffectedToMagasin'] = true;
    userDataModifie['affecterMagasin'] = true;
    userDataModifie['currentMagasinId'] = _currentMagasinId;

    try {
      // Réaliser la vente
      final result = await _serviceVente.realiserVente(
        magasinId: vente.idMagasin,
        produits: vente.produits,
        montantVerse: vente.montantVerse,
        userData: userDataModifie,
      );

      if (result['success']) {
        // Réinitialiser le panier et le total
        cartNotifier.value = [];
        _totalNotifier.value = 0;

        // Étape cruciale: fermer le dialogue explicitement
        if (mounted) {
          // Forcer la fermeture du dialogue en utilisant Navigator.of
          Navigator.of(currentContext, rootNavigator: true).pop();

          // Afficher le message de succès
          ScaffoldMessenger.of(currentContext).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: AppColors.vert,
            ),
          );
        }

        // Attendre un peu avant de recharger les produits
        await Future.delayed(Duration(milliseconds: 500));

        if (!mounted) return;

        // Recharger les produits
        await _chargerProduits(_currentMagasinId!);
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
      print('Erreur lors de l\'enregistrement de la vente: $e');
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

  void _showCartPanel() {
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      barrierDismissible:
          true, // Permettre la fermeture en tapant à l'extérieur
      builder: (BuildContext dialogContext) => Stack(
        // Utiliser dialogContext ici
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(dialogContext), // Utiliser dialogContext
            child: Container(color: Colors.transparent),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: Material(
              child: Container(
                // Pleine largeur pour le mobile
                width: MediaQuery.of(dialogContext).size.width * 0.95,
                color: Colors.white,
                child: ValueListenableBuilder<List<ModelProduitVentes>>(
                  valueListenable: cartNotifier,
                  builder: (context, produits, _) {
                    // Mettre à jour le total à chaque changement de liste
                    _updateTotal(produits);
                    return ValueListenableBuilder<num>(
                      valueListenable: _totalNotifier,
                      builder: (context, total, __) {
                        return ModelPanierVente(
                          produits: produits,
                          totalVente: total,
                          onAjoutProduit: (product) {
                            // TODO: Implement the logic for adding a product
                            print(
                                'Product added: ${(product as ModelProduitVentes).nomProduit}');
                          },
                          onQuantityChanged: _onQuantityChanged,
                          onRemoveProduct: _onRemoveProduct,
                          onEnregistrerVente: (vente) {
                            // Ici, utilisez le contexte du dialogue
                            _onEnregistrerVente(vente as Ventes);
                          },
                          nomVendeur: _userData['nom'] ?? 'Vendeur',
                          idVendeur: _userData['id'] ?? '',
                          idMagasin: _currentMagasinId ?? '',
                        );
                      },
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
                          'Nouvelle Vente',
                          style: TextStyle(
                            fontSize: 22, // Un peu plus petit que sur tablette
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
                                _magasinNom,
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
                          fontSize: 16, // Un peu plus petit que sur tablette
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
          ],
        ),
      ),
      floatingActionButton: ValueListenableBuilder<List<ModelProduitVentes>>(
        valueListenable: cartNotifier,
        builder: (context, produits, _) {
          // Compte le nombre de produits uniques
          final uniqueProductCount = produits.length;

          return FloatingActionButton(
            onPressed: _showCartPanel,
            backgroundColor: AppColors.vert,
            child: Stack(
              children: [
                const Icon(
                  Icons.shopping_cart,
                  color: AppColors.blanc,
                ),
                if (uniqueProductCount > 0)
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
                        uniqueProductCount.toString(),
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
                              fontSize: 10,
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
