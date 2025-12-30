import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_categoriecom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_produitscom2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/produits/desactiver_produits_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/produits/list_produits.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20tablet/produits/ajouter_produits_com2_tablet.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';

import 'package:gestion_apps/variable/couleur.dart';


class GestionProduitcom2Tablet extends StatefulWidget {
  const GestionProduitcom2Tablet({super.key});

  @override
  State<GestionProduitcom2Tablet> createState() =>
      _GestionProduitcom2TabletState();
}

class _GestionProduitcom2TabletState extends State<GestionProduitcom2Tablet>
    with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final com2CategoriesService _categoriesService = com2CategoriesService();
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
  List<Produitcom2> _localProduits = [];
  List<CategorieProduitcom2> _categories = [];
  Map<String, bool> _produitActiveStatus = {};

  // ===== CONFIGURATION TABLET (PLEIN ÉCRAN) =====
  static const int _tabletColumns = 3; // 3 colonnes pour exploiter l'écran tablet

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
      await Future.wait([
        _loadCategories(),
        _loadProduits(),
      ]);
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

  // ===== CHARGEMENT DES CATÉGORIES =====
  Future<void> _loadCategories() async {
    try {
      final categories = await _categoriesService.getActiveCategories();
      if (mounted) {
        setState(() {
          _categories = categories;
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des catégories: $e');
    }
  }

  // ===== CHARGEMENT DES PRODUITS DEPUIS FIREBASE - CORRIGÉ POUR CORRESPONDRE À LA VERSION ORDINATEUR =====
  Future<void> _loadProduits() async {
    try {
      // CORRECTION : Utilisation de la même collection que la version ordinateur
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('produits_com2') // ✅ Collection corrigée (était 'produits_com2Produitcom2')
          .orderBy('dateCreation', descending: true)
          .get();

      final List<Produitcom2> produits = [];
      final Map<String, bool> statusMap = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idProduit'] = doc.id;

        final produit = Produitcom2.fromMap(data);
        produits.add(produit);
        statusMap[produit.idProduit] = produit.isActif;
      }

      if (mounted) {
        setState(() {
          _localProduits = produits;
          _produitActiveStatus = statusMap;
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des produits: $e');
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

  List<Produitcom2> _getFilteredProduits() {
    List<Produitcom2> filtered = List.from(_localProduits);

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((produit) {
        final searchLower = _searchQuery.toLowerCase();
        return produit.nomProduit.toLowerCase().contains(searchLower) ||
            (produit.description?.toLowerCase().contains(searchLower) ??
                false) ||
            (produit.marque?.toLowerCase().contains(searchLower) ?? false) ||
            (produit.modele?.toLowerCase().contains(searchLower) ?? false) ||
            (produit.reference?.toLowerCase().contains(searchLower) ?? false) ||
            (produit.categorieNom?.toLowerCase().contains(searchLower) ??
                false);
      }).toList();
    }

    // Filtrage par type
    if (_selectedFilter != 'Toutes') {
      switch (_selectedFilter) {
        case 'Actifs':
          filtered = filtered.where((p) => p.isActif).toList();
          break;
        case 'Inactifs':
          filtered = filtered.where((p) => !p.isActif).toList();
          break;
        case 'Avec image':
          filtered = filtered.where((p) => p.aUneImage).toList();
          break;
        case 'Sans image':
          filtered = filtered.where((p) => !p.aUneImage).toList();
          break;
        default:
          // Filtrer par nom de catégorie
          filtered =
              filtered.where((p) => p.categorieNom == _selectedFilter).toList();
          break;
      }
    }

    return filtered;
  }

  // ===== GESTION DES ACTIONS DE BASE =====
  Future<void> _refreshProduits() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _loadCategories(),
      _loadProduits(),
    ]);
    setState(() => _isLoading = false);
    _showSuccessMessage('Liste des produits actualisée');
  }

  void _onProduitTap(Produitcom2 produit) {
    _ouvrirFormulaireModification(produit);
  }

  void _onProduitSaved() async {
    await _refreshProduits();
  }

  // ===== OUVERTURE DU FORMULAIRE DANS UN NOUVEL ÉCRAN =====
  void _ouvrirFormulaireAjout() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AjouterProduitscom2Tablet(
          onProductSaved: _onProduitSaved,
          categories: _categories,
          onScreenOpen: () {
            print('Écran d\'ajout de produit ouvert');
          },
          onScreenClose: () {
            print('Écran d\'ajout de produit fermé');
          },
        ),
      ),
    );
  }

  void _ouvrirFormulaireModification(Produitcom2 produit) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AjouterProduitscom2Tablet(
          produitAModifier: produit,
          onProductSaved: _onProduitSaved,
          categories: _categories,
          onScreenOpen: () {
            print('Écran de modification de produit ouvert');
          },
          onScreenClose: () {
            print('Écran de modification de produit fermé');
          },
        ),
      ),
    );
  }

  // ===== GESTION DES ACTIONS DU MENU - MÊME STRUCTURE QUE ORDINATEUR =====
  Future<void> _onMenuAction(String action, Produitcom2 produit) async {
    switch (action) {
      case 'edit':
        _ouvrirFormulaireModification(produit);
        break;
      case 'toggle_status':
        await _toggleProduitStatus(produit);
        break;
      case 'duplicate':
        _duplicateProduit(produit);
        break;
    }
  }

  // ===== DUPLICATION DE PRODUIT - MÊME LOGIQUE QUE ORDINATEUR =====
  void _duplicateProduit(Produitcom2 produit) {
    // Naviguer vers le formulaire avec un produit dupliqué
    final produitDuplique = produit.copyWith(
      idProduit: '', // Nouveau produit
      nomProduit: '${produit.nomProduit} (Copie)',
      dateCreation: Timestamp.now(),
    );
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AjouterProduitscom2Tablet(
          produitAModifier: produitDuplique,
          onProductSaved: _onProduitSaved,
          categories: _categories,
          onScreenOpen: () {
            print('Écran de duplication de produit ouvert');
          },
          onScreenClose: () {
            print('Écran de duplication de produit fermé');
          },
        ),
      ),
    );
    
    _showInfoMessage('Produit dupliqué - modifiez les informations et sauvegardez');
  }

  // ===== ACTIVATION/DÉSACTIVATION D'UN PRODUIT - CORRIGÉ POUR CORRESPONDRE À LA VERSION ORDINATEUR =====
  Future<void> _toggleProduitStatus(Produitcom2 produit) async {
    try {
      final bool? confirmation = await AlertDesactivationProduit.show(
        context: context,
        nomProduit: produit.nomProduit,
        isActivating: !produit.isActif,
        categorieNom: produit.categorieNom,
        descriptionProduit: produit.description,
      );

      if (confirmation == true) {
        // CORRECTION : Utilisation de la même collection que la version ordinateur
        await _firebaseHelper.updateDocument(
          collectionPath: 'produits_com2', // ✅ Collection corrigée (était 'produits_com2Produitcom2')
          documentId: produit.idProduit,
          data: {
            'isActif': !produit.isActif,
            'lastModified': Timestamp.now(),
          },
          merge: true,
        );

        setState(() {
          _produitActiveStatus[produit.idProduit] = !produit.isActif;
          final index = _localProduits
              .indexWhere((p) => p.idProduit == produit.idProduit);
          if (index != -1) {
            _localProduits[index] = produit.copyWith(
              isActif: !produit.isActif,
              lastModified: Timestamp.now(),
            );
          }
        });

        _showSuccessMessage(produit.isActif
            ? 'Produit "${produit.nomProduit}" désactivé'
            : 'Produit "${produit.nomProduit}" activé');
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la modification: $e');
    }
  }

  // ===== MESSAGES D'INFORMATION =====
  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.blue.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
              color: AppColors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: CircularProgressIndicator(
              color: AppColors.orange,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Chargement des produits...',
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
                  AppColors.orange,
                  AppColors.orange.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.orange.withOpacity(0.4),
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
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_box,
                        color: Colors.white,
                        size: 24,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'NOUVEAU PRODUIT',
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

  // ===== BADGE DE RAFRAÎCHISSEMENT =====
  Widget _buildRefreshBadge() {
    return AnimatedBuilder(
      animation: _fadeController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: Container(
            margin: const EdgeInsets.only(bottom: 4, right: 4),
            child: FloatingActionButton.small(
              onPressed: _refreshProduits,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.orange,
              tooltip: 'Actualiser la liste',
              child: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.orange,
                      ),
                    )
                  : const Icon(Icons.refresh, size: 20),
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
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.grey.shade100, Colors.white],
                ),
              ),
              child: Column(
                children: [
                  // ===== HEADER FIXE TABLET =====

                  const SizedBox(height: 16),

                  // ===== CONTENU PRINCIPAL - LISTE PLEIN ÉCRAN =====
                  Expanded(
                    child: _isLoadingInitial
                        ? _buildInitialLoadingState()
                        : Container(
                            margin: const EdgeInsets.fromLTRB(4, 0, 4, 4),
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
                            child: ProduitsListWidgetcom2(
                              isLoading: _isLoading,
                              searchController: _searchController,
                              localProduits: _localProduits,
                              categories: _categories,
                              selectedFilter: _selectedFilter,
                              searchQuery: _searchQuery,
                              produitActiveStatus: _produitActiveStatus,
                              onSearchChanged: (query) => _onSearchChanged(),
                              onFilterChanged: _onFilterChanged,
                              onRefresh: _refreshProduits,
                              getFilteredProduits: _getFilteredProduits,
                              onProduitTap: _onProduitTap,
                              onMenuAction: _onMenuAction,
                              iconesData: _iconesData,
                              crossAxisCountDesktop: _tabletColumns,
                              crossAxisCountTablet: _tabletColumns,
                              crossAxisCountMobile: 2,
                            ),
                          ),
                  ),
                ],
              ),
            ),

            // ===== FLOATING ACTION BUTTONS =====
            floatingActionButton: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Badge de rafraîchissement
                _buildRefreshBadge(),

                // FAB principal d'ajout
                _buildCustomFAB(),
              ],
            ),
            floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          ),
        );
      },
    );
  }
}