import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/categorie/ajouter_categrie_yedie_ordi.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/categorie/categorie_list.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/categorie/desactiver_categorie_yedie.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/categorie/modifier_categorie_yedie.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/categorie/categorie_list.dart';

class GestionCategorieCom2Ordi extends StatefulWidget {
  const GestionCategorieCom2Ordi({super.key});

  @override
  State<GestionCategorieCom2Ordi> createState() => _GestionCategorieCom2OrdiState();
}

class _GestionCategorieCom2OrdiState extends State<GestionCategorieCom2Ordi> {
   // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final IconesProduitsForestiersPulverisation _iconesData = IconesProduitsForestiersPulverisation();

  // ===== VARIABLES D'ÉTAT =====
  bool _isLoading = true;
  bool _isLoadingInitial = true;
  String _searchQuery = '';
  String _selectedFilter = 'Toutes';
  List<CategorieProduitcom2> _localCategories = [];
  Map<String, bool> _categoryActiveStatus = {};
  CategorieProduitcom2? _categorieAModifier;
  bool _showModificationPanel = false;

  // ===== VARIABLES RESPONSIVE =====
  static const int _desktopColumns = 3; // 3 colonnes pour la liste quand le formulaire est visible
  static const int _tabletColumns = 3;
  static const int _mobileColumns = 2;

  @override
  void initState() {
    super.initState();
    _initializeData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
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
          .collection('categories_com2')
          .orderBy('dateCreation', descending: true)
          .get();

      final List<CategorieProduitcom2> categories = [];
      final Map<String, bool> statusMap = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idCategorie'] = doc.id;
        
        final category = CategorieProduitcom2.fromMap(data);
        categories.add(category);
        statusMap[category.idCategorie] = category.isActif;
      }

      if (mounted) {
        setState(() {
          _localCategories = categories as List<CategorieProduitcom2>;
          _categoryActiveStatus = statusMap;
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des catégories: $e');
    }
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

  List<CategorieProduitcom2> _getFilteredCategories() {
    List<CategorieProduitcom2> filtered = List.from(_localCategories);

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((category) {
        final searchLower = _searchQuery.toLowerCase();
        return category.nomCategorie.toLowerCase().contains(searchLower) ||
            (category.description?.toLowerCase().contains(searchLower) ?? false);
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
                (icon) => icon.nom == category.iconName,
                orElse: () => _iconesData.icones.first,
              );
              return iconModel.categorie.toLowerCase() == _selectedFilter.toLowerCase();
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

  void _onCategoryTap(CategorieProduitcom2 category) {
    setState(() {
      _categorieAModifier = category;
      _showModificationPanel = true;
    });
  }

  void _onCategorySaved() async {
    setState(() {
      _categorieAModifier = null;
    });
    await _refreshCategories();
  }

  void _clearForm() {
    setState(() {
      _categorieAModifier = null;
    });
  }

  // ===== FERMETURE DU PANNEAU DE MODIFICATION =====
  void _closeModificationPanel() {
    setState(() {
      _showModificationPanel = false;
      _categorieAModifier = null;
    });
  }

  // ===== CALLBACK POUR MISE À JOUR APRÈS MODIFICATION =====
  void _onCategoryModified(CategorieProduitcom2 modifiedCategory) {
    setState(() {
      // Mettre à jour la catégorie dans la liste locale
      final index = _localCategories.indexWhere((c) => c.idCategorie == modifiedCategory.idCategorie);
      if (index != -1) {
        _localCategories[index] = modifiedCategory;
      }
      
      // Mettre à jour le statut
      _categoryActiveStatus[modifiedCategory.idCategorie] = modifiedCategory.isActif;
    });
  }

  // ===== GESTION DES ACTIONS DU MENU CONTEXTUEL =====
  Future<void> _onMenuAction(String action, CategorieProduitcom2 category) async {
    switch (action) {
      case 'edit':
        _editCategory(category);
        break;
      case 'toggle_status':
        await _toggleCategoryStatus(category);
        break;
      case 'view_products':
        _viewCategoryProducts(category);
        break;
    }
  }

  void _editCategory(CategorieProduitcom2 category) {
    setState(() {
      _categorieAModifier = category;
      _showModificationPanel = true;
    });
  }

  // ===== ACTIVATION/DÉSACTIVATION D'UNE CATÉGORIE =====
  Future<void> _toggleCategoryStatus(CategorieProduitcom2 category) async {
    try {
      IconData categoryIcon = Icons.category;
      if (category.iconName != null) {
        categoryIcon = _iconesData.getIconByName(category.iconName!) ?? Icons.category;
      }

      Color? categoryColor;
      if (category.couleurHex != null) {
        try {
          categoryColor = Color(int.parse(category.couleurHex!.replaceFirst('#', '0xFF')));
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
          collectionPath: 'categories_com2',
          documentId: category.idCategorie,
          data: {'isActif': !category.isActif},
          merge: true,
        );

        setState(() {
          _categoryActiveStatus[category.idCategorie] = !category.isActif;
          final index = _localCategories.indexWhere((c) => c.idCategorie == category.idCategorie);
          if (index != -1) {
            final updatedData = category.toMap();
            updatedData['isActif'] = !category.isActif;
            _localCategories[index] = CategorieProduitcom2.fromMap(updatedData);
          }
        });

        _showSuccessMessage(category.isActif
            ? 'Catégorie "${category.nomCategorie}" désactivée'
            : 'Catégorie "${category.nomCategorie}" activée');
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la modification: $e');
    }
  }

  void _viewCategoryProducts(CategorieProduitcom2 category) {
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

  // ===== INTERFACE UTILISATEUR PRINCIPALE =====
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 15),
              // Corps principal avec structure fixe en 2 colonnes
              Expanded(
                child: _isLoadingInitial
                    ? _buildInitialLoadingState()
                    : _buildFixedTwoColumnLayout(),
              ),
            ],
          ),
          
          // ===== PANNEAU DE MODIFICATION (OVERLAY) =====
          if (_showModificationPanel && _categorieAModifier != null)
            ModifierCategoriecom2(
              categorie: _categorieAModifier!,
              onModified: _onCategoryModified,
              onClose: _closeModificationPanel,
            ),
        ],
      ),
    );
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
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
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
              fontSize: 16,
              color: AppColors.gris,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Veuillez patienter pendant la synchronisation',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.gris.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  // ===== LAYOUT FIXE EN 2 COLONNES =====
  Widget _buildFixedTwoColumnLayout() {
    return Row(
      children: [
        // ===== COLONNE GAUCHE - LISTE DES CATÉGORIES =====
        Expanded(
          flex: 2,
          child: Container(
            margin: const EdgeInsets.only(left: 10, bottom: 10, top: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: CategoriesListWidgetcom2(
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
              crossAxisCountDesktop: _desktopColumns,
              crossAxisCountTablet: _tabletColumns,
              crossAxisCountMobile: _mobileColumns,
            ),
          ),
        ),

        // ===== SÉPARATEUR VERTICAL =====
        Container(width: 20),

        // ===== COLONNE DROITE - FORMULAIRE FIXE =====
        Expanded(
          flex: 2,
          child: Container(
            margin: const EdgeInsets.only(right: 10, bottom: 10, top: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: AjouterCategoriecom2Ordi(
              onCategorySaved: _onCategorySaved,
              categorieAModifier: _categorieAModifier,
            ),
          ),
        ),
      ],
    );
  }
}

// ===== EXTENSION POUR OBTENIR L'ICÔNE D'UNE CATÉGORIE =====
extension CategorieProduitcom2Extension on CategorieProduitcom2 {
  IconData getIcon(IconesProduitsForestiersPulverisation iconesData) {
    if (iconName != null) {
      return iconesData.getIconByName(iconName!) ?? Icons.category;
    }
    return icon ?? Icons.category;
  }

  Color getColor() {
    if (couleurHex != null) {
      try {
        return Color(int.parse(couleurHex!.replaceFirst('#', '0xFF')));
      } catch (e) {
        return AppColors.vert;
      }
    }
    return AppColors.vert;
  }
}