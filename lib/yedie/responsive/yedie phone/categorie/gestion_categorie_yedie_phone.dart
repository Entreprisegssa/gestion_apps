import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/categorie/categorie_list.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/categorie/desactiver_categorie_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/categorie/ajouter_categrie_yedie_phone.dart';

class GestionCategorieYediePhone extends StatefulWidget {
  const GestionCategorieYediePhone({super.key});

  @override
  State<GestionCategorieYediePhone> createState() =>
      _GestionCategorieYediePhoneState();
}

class _GestionCategorieYediePhoneState extends State<GestionCategorieYediePhone>
    with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  // Animations
  late AnimationController _fadeController;
  late AnimationController _fabController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _fabSlideAnimation;

  // ===== VARIABLES D'ÉTAT =====
  bool _isLoading = true;
  bool _isLoadingInitial = true;
  String _searchQuery = '';
  String _selectedFilter = 'Toutes';
  List<CategorieProduitYedie> _localCategories = [];
  Map<String, bool> _categoryActiveStatus = {};

  // ===== CONFIGURATION MOBILE =====
  static const int _mobileColumns = 2;

  // Statistiques
  int _totalCategories = 0;
  int _activeCategories = 0;
  int _inactiveCategories = 0;

  @override
  void initState() {
    super.initState();
    print('🔄 GestionCategorieYediePhone - initState()');
    _initializeAnimations();
    _initializeData();
    _searchController.addListener(_onSearchChanged);
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fabController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut));

    _fabSlideAnimation = Tween<double>(begin: 1.5, end: 0.0).animate(
        CurvedAnimation(parent: _fabController, curve: Curves.elasticOut));

    _fadeController.forward();

    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) _fabController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _fabController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  // ===== INITIALISATION DES DONNÉES =====
  Future<void> _initializeData() async {
    setState(() {
      _isLoading = true;
      _isLoadingInitial = true;
    });

    try {
      await _loadCategories();
    } catch (e) {
      _showErrorMessage('Erreur lors du chargement: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingInitial = false;
        });
      }
    }
  }

  Future<void> _loadCategories() async {
    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('categories_yedie')
          .orderBy('dateCreation', descending: true)
          .get();

      final List<CategorieProduitYedie> categories = [];
      final Map<String, bool> statusMap = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idCategorie'] = doc.id;

        final category = CategorieProduitYedie.fromMap(data);
        categories.add(category);
        statusMap[category.idCategorie] = category.isActif;
      }

      if (mounted) {
        setState(() {
          _localCategories = categories;
          _categoryActiveStatus = statusMap;
          _updateStatistics();
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des catégories: $e');
    }
  }

  void _updateStatistics() {
    _totalCategories = _localCategories.length;
    _activeCategories = _localCategories.where((c) => c.isActif).length;
    _inactiveCategories = _totalCategories - _activeCategories;
  }

  // ===== RECHERCHE ET FILTRAGE =====
  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  List<CategorieProduitYedie> _getFilteredCategories() {
    List<CategorieProduitYedie> filtered = List.from(_localCategories);

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((category) {
        final searchLower = _searchQuery.toLowerCase();
        return category.nomCategorie.toLowerCase().contains(searchLower) ||
            (category.description?.toLowerCase().contains(searchLower) ??
                false);
      }).toList();
    }

    if (_selectedFilter != 'Toutes') {
      switch (_selectedFilter) {
        case 'Actives':
          filtered = filtered.where((c) => c.isActif).toList();
          break;
        case 'Inactives':
          filtered = filtered.where((c) => !c.isActif).toList();
          break;
        case 'Chimiques':
        case 'Pulvérisation':
        case 'Protection':
        case 'Plantation':
        case 'Stockage':
        case 'Mesure':
        case 'Commercial':
        case 'Bruts':
        case 'Maintenance':
          filtered = filtered.where((category) {
            if (category.iconName != null) {
              final iconModel = _iconesData.icones.firstWhere(
                (icon) => (icon as IconModel).nom == category.iconName,
                orElse: () => _iconesData.icones.first,
              );
              return iconModel.categorie.toLowerCase() ==
                  _selectedFilter.toLowerCase();
            }
            return false;
          }).toList();
          break;
      }
    }

    return filtered;
  }

  // ===== GESTION DES ACTIONS DE BASE =====
  Future<void> _refreshCategories() async {
    setState(() => _isLoading = true);
    await _loadCategories();
    setState(() => _isLoading = false);
    _showSuccessMessage('Liste actualisée');
  }

  void _onCategoryTap(CategorieProduitYedie category) {
    _ouvrirBottomSheetModification(category);
  }

  void _onCategorySaved() async {
    await _refreshCategories();
  }

  // ===== OUVERTURE DU BOTTOMSHEET - VERSION CORRIGÉE =====
  void _ouvrirBottomSheetAjout() {
    print('🔘 Ouverture du BottomSheet d\'ajout...');

    try {
      // Utilisation directe de showModalBottomSheet
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (context) {
          return AjouterCategorieYedieBottomSheet(
            onCategorySaved: () {
              print('✅ Catégorie sauvegardée avec succès');
              _onCategorySaved();
            },
            onSheetOpen: () {
              print('✅ BottomSheet d\'ajout ouvert');
            },
            onSheetClose: () {
              print('✅ BottomSheet d\'ajout fermé');
            },
          );
        },
      ).then((result) {
        print('✅ BottomSheet fermé avec résultat: $result');
      }).catchError((error) {
        print('❌ Erreur: $error');
        _showErrorMessage('Erreur: $error');
      });
    } catch (e) {
      print('❌ Exception: $e');
      _showErrorMessage('Erreur: $e');
    }
  }

  void _ouvrirBottomSheetModification(CategorieProduitYedie category) {
    print('🔘 Modification de: ${category.nomCategorie}');

    try {
      // Utilisation directe de showModalBottomSheet
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (context) {
          return AjouterCategorieYedieBottomSheet(
            categorieAModifier: category,
            onCategorySaved: () {
              print('✅ Catégorie modifiée avec succès');
              _onCategorySaved();
            },
            onSheetOpen: () {
              print('✅ BottomSheet de modification ouvert');
            },
            onSheetClose: () {
              print('✅ BottomSheet de modification fermé');
            },
          );
        },
      ).then((result) {
        print('✅ BottomSheet fermé avec résultat: $result');
      }).catchError((error) {
        print('❌ Erreur: $error');
        _showErrorMessage('Erreur: $error');
      });
    } catch (e) {
      print('❌ Exception: $e');
      _showErrorMessage('Erreur: $e');
    }
  }

  // ===== GESTION DES ACTIONS DU MENU =====
  Future<void> _onMenuAction(
      String action, CategorieProduitYedie category) async {
    switch (action) {
      case 'edit':
        _ouvrirBottomSheetModification(category);
        break;
      case 'toggle_status':
        await _toggleCategoryStatus(category);
        break;
      case 'view_products':
        _viewCategoryProducts(category);
        break;
      case 'duplicate':
        await _dupliquerCategorie(category);
        break;
    }
  }

  Future<void> _dupliquerCategorie(CategorieProduitYedie category) async {
    try {
      final nouvelleCategorieData = category.toMap();
      nouvelleCategorieData.remove('idCategorie');
      nouvelleCategorieData['nomCategorie'] =
          '${category.nomCategorie} (copie)';
      nouvelleCategorieData['dateCreation'] = Timestamp.now();
      nouvelleCategorieData['nombreProduits'] = 0;

      await _firebaseHelper.addDocument(
        collectionPath: 'categories_yedie',
        data: nouvelleCategorieData,
      );

      await _refreshCategories();
      _showSuccessMessage('Catégorie "${category.nomCategorie}" dupliquée');
    } catch (e) {
      _showErrorMessage('Erreur lors de la duplication: $e');
    }
  }

  Future<void> _toggleCategoryStatus(CategorieProduitYedie category) async {
    try {
      IconData categoryIcon = Icons.category;
      if (category.iconName != null) {
        categoryIcon =
            _iconesData.getIconByName(category.iconName!) ?? Icons.category;
      }

      Color? categoryColor;
      if (category.couleurHex != null) {
        try {
          categoryColor =
              Color(int.parse(category.couleurHex!.replaceFirst('#', '0xFF')));
        } catch (e) {
          categoryColor = AppColors.vert;
        }
      }

      final bool? confirmation = await AlertDesactivationCategorie.show(
        context: context,
        nomCategorie: category.nomCategorie,
        isActivating: !category.isActif,
        nombreProduits: category.nombreProduits,
        iconCategorie: categoryIcon,
        couleurCategorie: categoryColor,
        descriptionCategorie: category.description,
      );

      if (confirmation == true) {
        await _firebaseHelper.updateDocument(
          collectionPath: 'categories_yedie',
          documentId: category.idCategorie,
          data: {'isActif': !category.isActif},
          merge: true,
        );

        await _refreshCategories();
        _showSuccessMessage(category.isActif
            ? '"${category.nomCategorie}" désactivée'
            : '"${category.nomCategorie}" activée');
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la modification: $e');
    }
  }

  void _viewCategoryProducts(CategorieProduitYedie category) {
    _showInfoMessage(
        'Voir les produits - ${category.nombreProduits} produit(s)');
  }

  // ===== MESSAGES D'INFORMATION MOBILES =====
  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
    }
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
    }
  }

  void _showInfoMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.info, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.blue.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
    }
  }

  // ===== ÉTAT DE CHARGEMENT MOBILE =====
  Widget _buildMobileLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.vert.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              color: AppColors.vert,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Chargement...',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.gris,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Synchronisation des catégories',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.gris.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  // ===== FLOATING ACTION BUTTON MOBILE =====
  Widget _buildMobileFAB() {
    return AnimatedBuilder(
      animation: _fabController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _fabSlideAnimation.value * 100),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.vert,
                  AppColors.vert.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.vert.withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  print('🔘 FAB pressé - Ouverture du formulaire...');
                  _ouvrirBottomSheetAjout();
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'AJOUTER',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ===== INTERFACE PRINCIPALE =====
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fadeController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: Scaffold(
            backgroundColor: Colors.grey.shade100,
            body: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(2),
                child: Column(
                  children: [
                    // Header mobile avec statistiques

                    const SizedBox(height: 12),

                    // Liste des catégories
                    Expanded(
                      child: _isLoadingInitial
                          ? _buildMobileLoadingState()
                          : Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: CategoriesListWidgetYedie(
                                isLoading: _isLoading,
                                searchController: _searchController,
                                localCategories: _localCategories,
                                selectedFilter: _selectedFilter,
                                searchQuery: _searchQuery,
                                categoryActiveStatus: _categoryActiveStatus,
                                onSearchChanged: (query) => _onSearchChanged(),
                                onFilterChanged: _onFilterChanged,
                                onRefresh: _refreshCategories,
                                getFilteredCategories: _getFilteredCategories,
                                onCategoryTap: _onCategoryTap,
                                onMenuAction: _onMenuAction,
                                iconesData: _iconesData,
                                crossAxisCountMobile: 1,
                                crossAxisCountTablet: _mobileColumns,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // ===== FLOATING ACTION BUTTON MOBILE =====
            floatingActionButton: _buildMobileFAB(),
            floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          ),
        );
      },
    );
  }
}
