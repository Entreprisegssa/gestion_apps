import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/desactiver_entreprise_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/liste_entreprise_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/entreprise/ajouter_entreprise_yedie_phone.dart';

class GestionEntrepriseYediePhone extends StatefulWidget {
  const GestionEntrepriseYediePhone({super.key});

  @override
  State<GestionEntrepriseYediePhone> createState() => _GestionEntrepriseYediePhoneState();
}

class _GestionEntrepriseYediePhoneState extends State<GestionEntrepriseYediePhone>    with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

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
  List<Map<String, dynamic>> _localEntreprises = [];
  Map<String, bool> _entrepriseActiveStatus = {};

  // ===== CONFIGURATION MOBILE =====
  static const int _mobileColumns = 1;

  // Statistiques
  int _totalEntreprises = 0;
  int _activeEntreprises = 0;
  int _inactiveEntreprises = 0;
  int _totalProduits = 0;

  @override
  void initState() {
    super.initState();
    print('🔄 GestionEntrepriseYediePhone - initState()');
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
      await _loadEntreprises();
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

  // ===== CHARGEMENT DES ENTREPRISES DEPUIS FIREBASE =====
  Future<void> _loadEntreprises() async {
    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .orderBy('dateCreation', descending: true)
          .get();

      final List<Map<String, dynamic>> entreprises = [];
      final Map<String, bool> statusMap = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idEntreprise'] = doc.id;

        entreprises.add(data);
        statusMap[doc.id] = data['isActif'] ?? true;
      }

      if (mounted) {
        setState(() {
          _localEntreprises = entreprises;
          _entrepriseActiveStatus = statusMap;
          _updateStatistics();
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des entreprises: $e');
    }
  }

  void _updateStatistics() {
    _totalEntreprises = _localEntreprises.length;
    _activeEntreprises = _localEntreprises.where((e) => e['isActif'] == true).length;
    _inactiveEntreprises = _totalEntreprises - _activeEntreprises;
    _totalProduits = _localEntreprises.fold<int>(0, (sum, e) => sum + ((e['nombreProduits'] ?? 0) as int));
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

  List<Map<String, dynamic>> _getFilteredEntreprises() {
    List<Map<String, dynamic>> filtered = List.from(_localEntreprises);

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((entreprise) {
        final searchLower = _searchQuery.toLowerCase();
        return (entreprise['nomEntreprise']?.toLowerCase().contains(searchLower) ?? false) ||
            (entreprise['description']?.toLowerCase().contains(searchLower) ?? false) ||
            (entreprise['secteurActivite']?.toLowerCase().contains(searchLower) ?? false) ||
            (entreprise['ville']?.toLowerCase().contains(searchLower) ?? false) ||
            (entreprise['pays']?.toLowerCase().contains(searchLower) ?? false) ||
            (entreprise['typeEntreprise']?.toLowerCase().contains(searchLower) ?? false) ||
            (entreprise['nomContact']?.toLowerCase().contains(searchLower) ?? false) ||
            (entreprise['prenomContact']?.toLowerCase().contains(searchLower) ?? false);
      }).toList();
    }

    // Filtrage par type
    if (_selectedFilter != 'Toutes') {
      switch (_selectedFilter) {
        case 'Actives':
          filtered = filtered.where((e) => e['isActif'] == true).toList();
          break;
        case 'Inactives':
          filtered = filtered.where((e) => e['isActif'] == false).toList();
          break;
        case 'Avec logo':
          filtered = filtered.where((e) => e['logoUrl'] != null && e['logoUrl'].toString().isNotEmpty).toList();
          break;
        case 'Sans logo':
          filtered = filtered.where((e) => e['logoUrl'] == null || e['logoUrl'].toString().isEmpty).toList();
          break;
        case 'Contrat actif':
          filtered = filtered.where((e) => _hasContratActif(e)).toList();
          break;
        case 'Contrat expiré':
          filtered = filtered.where((e) => !_hasContratActif(e)).toList();
          break;
        default:
          filtered = filtered.where((e) =>
              e['secteurActivite'] == _selectedFilter ||
              e['typeEntreprise'] == _selectedFilter ||
              e['pays'] == _selectedFilter).toList();
          break;
      }
    }

    return filtered;
  }

  // Vérifier si une entreprise a un contrat actif
  bool _hasContratActif(Map<String, dynamic> entreprise) {
    if (entreprise['isActif'] != true) return false;

    final dateFinContrat = entreprise['dateFinContrat'];
    if (dateFinContrat == null) return true;

    final dateExpiration = DateTime.fromMillisecondsSinceEpoch(dateFinContrat);
    return DateTime.now().isBefore(dateExpiration);
  }

  // ===== GESTION DES ACTIONS DE BASE =====
  Future<void> _refreshEntreprises() async {
    setState(() => _isLoading = true);
    await _loadEntreprises();
    setState(() => _isLoading = false);
    _showSuccessMessage('Liste actualisée');
  }

  void _onEntrepriseTap(Map<String, dynamic> entreprise) {
    _ouvrirBottomSheetModification(entreprise);
  }

  void _onEntrepriseSaved() async {
    await _refreshEntreprises();
  }

  // ===== OUVERTURE DU BOTTOMSHEET - VERSION MOBILE =====
  void _ouvrirBottomSheetAjout() {
    print('🔘 Ouverture du BottomSheet d\'ajout entreprise...');

    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (context) {
          return AjouterEntrepriseYediePhone(
            onEntrepriseSaved: () {
              print('✅ Entreprise sauvegardée avec succès');
              _onEntrepriseSaved();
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

  void _ouvrirBottomSheetModification(Map<String, dynamic> entreprise) {
    print('🔘 Modification de: ${entreprise['nomEntreprise']}');

    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (context) {
          return AjouterEntrepriseYediePhone(
            entrepriseAModifier: entreprise,
            onEntrepriseSaved: () {
              print('✅ Entreprise modifiée avec succès');
              _onEntrepriseSaved();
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
  Future<void> _onMenuAction(String action, Map<String, dynamic> entreprise) async {
    switch (action) {
      case 'edit':
        _ouvrirBottomSheetModification(entreprise);
        break;
      case 'toggle_status':
        await _toggleEntrepriseStatus(entreprise);
        break;
      case 'view_products':
        _viewEntrepriseProducts(entreprise);
        break;
      case 'view_details':
        _viewEntrepriseDetails(entreprise);
        break;
      case 'duplicate':
        await _dupliquerEntreprise(entreprise);
        break;
    }
  }

  // ===== DUPLICATION D'ENTREPRISE =====
  Future<void> _dupliquerEntreprise(Map<String, dynamic> entreprise) async {
    try {
      final nouvelleEntrepriseData = Map<String, dynamic>.from(entreprise);
      nouvelleEntrepriseData.remove('idEntreprise');
      nouvelleEntrepriseData['nomEntreprise'] = '${entreprise['nomEntreprise']} (copie)';
      nouvelleEntrepriseData['dateCreation'] = Timestamp.now();
      nouvelleEntrepriseData['lastModified'] = Timestamp.now();
      nouvelleEntrepriseData['nombreProduits'] = 0;
      nouvelleEntrepriseData['produitsStockes'] = [];
      nouvelleEntrepriseData['espaceUtilise'] = 0;

      await _firebaseHelper.addDocument(
        collectionPath: 'entreprises_yedie',
        data: nouvelleEntrepriseData,
      );

      await _refreshEntreprises();
      _showSuccessMessage('Entreprise "${entreprise['nomEntreprise']}" dupliquée');
    } catch (e) {
      _showErrorMessage('Erreur lors de la duplication: $e');
    }
  }

  // ===== ACTIVATION/DÉSACTIVATION D'UNE ENTREPRISE =====
  Future<void> _toggleEntrepriseStatus(Map<String, dynamic> entreprise) async {
    try {
      final bool currentStatus = entreprise['isActif'] ?? true;
      final nombreProduits = entreprise['nombreProduits'] ?? 0;
      final bool hasContratActif = _hasContratActif(entreprise);

      final List<String> besoinsSpeciaux = [];
      if (entreprise['necessiteTemperatureControlee'] == true) besoinsSpeciaux.add('Température');
      if (entreprise['necessiteSecuriteRenforcee'] == true) besoinsSpeciaux.add('Sécurité');
      if (entreprise['produitsDangereux'] == true) besoinsSpeciaux.add('Dangereux');
      if (entreprise['necessiteManutentionSpeciale'] == true) besoinsSpeciaux.add('Manutention');

      final bool? confirmation = await AlertDesactivationEntreprise.show(
        context: context,
        nomEntreprise: entreprise['nomEntreprise'] ?? 'Entreprise',
        isActivating: !currentStatus,
        nombreProduits: nombreProduits,
        secteurActivite: entreprise['secteurActivite'],
        ville: entreprise['ville'],
        pays: entreprise['pays'],
        logoUrl: entreprise['logoUrl'],
        typeEntreprise: entreprise['typeEntreprise'],
        hasContratActif: hasContratActif,
        espaceUtilise: entreprise['espaceUtilise'],
        espaceAlloue: entreprise['espaceAlloue'],
        besoinsSpeciaux: besoinsSpeciaux.isNotEmpty ? besoinsSpeciaux : null,
      );

      if (confirmation == true) {
        await _firebaseHelper.updateDocument(
          collectionPath: 'entreprises_yedie',
          documentId: entreprise['idEntreprise'],
          data: {
            'isActif': !currentStatus,
            'lastModified': Timestamp.now(),
            'derniereModificationPar': 'admin',
          },
          merge: true,
        );

        setState(() {
          _entrepriseActiveStatus[entreprise['idEntreprise']] = !currentStatus;
          final index = _localEntreprises.indexWhere((e) => e['idEntreprise'] == entreprise['idEntreprise']);
          if (index != -1) {
            _localEntreprises[index]['isActif'] = !currentStatus;
            _localEntreprises[index]['lastModified'] = Timestamp.now();
          }
        });

        _showSuccessMessage(currentStatus
            ? 'Entreprise "${entreprise['nomEntreprise']}" désactivée'
            : 'Entreprise "${entreprise['nomEntreprise']}" activée');
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la modification: $e');
    }
  }

  void _viewEntrepriseProducts(Map<String, dynamic> entreprise) {
    final nombreProduits = entreprise['nombreProduits'] ?? 0;
    _showInfoMessage('Voir les produits - ${nombreProduits} produit(s) stocké(s)');
  }

  void _viewEntrepriseDetails(Map<String, dynamic> entreprise) {
    final espaceUtilise = entreprise['espaceUtilise'] ?? 0;
    final espaceAlloue = entreprise['espaceAlloue'] ?? 0;
    final tauxOccupation = espaceAlloue > 0 ? (espaceUtilise / espaceAlloue * 100).round() : 0;

    _showInfoMessage('Détails: ${tauxOccupation}% d\'occupation (${espaceUtilise}/${espaceAlloue}m²)');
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
            'Synchronisation des entreprises',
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
                  print('🔘 FAB pressé - Ouverture du formulaire entreprise...');
                  _ouvrirBottomSheetAjout();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_business,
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

                    // ===== LISTE DES ENTREPRISES =====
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
                              child: EntreprisesListWidgetYedie(
                                isLoading: _isLoading,
                                searchController: _searchController,
                                localEntreprises: _localEntreprises,
                                selectedFilter: _selectedFilter,
                                searchQuery: _searchQuery,
                                entrepriseActiveStatus: _entrepriseActiveStatus,
                                onSearchChanged: (query) => _onSearchChanged(),
                                onFilterChanged: _onFilterChanged,
                                onRefresh: _refreshEntreprises,
                                getFilteredEntreprises: _getFilteredEntreprises,
                                onEntrepriseTap: _onEntrepriseTap,
                                onMenuAction: _onMenuAction,
                                crossAxisCountDesktop: 3,
                                crossAxisCountTablet: 2,
                                crossAxisCountMobile: _mobileColumns,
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