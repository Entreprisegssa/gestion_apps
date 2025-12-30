import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/ajouter_entreprise_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/desactiver_entreprise_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/liste_entreprise_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/modifier_entreprise_yedie_ordi.dart';

class GestionEntrepriseYedieOrdi extends StatefulWidget {
  const GestionEntrepriseYedieOrdi({super.key});

  @override
  State<GestionEntrepriseYedieOrdi> createState() =>
      _GestionEntrepriseYedieOrdiState();
}

class _GestionEntrepriseYedieOrdiState
    extends State<GestionEntrepriseYedieOrdi> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // ===== VARIABLES D'ÉTAT =====
  bool _isLoading = true;
  bool _isLoadingInitial = true;
  String _searchQuery = '';
  String _selectedFilter = 'Toutes';
  List<Map<String, dynamic>> _localEntreprises = [];
  Map<String, bool> _entrepriseActiveStatus = {};
  Map<String, dynamic>? _entrepriseAModifier;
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
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des entreprises: $e');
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

  List<Map<String, dynamic>> _getFilteredEntreprises() {
    List<Map<String, dynamic>> filtered = List.from(_localEntreprises);

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((entreprise) {
        final searchLower = _searchQuery.toLowerCase();
        return (entreprise['nomEntreprise']
                    ?.toLowerCase()
                    .contains(searchLower) ??
                false) ||
            (entreprise['description']?.toLowerCase().contains(searchLower) ??
                false) ||
            (entreprise['secteurActivite']
                    ?.toLowerCase()
                    .contains(searchLower) ??
                false) ||
            (entreprise['ville']?.toLowerCase().contains(searchLower) ??
                false) ||
            (entreprise['pays']?.toLowerCase().contains(searchLower) ??
                false) ||
            (entreprise['typeEntreprise']
                    ?.toLowerCase()
                    .contains(searchLower) ??
                false) ||
            (entreprise['nomContact']?.toLowerCase().contains(searchLower) ??
                false) ||
            (entreprise['prenomContact']?.toLowerCase().contains(searchLower) ??
                false);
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
          filtered = filtered
              .where((e) =>
                  e['logoUrl'] != null && e['logoUrl'].toString().isNotEmpty)
              .toList();
          break;
        case 'Sans logo':
          filtered = filtered
              .where((e) =>
                  e['logoUrl'] == null || e['logoUrl'].toString().isEmpty)
              .toList();
          break;
        case 'Contrat actif':
          filtered = filtered.where((e) => _hasContratActif(e)).toList();
          break;
        case 'Contrat expiré':
          filtered = filtered.where((e) => !_hasContratActif(e)).toList();
          break;
        case 'Température contrôlée':
          filtered = filtered
              .where((e) => e['necessiteTemperatureControlee'] == true)
              .toList();
          break;
        case 'Sécurité renforcée':
          filtered = filtered
              .where((e) => e['necessiteSecuriteRenforcee'] == true)
              .toList();
          break;
        case 'Produits dangereux':
          filtered =
              filtered.where((e) => e['produitsDangereux'] == true).toList();
          break;
        default:
          // Filtrer par secteur d'activité, type d'entreprise ou pays
          filtered = filtered
              .where((e) =>
                  e['secteurActivite'] == _selectedFilter ||
                  e['typeEntreprise'] == _selectedFilter ||
                  e['pays'] == _selectedFilter)
              .toList();
          break;
      }
    }

    return filtered;
  }

  // Vérifier si une entreprise a un contrat actif
  bool _hasContratActif(Map<String, dynamic> entreprise) {
    if (entreprise['isActif'] != true) return false;

    final dateFinContrat = entreprise['dateFinContrat'];
    if (dateFinContrat == null)
      return true; // Pas de date de fin = contrat permanent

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
    setState(() {
      _entrepriseAModifier = entreprise;
      _showModificationPanel = true;
    });
  }

  void _onEntrepriseSaved() async {
    setState(() {
      _entrepriseAModifier = null;
    });
    await _refreshEntreprises();
  }

  void _clearForm() {
    setState(() {
      _entrepriseAModifier = null;
    });
  }

  // ===== FERMETURE DU PANNEAU DE MODIFICATION =====
  void _closeModificationPanel() {
    setState(() {
      _showModificationPanel = false;
      _entrepriseAModifier = null;
    });
  }

  // ===== CALLBACK POUR MISE À JOUR APRÈS MODIFICATION =====
  void _onEntrepriseModified(Map<String, dynamic> modifiedEntreprise) {
    setState(() {
      // Mettre à jour l'entreprise dans la liste locale
      final index = _localEntreprises.indexWhere(
          (e) => e['idEntreprise'] == modifiedEntreprise['idEntreprise']);
      if (index != -1) {
        _localEntreprises[index] = modifiedEntreprise;
      }

      // Mettre à jour le statut
      _entrepriseActiveStatus[modifiedEntreprise['idEntreprise']] =
          modifiedEntreprise['isActif'] ?? true;
    });
  } // ===== GESTION DES ACTIONS DU MENU CONTEXTUEL =====

  Future<void> _onMenuAction(
      String action, Map<String, dynamic> entreprise) async {
    switch (action) {
      case 'edit':
        _editEntreprise(entreprise);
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
        _duplicateEntreprise(entreprise);
        break;
    }
  }

  void _editEntreprise(Map<String, dynamic> entreprise) {
    setState(() {
      _entrepriseAModifier = entreprise;
      _showModificationPanel = true;
    });
  }

  // ===== ACTIVATION/DÉSACTIVATION D'UNE ENTREPRISE =====
  Future<void> _toggleEntrepriseStatus(Map<String, dynamic> entreprise) async {
    try {
      final bool currentStatus = entreprise['isActif'] ?? true;
      final nombreProduits = entreprise['nombreProduits'] ?? 0;
      final bool hasContratActif = _hasContratActif(entreprise);

      // Obtenir les besoins spéciaux
      final List<String> besoinsSpeciaux = [];
      if (entreprise['necessiteTemperatureControlee'] == true)
        besoinsSpeciaux.add('Température');
      if (entreprise['necessiteSecuriteRenforcee'] == true)
        besoinsSpeciaux.add('Sécurité');
      if (entreprise['produitsDangereux'] == true)
        besoinsSpeciaux.add('Dangereux');
      if (entreprise['necessiteManutentionSpeciale'] == true)
        besoinsSpeciaux.add('Manutention');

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
            'derniereModificationPar':
                'admin', // TODO: Remplacer par l'utilisateur connecté
          },
          merge: true,
        );

        setState(() {
          _entrepriseActiveStatus[entreprise['idEntreprise']] = !currentStatus;
          final index = _localEntreprises.indexWhere(
              (e) => e['idEntreprise'] == entreprise['idEntreprise']);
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
    _showInfoMessage(
        'Fonction "Voir les produits" à implémenter - ${nombreProduits} produit(s) stocké(s)');

    // TODO: Naviguer vers la page des produits de l'entreprise
    // Navigator.push(context, MaterialPageRoute(
    //   builder: (context) => ProduitsEntreprisePage(entrepriseId: entreprise['idEntreprise'])
    // ));
  }

  void _viewEntrepriseDetails(Map<String, dynamic> entreprise) {
    final espaceUtilise = entreprise['espaceUtilise'] ?? 0;
    final espaceAlloue = entreprise['espaceAlloue'] ?? 0;
    final tauxOccupation =
        espaceAlloue > 0 ? (espaceUtilise / espaceAlloue * 100).round() : 0;

    _showInfoMessage(
        'Détails: ${tauxOccupation}% d\'occupation (${espaceUtilise}/${espaceAlloue}m²)');

    // TODO: Afficher un dialog avec tous les détails de l'entreprise
  }

  void _duplicateEntreprise(Map<String, dynamic> entreprise) {
    final Map<String, dynamic> duplicatedEntreprise = Map.from(entreprise);

    // Modifier les champs pour la duplication
    duplicatedEntreprise.remove('idEntreprise'); // Nouveau ID sera généré
    duplicatedEntreprise['nomEntreprise'] =
        '${entreprise['nomEntreprise']} (Copie)';
    duplicatedEntreprise['dateCreation'] = Timestamp.now();
    duplicatedEntreprise['lastModified'] = null;
    duplicatedEntreprise['nombreProduits'] = 0;
    duplicatedEntreprise['produitsStockes'] = [];
    duplicatedEntreprise['espaceUtilise'] = 0;

    setState(() {
      _entrepriseAModifier = duplicatedEntreprise;
      _showModificationPanel = false; // Utiliser le formulaire principal
    });

    _showInfoMessage(
        'Entreprise dupliquée - modifiez les informations et sauvegardez');
  }

  // ===== STATISTIQUES ET MÉTRIQUES =====
  Map<String, dynamic> _getStatistiques() {
    int totalEntreprises = _localEntreprises.length;
    int entreprisesActives =
        _localEntreprises.where((e) => e['isActif'] == true).length;
    int totalProduits = _localEntreprises.fold(
        0, (sum, e) => sum + ((e['nombreProduits'] ?? 0) as int));
    int contratsActifs =
        _localEntreprises.where((e) => _hasContratActif(e)).length;
    int besoinsSpeciaux = _localEntreprises
        .where((e) =>
            e['necessiteTemperatureControlee'] == true ||
            e['necessiteSecuriteRenforcee'] == true ||
            e['produitsDangereux'] == true ||
            e['necessiteManutentionSpeciale'] == true)
        .length;

    double espaceTotal =
        _localEntreprises.fold(0.0, (sum, e) => sum + (e['espaceAlloue'] ?? 0));
    double espaceUtilise = _localEntreprises.fold(
        0.0, (sum, e) => sum + (e['espaceUtilise'] ?? 0));
    double tauxOccupationGlobal =
        espaceTotal > 0 ? (espaceUtilise / espaceTotal * 100) : 0;

    return {
      'totalEntreprises': totalEntreprises,
      'entreprisesActives': entreprisesActives,
      'totalProduits': totalProduits,
      'contratsActifs': contratsActifs,
      'besoinsSpeciaux': besoinsSpeciaux,
      'espaceTotal': espaceTotal,
      'espaceUtilise': espaceUtilise,
      'tauxOccupationGlobal': tauxOccupationGlobal,
    };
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

  // ===== ÉTAT DE CHARGEMENT INITIAL =====
  Widget _buildInitialLoadingState() {
    return WidgetChargementYedie.elegante(
      message: 'Chargement des entreprises...',
      couleurPrimaire: AppColors.orange,
      couleurFond: Colors.white,
    );
  }

  // ===== HEADER AVEC STATISTIQUES =====

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Stack(
        children: [
          Column(
            children: [
              // ===== HEADER AVEC STATISTIQUES =====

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
          if (_showModificationPanel && _entrepriseAModifier != null)
            ModifierEntrepriseYedieOrdi(
              entreprise: _entrepriseAModifier!,
              onModified: _onEntrepriseModified,
              onClose: _closeModificationPanel,
            ),
        ],
      ),
    );
  }

  // ===== LAYOUT FIXE EN 2 COLONNES =====
  Widget _buildFixedTwoColumnLayout() {
    return Row(
      children: [
        // ===== COLONNE GAUCHE - LISTE DES ENTREPRISES =====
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
            child: AjouterEntrepriseYedieOrdi(
              onEntrepriseSaved: _onEntrepriseSaved,
              entrepriseAModifier: _entrepriseAModifier,
            ),
          ),
        ),
      ],
    );
  }
}
