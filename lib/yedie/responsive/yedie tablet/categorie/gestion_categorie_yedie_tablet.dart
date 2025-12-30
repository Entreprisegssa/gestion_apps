import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/categorie/categorie_list.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/categorie/desactiver_categorie_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20tablet/categorie/ajouter_categrie_yedie_tablet.dart';

class GestionCategorieYedieTablet extends StatefulWidget {
  const GestionCategorieYedieTablet({super.key});

  @override
  State<GestionCategorieYedieTablet> createState() =>
      _GestionCategorieYedieTabletState();
}

class _GestionCategorieYedieTabletState
    extends State<GestionCategorieYedieTablet> with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  // Animations
  late AnimationController _fadeController;
  late AnimationController _fabController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _fabScaleAnimation;

  // ===== VARIABLES D'ÉTAT =====
  bool _isLoading = true;
  bool _isLoadingInitial = true;
  String _searchQuery = '';
  String _selectedFilter = 'Toutes';
  List<CategorieProduitYedie> _localCategories = [];
  Map<String, bool> _categoryActiveStatus = {};

  // ===== CONFIGURATION TABLET (PLEIN ÉCRAN) =====
  static const int _tabletColumns =
      3; // 3 colonnes pour exploiter l'écran tablet

  // Statistiques
  int _totalCategories = 0;
  int _activeCategories = 0;
  int _inactiveCategories = 0;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeData();
    _searchController.addListener(_onSearchChanged);
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut));

    _fabScaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _fabController, curve: Curves.elasticOut));

    _fadeController.forward();

    // Délai pour l'animation du FAB
    Future.delayed(const Duration(milliseconds: 800), () {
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

  // ===== CHARGEMENT DES CATÉGORIES DEPUIS FIREBASE =====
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

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((category) {
        final searchLower = _searchQuery.toLowerCase();
        return category.nomCategorie.toLowerCase().contains(searchLower) ||
            (category.description?.toLowerCase().contains(searchLower) ??
                false);
      }).toList();
    }

    // Filtrage par type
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
                orElse: () => _iconesData.icones.first as IconModel,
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
    _showSuccessMessage('Liste des catégories actualisée');
  }

  void _onCategoryTap(CategorieProduitYedie category) {
    _ouvrirFormulaireModification(category);
  }

  void _onCategorySaved() async {
    await _refreshCategories();
  }

  // ===== OUVERTURE DU FORMULAIRE DANS UN NOUVEL ÉCRAN =====
  void _ouvrirFormulaireAjout() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AjouterCategorieYedieTablet(
          onCategorySaved: _onCategorySaved,
          onScreenOpen: () {
            print('Écran d\'ajout de catégorie ouvert');
          },
          onScreenClose: () {
            print('Écran d\'ajout de catégorie fermé');
          },
        ),
      ),
    );
  }

  void _ouvrirFormulaireModification(CategorieProduitYedie category) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AjouterCategorieYedieTablet(
          categorieAModifier: category,
          onCategorySaved: _onCategorySaved,
          onScreenOpen: () {
            print('Écran de modification de catégorie ouvert');
          },
          onScreenClose: () {
            print('Écran de modification de catégorie fermé');
          },
        ),
      ),
    );
  }

  // ===== GESTION DES ACTIONS DU MENU =====
  Future<void> _onMenuAction(
      String action, CategorieProduitYedie category) async {
    switch (action) {
      case 'edit':
        _ouvrirFormulaireModification(category);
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

  // ===== DUPLICATION DE CATÉGORIE =====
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
      _showSuccessMessage(
          'Catégorie "${category.nomCategorie}" dupliquée avec succès');
    } catch (e) {
      _showErrorMessage('Erreur lors de la duplication: $e');
    }
  }

  // ===== ACTIVATION/DÉSACTIVATION D'UNE CATÉGORIE =====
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
            ? 'Catégorie "${category.nomCategorie}" désactivée'
            : 'Catégorie "${category.nomCategorie}" activée');
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la modification: $e');
    }
  }

  void _viewCategoryProducts(CategorieProduitYedie category) {
    _showInfoMessage(
        'Fonction "Voir les produits" à implémenter - ${category.nombreProduits} produit(s)');
  }

  // ===== MESSAGES D'INFORMATION =====
  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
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
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 4),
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
              const Icon(Icons.info_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.blue.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildStatCard(String label, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value.toString(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: color.withOpacity(0.8),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===== ÉTAT DE CHARGEMENT INITIAL =====
  Widget _buildInitialLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.vert.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              color: AppColors.vert,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Chargement des catégories...',
            style: TextStyle(
              fontSize: 18,
              color: AppColors.gris,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Synchronisation en cours avec la base de données',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.gris.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  // ===== FLOATING ACTION BUTTON PERSONNALISÉ =====
  Widget _buildCustomFAB() {
    return AnimatedBuilder(
      animation: _fabController,
      builder: (context, child) {
        return ScaleTransition(
          scale: _fabScaleAnimation,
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
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _ouvrirFormulaireAjout,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_circle,
                        color: Colors.white,
                        size: 24,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'AJOUTER',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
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
            body: Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const SizedBox(height: 16),

                  // Liste des catégories en plein écran
                  Expanded(
                    child: _isLoadingInitial
                        ? _buildInitialLoadingState()
                        : Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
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
                              crossAxisCountTablet: _tabletColumns,
                              crossAxisCountMobile: 2,
                            ),
                          ),
                  ),
                ],
              ),
            ),

            // ===== FLOATING ACTION BUTTON PERSONNALISÉ =====
            floatingActionButton: _buildCustomFAB(),
            floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          ),
        );
      },
    );
  }
}
