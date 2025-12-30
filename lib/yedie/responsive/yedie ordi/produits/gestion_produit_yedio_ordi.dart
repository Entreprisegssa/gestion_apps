import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_categorie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/ajouter_produit_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/desactiver_produits_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/list_produits.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/modifier_produits_yedie_ordi.dart';

class GestionProduitYedieOrdi extends StatefulWidget {
  const GestionProduitYedieOrdi({super.key});

  @override
  State<GestionProduitYedieOrdi> createState() =>
      _GestionProduitYedieOrdiState();
}

class _GestionProduitYedieOrdiState extends State<GestionProduitYedieOrdi> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final YedieCategoriesService _categoriesService = YedieCategoriesService();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  // ===== VARIABLES D'ÉTAT =====
  bool _isLoading = true;
  bool _isLoadingInitial = true;
  String _searchQuery = '';
  String _selectedFilter = 'Toutes';
  List<ProduitYedie> _localProduits = [];
  List<CategorieProduitYedie> _categories = [];
  Map<String, bool> _produitActiveStatus = {};
  ProduitYedie? _produitAModifier;
  bool _showModificationPanel = false;

  // ===== VARIABLES RESPONSIVE =====
  static const int _desktopColumns =
      3; // 3 colonnes pour la liste quand le formulaire est visible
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

  // ===== CHARGEMENT DES PRODUITS DEPUIS FIREBASE =====
  Future<void> _loadProduits() async {
    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('produits_yedie')
          .orderBy('dateCreation', descending: true)
          .get();

      final List<ProduitYedie> produits = [];
      final Map<String, bool> statusMap = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idProduit'] = doc.id;

        final produit = ProduitYedie.fromMap(data);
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

  List<ProduitYedie> _getFilteredProduits() {
    List<ProduitYedie> filtered = List.from(_localProduits);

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

  void _onProduitTap(ProduitYedie produit) {
    setState(() {
      _produitAModifier = produit;
      _showModificationPanel = true;
    });
  }

  void _onProduitSaved() async {
    setState(() {
      _produitAModifier = null;
    });
    await _refreshProduits();
  }

  void _clearForm() {
    setState(() {
      _produitAModifier = null;
    });
  }

  // ===== FERMETURE DU PANNEAU DE MODIFICATION =====
  void _closeModificationPanel() {
    setState(() {
      _showModificationPanel = false;
      _produitAModifier = null;
    });
  }

  // ===== CALLBACK POUR MISE À JOUR APRÈS MODIFICATION =====
  void _onProduitModified(ProduitYedie modifiedProduit) {
    setState(() {
      // Mettre à jour le produit dans la liste locale
      final index = _localProduits
          .indexWhere((p) => p.idProduit == modifiedProduit.idProduit);
      if (index != -1) {
        _localProduits[index] = modifiedProduit;
      }

      // Mettre à jour le statut
      _produitActiveStatus[modifiedProduit.idProduit] = modifiedProduit.isActif;
    });
  }

  // ===== GESTION DES ACTIONS DU MENU CONTEXTUEL =====
  Future<void> _onMenuAction(String action, ProduitYedie produit) async {
    switch (action) {
      case 'edit':
        _editProduit(produit);
        break;
      case 'toggle_status':
        await _toggleProduitStatus(produit);
        break;
      case 'view_details':
        _viewProduitDetails(produit);
        break;
      case 'duplicate':
        _duplicateProduit(produit);
        break;
    }
  }

  void _editProduit(ProduitYedie produit) {
    setState(() {
      _produitAModifier = produit;
      _showModificationPanel = true;
    });
  }

  // ===== ACTIVATION/DÉSACTIVATION D'UN PRODUIT =====
  Future<void> _toggleProduitStatus(ProduitYedie produit) async {
    try {
      final bool? confirmation = await AlertDesactivationProduit.show(
        context: context,
        nomProduit: produit.nomProduit,
        isActivating: !produit.isActif,
        nombreEntreprises: produit.nombreEntreprises,
        categorieNom: produit.categorieNom,
        descriptionProduit: produit.description,
      );

      if (confirmation == true) {
        await _firebaseHelper.updateDocument(
          collectionPath: 'produits_yedie',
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

  void _viewProduitDetails(ProduitYedie produit) {
    _showInfoMessage(
        'Fonction "Voir les détails" à implémenter - ${produit.nombreEntreprises} entreprise(s)');
  }

  void _duplicateProduit(ProduitYedie produit) {
    setState(() {
      _produitAModifier = produit.copyWith(
        idProduit: '', // Nouveau produit
        nomProduit: '${produit.nomProduit} (Copie)',
        dateCreation: Timestamp.now(),
      );
      _showModificationPanel = false; // Utiliser le formulaire principal
    });
    _showInfoMessage(
        'Produit dupliqué - modifiez les informations et sauvegardez');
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
          if (_showModificationPanel && _produitAModifier != null)
            ModifierProduitYedieOrdi(
              produit: _produitAModifier!,
              categories: _categories,
              onModified: _onProduitModified,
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
    return WidgetChargementYedie.elegante(
      message: 'Chargement des produits et catégories...',
      couleurPrimaire: AppColors.orange,
      couleurFond: Colors.white,
    );
  }

  // ===== LAYOUT FIXE EN 2 COLONNES =====
  Widget _buildFixedTwoColumnLayout() {
    return Row(
      children: [
        // ===== COLONNE GAUCHE - LISTE DES PRODUITS =====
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
            child: ProduitsListWidgetYedie(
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
            child: AjouterProduitYedieOrdi(
              onProductSaved: _onProduitSaved,
              produitAModifier: _produitAModifier,
            ),
          ),
        ),
      ],
    );
  }
}
