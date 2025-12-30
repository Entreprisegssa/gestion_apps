import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/desactiver_entreprise_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/liste_entreprise_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20tablet/entreprise/ajouter_entreprise_yedie_tablet.dart';

class GestionEntrepriseYedieTablet extends StatefulWidget {
  const GestionEntrepriseYedieTablet({super.key});

  @override
  State<GestionEntrepriseYedieTablet> createState() =>
      _GestionEntrepriseYedieTabletState();
}

class _GestionEntrepriseYedieTabletState extends State<GestionEntrepriseYedieTablet>
    with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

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
  List<Map<String, dynamic>> _localEntreprises = [];
  Map<String, bool> _entrepriseActiveStatus = {};

  // ===== CONFIGURATION TABLET (PLEIN ÉCRAN) =====
  static const int _tabletColumns = 3; // 3 colonnes pour exploiter l'écran tablet

  // Statistiques
  int _totalEntreprises = 0;
  int _activeEntreprises = 0;
  int _inactiveEntreprises = 0;
  int _totalProduits = 0;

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
  }List<Map<String, dynamic>> _getFilteredEntreprises() {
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
    _showSuccessMessage('Liste des entreprises actualisée');
  }

  void _onEntrepriseTap(Map<String, dynamic> entreprise) {
    _ouvrirFormulaireModification(entreprise);
  }

  void _onEntrepriseSaved() async {
    await _refreshEntreprises();
  }

  // ===== OUVERTURE DU FORMULAIRE DANS UN NOUVEL ÉCRAN =====
  void _ouvrirFormulaireAjout() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AjouterEntrepriseYedieTablet(
          onEntrepriseSaved: _onEntrepriseSaved,
          onScreenOpen: () {
            print('Écran d\'ajout d\'entreprise ouvert');
          },
          onScreenClose: () {
            print('Écran d\'ajout d\'entreprise fermé');
          },
        ),
      ),
    );
  }

  void _ouvrirFormulaireModification(Map<String, dynamic> entreprise) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AjouterEntrepriseYedieTablet(
          entrepriseAModifier: entreprise,
          onEntrepriseSaved: _onEntrepriseSaved,
          onScreenOpen: () {
            print('Écran de modification d\'entreprise ouvert');
          },
          onScreenClose: () {
            print('Écran de modification d\'entreprise fermé');
          },
        ),
      ),
    );
  }

  // ===== GESTION DES ACTIONS DU MENU =====
  Future<void> _onMenuAction(String action, Map<String, dynamic> entreprise) async {
    switch (action) {
      case 'edit':
        _ouvrirFormulaireModification(entreprise);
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
      _showSuccessMessage('Entreprise "${entreprise['nomEntreprise']}" dupliquée avec succès');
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
    _showInfoMessage('Fonction "Voir les produits" à implémenter - ${nombreProduits} produit(s) stocké(s)');
  }

  void _viewEntrepriseDetails(Map<String, dynamic> entreprise) {
    final espaceUtilise = entreprise['espaceUtilise'] ?? 0;
    final espaceAlloue = entreprise['espaceAlloue'] ?? 0;
    final tauxOccupation = espaceAlloue > 0 ? (espaceUtilise / espaceAlloue * 100).round() : 0;

    _showInfoMessage('Détails: ${tauxOccupation}% d\'occupation (${espaceUtilise}/${espaceAlloue}m²)');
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
            'Chargement des entreprises...',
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_business,
                        color: Colors.white,
                        size: 24,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'NOUVELLE ENTREPRISE',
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
              onPressed: _refreshEntreprises,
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