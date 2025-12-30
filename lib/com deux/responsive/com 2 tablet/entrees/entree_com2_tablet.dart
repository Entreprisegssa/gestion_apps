import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_ajustement_com2.dart'
    as AjustementClasses;
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_produitscom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_entree_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/entrer/ajustement_de_stock_produit.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/entrer/widget_liste_des_entrees.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20tablet/entrees/formualaire_entree_en_stock_tablet.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20tablet/entrees/voir_details_entree_com2_tablet.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';

import 'package:gestion_apps/variable/couleur.dart';

class Entreecom2Tablet extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String? magasinId;

  const Entreecom2Tablet({
    super.key,
    this.userData,
    this.magasinId,
  });

  @override
  State<Entreecom2Tablet> createState() => _Entreecom2TabletState();
}

class _Entreecom2TabletState extends State<Entreecom2Tablet>
    with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final ServiceEntreeProduitscom2 _serviceEntree = ServiceEntreeProduitscom2();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Animations pour tablet
  late AnimationController _fadeController;
  late AnimationController _fabController;
  late AnimationController _overlayController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _fabScaleAnimation;
  late Animation<double> _overlayOpacityAnimation;
  late Animation<double> _overlayScaleAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _slideOpacityAnimation;

  // ===== VARIABLES D'ÉTAT =====
  bool _isLoading = true;
  bool _isLoadingInitial = true;
  String _searchQuery = '';
  String _selectedFilter = 'Toutes';
  List<EntreeStockcom2> _localEntrees = [];
  List<Produitcom2> _produits = [];
  Map<String, bool> _entreeActiveStatus = {};

  // ===== PANNEAUX D'OVERLAY =====
  bool _showAjustementPanel = false;
  EntreeStockcom2? _selectedEntreeForAjustement;

  // ===== CONFIGURATION TABLET =====
  static const int _tabletColumns = 2;

  // Statistiques
  int _totalEntrees = 0;
  int _activeEntrees = 0;
  int _entriesCeMois = 0;
  int _totalProduits = 0;

  // ===== DONNÉES UTILISATEUR ET MAGASIN =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _magasinId;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeUserData();
    _initializeData();
    _searchController.addListener(_onSearchChanged);
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInOutCubic,
    ));

    _slideOpacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInOut,
    ));

    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _overlayController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut));

    _fabScaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _fabController, curve: Curves.elasticOut));

    _overlayOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _overlayController, curve: Curves.easeInOut));

    _overlayScaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _overlayController, curve: Curves.easeOutBack));

    _fadeController.forward();

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _fabController.forward();
    });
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

  @override
  void dispose() {
    _fadeController.dispose();
    _fabController.dispose();
    _overlayController.dispose();
    _slideController.dispose();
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
      // Initialiser les données utilisateur d'abord
      _initializeUserData();

      await _loadProduits();
      await _loadEntreesByMagasin();
      await _checkAndUpdateAdjustmentStatuses();

      print(
          '🎉 Initialisation terminée: ${_localEntrees.length} entrées pour magasin $_nomMagasin');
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

  // ===== CHARGEMENT DES PRODUITS =====
  Future<void> _loadProduits() async {
    try {
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('produits_com2')
          .where('isActif', isEqualTo: true)
          .get();

      final List<Produitcom2> produits = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        data['idProduit'] = doc.id;
        produits.add(Produitcom2.fromMap(data));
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

  // ===== CHARGEMENT DES ENTRÉES PAR MAGASIN - VERSION CORRIGÉE =====
  Future<void> _loadEntreesByMagasin() async {
    try {
      if (_magasinId == null) {
        print('⚠️ Aucun magasin spécifié (tablet)');
        if (mounted) {
          setState(() {
            _localEntrees = [];
            _entreeActiveStatus = {};
          });
        }
        return;
      }

      final List<EntreeStockcom2> entrees = [];
      final Map<String, bool> statusMap = {};

      print('🔄 Chargement des entrées pour le magasin $_magasinId (tablet)');

      // CORRECTION: UTILISER LA MÊME STRUCTURE QUE LA VERSION ORDINATEUR
      // Charger depuis magasins_com2/{magasinId}/entrees au lieu de la collection centralisée
      final entreesMagasin = await _serviceEntree.getHistoriqueEntreesByMagasin(
        idMagasin: _magasinId!,
        limit: 100,
      );

      print(
          '📦 ${entreesMagasin.length} entrée(s) trouvée(s) pour le magasin $_magasinId (tablet)');

      for (var entree in entreesMagasin) {
        entrees.add(entree);
        statusMap[entree.codeEntree] = true;
      }

      // Trier par date de création (plus récentes d'abord)
      entrees.sort(
          (a, b) => b.dateCreation.toDate().compareTo(a.dateCreation.toDate()));

      if (mounted) {
        setState(() {
          _localEntrees = entrees;
          _entreeActiveStatus = statusMap;
          _updateStatistics();
        });
      }

      print(
          '✅ Total entrées chargées pour magasin $_magasinId (tablet): ${entrees.length}');
    } catch (e) {
      print('❌ Erreur général chargement entrées par magasin (tablet): $e');
      throw Exception('Erreur lors du chargement des entrées: $e');
    }
  }

  void _updateStatistics() {
    _totalEntrees = _localEntrees.length;
    _activeEntrees = _localEntrees
        .where((e) => _entreeActiveStatus[e.codeEntree] ?? true)
        .length;

    final thisMonth = DateTime.now();
    _entriesCeMois = _localEntrees.where((e) {
      final entreeDate = e.dateCreation.toDate();
      return entreeDate.year == thisMonth.year &&
          entreeDate.month == thisMonth.month;
    }).length;

    _totalProduits =
        _localEntrees.fold<int>(0, (sum, e) => sum + e.nombreProduits);
  }

  // ===== VÉRIFICATION DES AJUSTEMENTS - VERSION CORRIGÉE =====
  Future<void> _checkAndUpdateAdjustmentStatuses() async {
    try {
      print('🔍 Vérification des statuts d\'ajustement (tablet)...');

      for (int i = 0; i < _localEntrees.length; i++) {
        final entree = _localEntrees[i];

        if (entree.hasAdjustments == null) {
          bool hasAdjustments = false;

          for (final produit in entree.produits) {
            // CORRECTION: UTILISER LA MÊME STRUCTURE QUE LA VERSION ORDINATEUR
            // Chercher dans magasins_com2/{magasinId}/ajustements au lieu de ajustements_com2
            final ajustements = await FirebaseFirestore.instance
                .collection('magasins_com2')
                .doc(entree.idMagasin)
                .collection('ajustements')
                .where('idProduit', isEqualTo: produit['idProduit'])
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
                entree.idMagasin, entree.idEntree, true);

            setState(() {
              final updatedEntree = EntreeStockcom2(
                idEntree: entree.idEntree,
                codeEntree: entree.codeEntree,
                idMagasin: entree.idMagasin,
                nomMagasin: entree.nomMagasin,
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

      print('✅ Vérification des ajustements terminée (tablet)');
    } catch (e) {
      print('❌ Erreur lors de la vérification des ajustements (tablet): $e');
    }
  }

  // ===== MISE À JOUR DU STATUT D'AJUSTEMENT - VERSION CORRIGÉE =====
  Future<void> _updateEntreeAdjustmentStatus(
      String idMagasin, String idEntree, bool hasAdjustments) async {
    try {
      // CORRECTION: UTILISER LA MÊME STRUCTURE QUE LA VERSION ORDINATEUR
      // Mettre à jour dans magasins_com2/{magasinId}/entrees au lieu de la collection centralisée
      await FirebaseFirestore.instance
          .collection('magasins_com2')
          .doc(idMagasin)
          .collection('entrees')
          .doc(idEntree)
          .update({'hasAdjustments': hasAdjustments});

      print('✅ Statut d\'ajustement mis à jour pour entrée $idEntree (tablet)');
    } catch (e) {
      print('❌ Erreur mise à jour statut ajustement (tablet): $e');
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

  List<EntreeStockcom2> _getFilteredEntrees() {
    List<EntreeStockcom2> filtered = List.from(_localEntrees);

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((entree) {
        final searchLower = _searchQuery.toLowerCase();
        return entree.codeEntree.toLowerCase().contains(searchLower) ||
            entree.nomMagasin.toLowerCase().contains(searchLower) ||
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

    // Filtrage par type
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
      }
    }

    return filtered;
  }

  // ===== ACTIONS DE BASE =====
  Future<void> _refreshEntrees() async {
    print('🔄 Début actualisation tablet...');
    setState(() => _isLoading = true);

    try {
      await _loadProduits();
      await _loadEntreesByMagasin();

      print('✅ Actualisation tablet terminée');
      _showSuccessMessage(
          'Liste des entrées actualisée (${_localEntrees.length} entrées pour magasin $_nomMagasin)');
    } catch (e) {
      print('❌ Erreur actualisation tablet: $e');
      _showErrorMessage('Erreur lors de l\'actualisation: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onEntreeCreated(EntreeStockcom2 nouvelles) async {
    await _refreshEntrees();
    _showSuccessMessage(
        'Entrée créée avec succès pour magasin $_nomMagasin (Code: ${nouvelles.codeEntree})');
  }

  // ===== GESTION DES PANNEAUX ET OVERLAYS =====
  void _openAjustementPanel(EntreeStockcom2 entree) {
    setState(() {
      _selectedEntreeForAjustement = entree;
      _showAjustementPanel = true;
    });
    _slideController.forward();
  }

  void _closeAjustementPanel() {
    _slideController.reverse().then((_) {
      setState(() {
        _showAjustementPanel = false;
        _selectedEntreeForAjustement = null;
      });
    });
  }

  void _openDetailsScreen(EntreeStockcom2 entree) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => VoirDetailsEntreecom2Tablet(entree: entree),
      ),
    );
  }

  void _ouvrirFormulaireAjout() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FormulaireEntreeEnStockTabletcom2(
          onEntreeCreated: _onEntreeCreated,
          userData: _userData,
          magasinId: widget.magasinId,
          onScreenOpen: () {
            print(
                '📱 Écran d\'ajout d\'entrée ouvert pour magasin $_nomMagasin');
          },
          onScreenClose: () {
            print('📱 Écran d\'ajout d\'entrée fermé');
          },
        ),
      ),
    );
  }

  // ===== CALLBACK APRÈS CRÉATION D'AJUSTEMENT =====
  void _onAjustementCreated(
      AjustementClasses.AjustementStockcom2 ajustement) async {
    try {
      if (_selectedEntreeForAjustement != null) {
        await _updateEntreeAdjustmentStatus(
            _selectedEntreeForAjustement!.idMagasin,
            _selectedEntreeForAjustement!.idEntree,
            true);

        setState(() {
          final index = _localEntrees.indexWhere(
              (e) => e.idEntree == _selectedEntreeForAjustement!.idEntree);
          if (index != -1) {
            final updatedEntree = EntreeStockcom2(
              idEntree: _localEntrees[index].idEntree,
              codeEntree: _localEntrees[index].codeEntree,
              idMagasin: _localEntrees[index].idMagasin,
              nomMagasin: _localEntrees[index].nomMagasin,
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
          'Ajustement créé avec succès pour magasin $_nomMagasin (Code: ${ajustement.codeAjustement})');
      _closeAjustementPanel();
    } catch (e) {
      print('❌ Erreur lors de la création d\'ajustement (tablet): $e');
      _showErrorMessage('Erreur lors de la sauvegarde de l\'ajustement');
      _closeAjustementPanel();
      await _refreshEntrees();
    }
  }

  // ===== GESTION DES ACTIONS DU MENU =====
  void _onEntreeTap(EntreeStockcom2 entree) {
    _openDetailsScreen(entree);
  }

  Future<void> _onMenuAction(String action, EntreeStockcom2 entree) async {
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

  // ===== ANNULATION D'UNE ENTRÉE =====
  Future<void> _cancelEntree(EntreeStockcom2 entree) async {
    final bool? confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            const Text('Annuler l\'entrée', style: TextStyle(fontSize: 20)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Voulez-vous vraiment annuler l\'entrée "${entree.codeEntree}" ?',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Code', entree.codeEntree),
                  _buildInfoRow('Magasin', entree.nomMagasin),
                  _buildInfoRow(
                      'Date', _formatDate(entree.dateEntree.toDate())),
                  _buildInfoRow('Produits', entree.nombreProduits.toString()),
                  _buildInfoRow('Quantité totale',
                      entree.quantiteTotale.toStringAsFixed(0)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Cette action mettra à jour les stocks du magasin en soustrayant les quantités entrées.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler', style: TextStyle(fontSize: 16)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Confirmer l\'annulation',
                style: TextStyle(fontSize: 16)),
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label :',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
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
                  child: Text(message, style: const TextStyle(fontSize: 16))),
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
                  child: Text(message, style: const TextStyle(fontSize: 16))),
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

  // ===== WIDGETS UTILITAIRES =====
  Widget _buildInitialLoadingState() {
    return WidgetChargementYedie.elegante(
      message: 'Chargement des entrées pour $_nomMagasin...',
      couleurPrimaire: AppColors.orange,
      couleurFond: Colors.white,
    );
  }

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
                colors: [AppColors.vert, AppColors.vert.withOpacity(0.8)],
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
                      Icon(Icons.add_shopping_cart,
                          color: Colors.white, size: 24),
                      SizedBox(width: 12),
                      Text(
                        'NOUVELLE ENTRÉE',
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

  Widget _buildRefreshBadge() {
    return AnimatedBuilder(
      animation: _fadeController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8, right: 4),
            child: FloatingActionButton.small(
              onPressed: _refreshEntrees,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.vert,
              tooltip: 'Actualiser la liste',
              child: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.vert,
                      ),
                    )
                  : const Icon(Icons.refresh, size: 20),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAjustementSlidePanel() {
    return AnimatedBuilder(
      animation: _slideController,
      builder: (context, child) {
        return Stack(
          children: [
            FadeTransition(
              opacity: _slideOpacityAnimation,
              child: GestureDetector(
                onTap: _closeAjustementPanel,
                child: Container(
                  color: Colors.black.withOpacity(0.5),
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            ),
            SlideTransition(
              position: _slideAnimation,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.85,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 25,
                        offset: const Offset(-5, 0),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                    ),
                    child: FormulaireAjustementcom2(
                      onClose: _closeAjustementPanel,
                      onAjustementCreated: _onAjustementCreated,
                      userData: _userData,
                      entreeExistante: _selectedEntreeForAjustement!,
                      showEntreeInfo: true,
                      magasinId: widget.magasinId,
                    ),
                  ),
                ),
              ),
            ),
          ],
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
            backgroundColor: Colors.grey.shade50,
            body: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: _isLoadingInitial
                          ? _buildInitialLoadingState()
                          : Container(
                              margin: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
                              child: EntreesListWidgetcom2(
                                isLoading: _isLoading,
                                searchController: _searchController,
                                localEntrees: _localEntrees,
                                selectedFilter: _selectedFilter,
                                searchQuery: _searchQuery,
                                entreeActiveStatus: _entreeActiveStatus,
                                onSearchChanged: (query) => _onSearchChanged(),
                                onFilterChanged: _onFilterChanged,
                                onRefresh: _refreshEntrees,
                                getFilteredEntrees: _getFilteredEntrees,
                                onEntreeTap: _onEntreeTap,
                                onMenuAction: _onMenuAction,
                                crossAxisCountDesktop: _tabletColumns,
                                crossAxisCountTablet: _tabletColumns,
                                crossAxisCountMobile: 1,
                              ),
                            ),
                    ),
                  ],
                ),
                if (_showAjustementPanel &&
                    _selectedEntreeForAjustement != null)
                  _buildAjustementSlidePanel(),
              ],
            ),
            floatingActionButton: _showAjustementPanel
                ? null
                : Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildRefreshBadge(),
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
