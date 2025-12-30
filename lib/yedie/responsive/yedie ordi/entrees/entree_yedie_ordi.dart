import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_ajustement_yedie.dart' as AjustementClasses;
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_entree.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/entrees/ajustement_de_stock_produit.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/entrees/formulaire_entree_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/entrees/voir_details_entree_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/entrees/widget_liste_des_entrees.dart';


class EntreeYedieOrdi extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String? magasinId;

  const EntreeYedieOrdi({
    super.key,
    this.userData,
    this.magasinId,
  });

  @override
  State<EntreeYedieOrdi> createState() => _EntreeYedieOrdiState();
}

class _EntreeYedieOrdiState extends State<EntreeYedieOrdi> {
  // ===== SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final ServiceEntreeProduitsEntrepriseYedie _serviceEntree =
      ServiceEntreeProduitsEntrepriseYedie(); // NOUVEAU SERVICE
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // ===== VARIABLES POUR LES PANNEAUX =====
  bool _showAjustementPanel = false;
  EntreeStockYedie? _selectedEntreeForAjustement;

  // ===== VARIABLES D'ÉTAT =====
  bool _isLoading = true;
  bool _isLoadingInitial = true;
  String _searchQuery = '';
  String _selectedFilter = 'Toutes';
  List<EntreeStockYedie> _localEntrees = [];
  List<EntrepriseYedie> _entreprises = [];
  List<ProduitYedie> _produits = [];
  Map<String, bool> _entreeActiveStatus = {};

  // ===== VARIABLES RESPONSIVE =====
  static const int _desktopColumns = 2;
  static const int _tabletColumns = 2;
  static const int _mobileColumns = 1;

  // ===== DONNÉES UTILISATEUR ET MAGASIN =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _magasinId;
  String? _nomMagasin;


  @override
  void initState() {
    super.initState();
    _initializeUserData();
    _initializeData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  // ===== INITIALISATION DES DONNÉES UTILISATEUR =====
  void _initializeUserData() async {
    _userData = widget.userData;
    _magasinId = widget.magasinId;

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';

      // Récupérer le nom du magasin depuis Firestore
      if (_magasinId != null) {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
      } else {
        _nomMagasin = 'Magasin Inconnu';
      }
    }

    print('🏪 Magasin initialisé: $_nomMagasin (ID: $_magasinId)');
  }

  // ===== INITIALISATION DES DONNÉES =====
  Future<void> _initializeData() async {
    setState(() {
      _isLoading = true;
      _isLoadingInitial = true;
    });

    try {
      // Initialiser les données utilisateur d'abord
      _initializeUserData();

      await _loadEntreprises();
      await _loadProduits();
      await _loadEntreesByMagasin();
      await _checkAndUpdateAdjustmentStatuses();

      print(
          '🎉 Initialisation terminée: ${_entreprises.length} entreprises, ${_localEntrees.length} entrées pour magasin $_nomMagasin');
    } catch (e) {
      print('❌ Erreur initialisation: $e');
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

  // ===== CHARGEMENT DES ENTREPRISES =====
  Future<void> _loadEntreprises() async {
    try {
      print('🏢 Début chargement entreprises...');

      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      print('📊 ${snapshot.docs.length} entreprise(s) trouvée(s)');

      final List<EntrepriseYedie> entreprises = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idEntreprise'] = doc.id;
        entreprises.add(EntrepriseYedie.fromMap(data));
      }

      entreprises.sort((a, b) => a.nomEntreprise
          .toLowerCase()
          .compareTo(b.nomEntreprise.toLowerCase()));

      if (mounted) {
        setState(() {
          _entreprises = entreprises;
        });
      }

      print('✅ ${entreprises.length} entreprise(s) chargée(s)');
    } catch (e) {
      print('❌ Erreur chargement entreprises: $e');
      throw Exception('Erreur lors du chargement des entreprises: $e');
    }
  }

  // ===== CHARGEMENT DES PRODUITS =====
  Future<void> _loadProduits() async {
    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('produits_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      final List<ProduitYedie> produits = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idProduit'] = doc.id;
        produits.add(ProduitYedie.fromMap(data));
      }

      produits.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));

      if (mounted) {
        setState(() {
          _produits = produits;
        });
      }
    } catch (e) {
      throw Exception('Erreur lors du chargement des produits: $e');
    }
  }

  // ===== NOUVELLE MÉTHODE - CHARGEMENT DES ENTRÉES PAR MAGASIN =====
  Future<void> _loadEntreesByMagasin() async {
    try {
      if (_magasinId == null) {
        print('⚠️ Aucun magasin spécifié');
        if (mounted) {
          setState(() {
            _localEntrees = [];
            _entreeActiveStatus = {};
          });
        }
        return;
      }

      final List<EntreeStockYedie> entrees = [];
      final Map<String, bool> statusMap = {};

      print('🔄 Chargement des entrées pour le magasin $_magasinId');

      // Parcourir toutes les entreprises pour récupérer les entrées de ce magasin
      for (var entreprise in _entreprises) {
        try {
          // UTILISER LE NOUVEAU SERVICE
          final entreesMagasin =
              await _serviceEntree.getHistoriqueEntreesByMagasin(
            idEntreprise: entreprise.idEntreprise,
            idMagasin: _magasinId!,
            limit: 100,
          );

          print(
              '📦 ${entreesMagasin.length} entrée(s) trouvée(s) pour ${entreprise.nomEntreprise} - Magasin $_magasinId');

          for (var entree in entreesMagasin) {
            entrees.add(entree);
            statusMap[entree.codeEntree] = true;
          }
        } catch (collectionError) {
          print(
              '❌ Erreur collection ${entreprise.nomEntreprise}: $collectionError');
          continue;
        }
      }

      // Trier par date de création (plus récentes d'abord)
      entrees.sort(
          (a, b) => b.dateCreation.toDate().compareTo(a.dateCreation.toDate()));

      if (mounted) {
        setState(() {
          _localEntrees = entrees;
          _entreeActiveStatus = statusMap;
        });
      }

      print(
          '✅ Total entrées chargées pour magasin $_magasinId: ${entrees.length}');
    } catch (e) {
      print('❌ Erreur général chargement entrées par magasin: $e');
      throw Exception('Erreur lors du chargement des entrées: $e');
    }
  }

  // ===== MÉTHODES DE GESTION DES PANNEAUX =====
  void _openAjustementPanel(EntreeStockYedie entree) {
    setState(() {
      _selectedEntreeForAjustement = entree;
      _showAjustementPanel = true;
    });
  }

  void _closeAjustementPanel() {
    setState(() {
      _showAjustementPanel = false;
      _selectedEntreeForAjustement = null;
    });
  }

  void _openDetailsScreen(EntreeStockYedie entree) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => VoirDetailsEntreeYedie(entree: entree),
      ),
    );
  }

  // ===== CALLBACK APRÈS CRÉATION D'AJUSTEMENT =====
  Future<void> _updateEntreeAdjustmentStatus(
      String idEntreprise, String idEntree, bool hasAdjustments) async {
    try {
      await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('entrees')
          .doc(idEntree)
          .update({'hasAdjustments': hasAdjustments});

      print('✅ Statut d\'ajustement mis à jour pour entrée $idEntree');
    } catch (e) {
      print('❌ Erreur mise à jour statut ajustement: $e');
    }
  }

  void _onAjustementCreated(
      AjustementClasses.AjustementStockYedie ajustement) async {
    try {
      if (_selectedEntreeForAjustement != null) {
        await _updateEntreeAdjustmentStatus(
            _selectedEntreeForAjustement!.idEntreprise,
            _selectedEntreeForAjustement!.idEntree,
            true);

        setState(() {
          final index = _localEntrees.indexWhere(
              (e) => e.idEntree == _selectedEntreeForAjustement!.idEntree);
          if (index != -1) {
            // Créer une nouvelle instance avec hasAdjustments = true
            final updatedEntree = EntreeStockYedie(
              idEntree: _localEntrees[index].idEntree,
              codeEntree: _localEntrees[index].codeEntree,
              idEntreprise: _localEntrees[index].idEntreprise,
              nomEntreprise: _localEntrees[index].nomEntreprise,
              idMagasin: _localEntrees[index].idMagasin, // NOUVEAU
              nomMagasin: _localEntrees[index].nomMagasin, // NOUVEAU
              numeroFacture: _localEntrees[index].numeroFacture,
              fournisseur: _localEntrees[index].fournisseur,
              commentaire: _localEntrees[index].commentaire,
              dateEntree: _localEntrees[index].dateEntree,
              saisiePar: _localEntrees[index].saisiePar,
              saisieParId: _localEntrees[index].saisieParId,
              produits: _localEntrees[index].produits,
              nombreProduits: _localEntrees[index].nombreProduits,
              quantiteTotale: _localEntrees[index].quantiteTotale,
              dateCreation: _localEntrees[index].dateCreation,
              typeEntree: _localEntrees[index].typeEntree,
              hasAdjustments: true,
            );

            _localEntrees[index] = updatedEntree;
          }
        });
      }

      _showSuccessMessage(
          'Ajustement créé avec succès (Code: ${ajustement.codeAjustement})');
      _closeAjustementPanel();
    } catch (e) {
      print('❌ Erreur lors de la création d\'ajustement: $e');
      _showErrorMessage('Erreur lors de la sauvegarde de l\'ajustement');
      _closeAjustementPanel();

      await _refreshEntrees();
    }
  }

  Future<void> _checkAndUpdateAdjustmentStatuses() async {
    try {
      print('🔍 Vérification des statuts d\'ajustement...');

      for (int i = 0; i < _localEntrees.length; i++) {
        final entree = _localEntrees[i];

        if (entree.hasAdjustments == null) {
          bool hasAdjustments = false;

          for (final produit in entree.produits) {
            final ajustements = await FirebaseFirestore.instance
                .collection('entreprises_yedie')
                .doc(entree.idEntreprise)
                .collection('ajustements')
                .where('idProduit', isEqualTo: produit['idProduit'])
                .where('idMagasin',
                    isEqualTo: entree.idMagasin) // NOUVEAU FILTRE
                .where('isActif', isEqualTo: true)
                .limit(1)
                .get();

            if (ajustements.docs.isNotEmpty) {
              hasAdjustments = true;
              break;
            }
          }

          if (hasAdjustments) {
            await _updateEntreeAdjustmentStatus(
                entree.idEntreprise, entree.idEntree, true);

            setState(() {
              final updatedEntree = EntreeStockYedie(
                idEntree: entree.idEntree,
                codeEntree: entree.codeEntree,
                idEntreprise: entree.idEntreprise,
                nomEntreprise: entree.nomEntreprise,
                idMagasin: entree.idMagasin, // NOUVEAU
                nomMagasin: entree.nomMagasin, // NOUVEAU
                numeroFacture: entree.numeroFacture,
                fournisseur: entree.fournisseur,
                commentaire: entree.commentaire,
                dateEntree: entree.dateEntree,
                saisiePar: entree.saisiePar,
                saisieParId: entree.saisieParId,
                produits: entree.produits,
                nombreProduits: entree.nombreProduits,
                quantiteTotale: entree.quantiteTotale,
                dateCreation: entree.dateCreation,
                typeEntree: entree.typeEntree,
                hasAdjustments: true,
              );

              _localEntrees[i] = updatedEntree;
            });
          }
        }
      }

      print('✅ Vérification des ajustements terminée');
    } catch (e) {
      print('❌ Erreur lors de la vérification des ajustements: $e');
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

  List<EntreeStockYedie> _getFilteredEntrees() {
    List<EntreeStockYedie> filtered = List.from(_localEntrees);

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((entree) {
        final searchLower = _searchQuery.toLowerCase();
        return entree.codeEntree.toLowerCase().contains(searchLower) ||
            entree.nomEntreprise.toLowerCase().contains(searchLower) ||
            entree.nomMagasin.toLowerCase().contains(searchLower) || // NOUVEAU
            (entree.fournisseur?.toLowerCase().contains(searchLower) ??
                false) ||
            (entree.numeroFacture?.toLowerCase().contains(searchLower) ??
                false) ||
            (entree.commentaire?.toLowerCase().contains(searchLower) ??
                false) ||
            entree.produits.any((p) => (p['nomProduit'] as String? ?? '')
                .toLowerCase()
                .contains(searchLower));
      }).toList();
    }

    // Filtrage par type (reste identique)
    if (_selectedFilter != 'Toutes') {
      switch (_selectedFilter) {
        case 'Cette semaine':
          final weekAgo = DateTime.now().subtract(const Duration(days: 7));
          filtered = filtered
              .where((e) => e.dateCreation.toDate().isAfter(weekAgo))
              .toList();
          break;
        case 'Ce mois':
          final monthAgo = DateTime.now().subtract(const Duration(days: 30));
          filtered = filtered
              .where((e) => e.dateCreation.toDate().isAfter(monthAgo))
              .toList();
          break;
        case 'Actives':
          filtered = filtered
              .where((e) => _entreeActiveStatus[e.codeEntree] ?? true)
              .toList();
          break;
        case 'Annulées':
          filtered = filtered
              .where((e) => !(_entreeActiveStatus[e.codeEntree] ?? true))
              .toList();
          break;
        case 'Avec fournisseur':
          filtered = filtered
              .where((e) => e.fournisseur != null && e.fournisseur!.isNotEmpty)
              .toList();
          break;
        case 'Sans fournisseur':
          filtered = filtered
              .where((e) => e.fournisseur == null || e.fournisseur!.isEmpty)
              .toList();
          break;
        case 'Plus de 5 produits':
          filtered = filtered.where((e) => e.nombreProduits > 5).toList();
          break;
        case 'Plus de 10 items':
          filtered = filtered.where((e) => e.quantiteTotale > 10).toList();
          break;
        default:
          // Filtrer par nom d'entreprise
          filtered = filtered
              .where((e) => e.nomEntreprise == _selectedFilter)
              .toList();
          break;
      }
    }

    return filtered;
  }

  // ===== GESTION DES ACTIONS =====
  Future<void> _refreshEntrees() async {
    print('🔄 Début actualisation...');
    setState(() => _isLoading = true);

    try {
      await _loadEntreprises();
      await _loadProduits();
      await _loadEntreesByMagasin(); // UTILISE LA NOUVELLE MÉTHODE

      print('✅ Actualisation terminée');
      _showSuccessMessage(
          'Liste des entrées actualisée (${_localEntrees.length} entrées pour magasin $_magasinId)');
    } catch (e) {
      print('❌ Erreur actualisation: $e');
      _showErrorMessage('Erreur lors de l\'actualisation: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onEntreeTap(EntreeStockYedie entree) {
    _openDetailsScreen(entree);
  }

  void _onEntreeCreated(EntreeStockYedie nouvelle) async {
    await _refreshEntrees();
    _showSuccessMessage(
        'Entrée créée avec succès pour magasin $_nomMagasin (Code: ${nouvelle.codeEntree})');
  }

  Future<void> _onMenuAction(String action, EntreeStockYedie entree) async {
    switch (action) {
      case 'details':
        _openDetailsScreen(entree);
        break;
      case 'ajustement':
        _openAjustementPanel(entree);
        break;
      case 'cancel':
        await _cancelEntree(entree);
        break;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _cancelEntree(EntreeStockYedie entree) async {
    final bool? confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler l\'entrée'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Voulez-vous vraiment annuler l\'entrée "${entree.codeEntree}" ?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Code : ${entree.codeEntree}'),
                  Text('Entreprise : ${entree.nomEntreprise}'),
                  Text('Magasin : ${entree.nomMagasin}'), // NOUVEAU
                  Text('Date : ${_formatDate(entree.dateEntree.toDate())}'),
                  Text('Produits : ${entree.nombreProduits}'),
                  Text(
                      'Quantité totale : ${entree.quantiteTotale.toStringAsFixed(0)}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '⚠️ Cette action mettra à jour les stocks du magasin en soustrayant les quantités entrées.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer l\'annulation'),
          ),
        ],
      ),
    );

    if (confirmation == true) {
      try {
        setState(() {
          _entreeActiveStatus[entree.codeEntree] = false;
        });

        _showSuccessMessage(
            'Entrée "${entree.codeEntree}" annulée avec succès pour magasin ${entree.nomMagasin}');
      } catch (e) {
        _showErrorMessage('Erreur lors de l\'annulation: $e');
      }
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

  // ===== INTERFACE UTILISATEUR =====
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Stack(
        children: [
          Column(
            children: [
              // En-tête avec info magasin

              Expanded(
                child: _isLoadingInitial
                    ? _buildInitialLoadingState()
                    : _buildFixedTwoColumnLayout(),
              ),
            ],
          ),

          // Panneau d'ajustement (overlay)
          if (_showAjustementPanel && _selectedEntreeForAjustement != null)
            FormulaireAjustementYedie(
              onClose: _closeAjustementPanel,
              onAjustementCreated: _onAjustementCreated,
              userData: _userData,
              entreeExistante: _selectedEntreeForAjustement!,
              showEntreeInfo: true,
              magasinId: widget.magasinId,
            ),
        ],
      ),
    );
  }

  Widget _buildInitialLoadingState() {
    return WidgetChargementYedie.elegante(
      message: 'Chargement des entrées pour $_nomMagasin...',
      couleurPrimaire: AppColors.orange,
      couleurFond: Colors.white,
    );
  }

  Widget _buildFixedTwoColumnLayout() {
    return Row(
      children: [
        // Colonne gauche - Liste des entrées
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
            child: EntreesListWidgetYedie(
              isLoading: _isLoading,
              searchController: _searchController,
              localEntrees: _localEntrees,
              entreprises: _entreprises,
              selectedFilter: _selectedFilter,
              searchQuery: _searchQuery,
              entreeActiveStatus: _entreeActiveStatus,
              onSearchChanged: (query) => _onSearchChanged(),
              onFilterChanged: _onFilterChanged,
              onRefresh: _refreshEntrees,
              getFilteredEntrees: _getFilteredEntrees,
              onEntreeTap: _onEntreeTap,
              onMenuAction: _onMenuAction,
              crossAxisCountDesktop: _desktopColumns,
              crossAxisCountTablet: _tabletColumns,
              crossAxisCountMobile: _mobileColumns,
            ),
          ),
        ),

        Container(width: 20),

        // Colonne droite - Formulaire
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
            child: FormulaireEntreeYedie(
              onEntreeCreated: _onEntreeCreated,
              userData: _userData,
              magasinId: widget.magasinId,
            ),
          ),
        ),
      ],
    );
  }
}
