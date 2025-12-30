import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_categorie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/desactiver_produits_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/list_produits.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/produits/ajouter_produit_yedie_phone.dart';


class GestionProduitsYediePhone extends StatefulWidget {
  const GestionProduitsYediePhone({super.key});

  @override
  State<GestionProduitsYediePhone> createState() => _GestionProduitsYediePhoneState();
}

class _GestionProduitsYediePhoneState extends State<GestionProduitsYediePhone>
    with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final YedieCategoriesService _categoriesService = YedieCategoriesService();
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
  List<ProduitYedie> _localProduits = [];
  List<CategorieProduitYedie> _categories = [];
  Map<String, bool> _produitActiveStatus = {};

  // ===== CONFIGURATION MOBILE =====
  static const int _mobileColumns = 1;

  // Statistiques
  int _totalProduits = 0;
  int _activeProduits = 0;
  int _inactiveProduits = 0;

  @override
  void initState() {
    super.initState();
    print('🔄 GestionProduitsYediePhone - initState()');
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
          _updateStatistics();
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des produits: $e');
    }
  }

  void _updateStatistics() {
    _totalProduits = _localProduits.length;
    _activeProduits = _localProduits.where((p) => p.isActif).length;
    _inactiveProduits = _totalProduits - _activeProduits;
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

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((produit) {
        final searchLower = _searchQuery.toLowerCase();
        return produit.nomProduit.toLowerCase().contains(searchLower) ||
            (produit.description?.toLowerCase().contains(searchLower) ?? false) ||
            (produit.marque?.toLowerCase().contains(searchLower) ?? false) ||
            (produit.modele?.toLowerCase().contains(searchLower) ?? false) ||
            (produit.reference?.toLowerCase().contains(searchLower) ?? false) ||
            (produit.categorieNom?.toLowerCase().contains(searchLower) ?? false);
      }).toList();
    }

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
          filtered = filtered.where((p) => p.categorieNom == _selectedFilter).toList();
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
    _showSuccessMessage('Liste actualisée');
  }

  void _onProduitTap(ProduitYedie produit) {
    _ouvrirBottomSheetModification(produit);
  }

  void _onProduitSaved() async {
    await _refreshProduits();
  }

  // ===== OUVERTURE DU BOTTOMSHEET - VERSION CORRIGÉE =====
  void _ouvrirBottomSheetAjout() {
    print('🔘 Ouverture du BottomSheet d\'ajout produit...');

    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (context) {
          return AjouterProduitsYediePhone(
            categories: _categories,
            onProductSaved: () {
              print('✅ Produit sauvegardé avec succès');
              _onProduitSaved();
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

  void _ouvrirBottomSheetModification(ProduitYedie produit) {
    print('🔘 Modification de: ${produit.nomProduit}');

    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (context) {
          return AjouterProduitsYediePhone(
            produitAModifier: produit,
            categories: _categories,
            onProductSaved: () {
              print('✅ Produit modifié avec succès');
              _onProduitSaved();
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
  Future<void> _onMenuAction(String action, ProduitYedie produit) async {
    switch (action) {
      case 'edit':
        _ouvrirBottomSheetModification(produit);
        break;
      case 'toggle_status':
        await _toggleProduitStatus(produit);
        break;
      case 'view_details':
        _viewProduitDetails(produit);
        break;
      case 'duplicate':
        await _dupliquerProduit(produit);
        break;
    }
  }

  Future<void> _dupliquerProduit(ProduitYedie produit) async {
    try {
      final nouveauProduitData = produit.toMap();
      nouveauProduitData.remove('idProduit');
      nouveauProduitData['nomProduit'] = '${produit.nomProduit} (copie)';
      nouveauProduitData['dateCreation'] = Timestamp.now();
      nouveauProduitData['lastModified'] = Timestamp.now();
      nouveauProduitData['nombreEntreprises'] = 0;

      await _firebaseHelper.addDocument(
        collectionPath: 'produits_yedie',
        data: nouveauProduitData,
      );

      await _refreshProduits();
      _showSuccessMessage('Produit "${produit.nomProduit}" dupliqué');
    } catch (e) {
      _showErrorMessage('Erreur lors de la duplication: $e');
    }
  }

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

        await _refreshProduits();
        _showSuccessMessage(produit.isActif
            ? '"${produit.nomProduit}" désactivé'
            : '"${produit.nomProduit}" activé');
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la modification: $e');
    }
  }

  void _viewProduitDetails(ProduitYedie produit) {
    _showInfoMessage('Voir les détails - ${produit.nombreEntreprises} entreprise(s)');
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
              color: AppColors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: CircularProgressIndicator(
              color: AppColors.orange,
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
            'Synchronisation des produits',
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
                  AppColors.orange,
                  AppColors.orange.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.orange.withOpacity(0.4),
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
                  print('🔘 FAB pressé - Ouverture du formulaire produit...');
                  _ouvrirBottomSheetAjout();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                    const SizedBox(height: 12),

                    // Liste des produits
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