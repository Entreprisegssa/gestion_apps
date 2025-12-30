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
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/entrees/widget_liste_des_entrees.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/entrees/ajustement_de_stock_produit_phone.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/entrees/formualaire_entree_en_stock_phone.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/entrees/voir_details_entree_yedie_phone.dart';


class EntreeYediePhone extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String? magasinId;

  const EntreeYediePhone({
    super.key,
    this.userData,
    this.magasinId,
  });

  @override
  State<EntreeYediePhone> createState() => _EntreeYediePhoneState();
}

class _EntreeYediePhoneState extends State<EntreeYediePhone>
    with TickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _searchController = TextEditingController();
  final ServiceEntreeProduitsEntrepriseYedie _serviceEntree =
      ServiceEntreeProduitsEntrepriseYedie(); // NOUVEAU SERVICE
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
  List<EntreeStockYedie> _localEntrees = [];
  List<EntrepriseYedie> _entreprises = [];
  List<ProduitYedie> _produits = [];
  Map<String, bool> _entreeActiveStatus = {};

  // ===== CONFIGURATION MOBILE =====
  static const int _mobileColumns = 1;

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
    print('🔄 EntreeYediePhone - initState()');
    _initializeAnimations();
    _initializeUserData();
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
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  } // ===== INITIALISATION DES DONNÉES =====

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
      print('🏢 Début chargement entreprises (mobile)...');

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
        print('⚠️ Aucun magasin spécifié (mobile)');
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

      print('🔄 Chargement des entrées pour le magasin $_magasinId (mobile)');

      // Parcourir toutes les entreprises pour récupérer les entrées de ce magasin
      for (var entreprise in _entreprises) {
        try {
          // UTILISER LE NOUVEAU SERVICE
          final entreesMagasin =
              await _serviceEntree.getHistoriqueEntreesByMagasin(
            idEntreprise: entreprise.idEntreprise,
            idMagasin: _magasinId!,
            limit: 50, // Limite réduite pour mobile
          );

          print(
              '📦 ${entreesMagasin.length} entrée(s) trouvée(s) pour ${entreprise.nomEntreprise} - Magasin $_magasinId (mobile)');

          for (var entree in entreesMagasin) {
            entrees.add(entree);
            statusMap[entree.codeEntree] = true;
          }
        } catch (collectionError) {
          print(
              '❌ Erreur collection ${entreprise.nomEntreprise} (mobile): $collectionError');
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
          _updateStatistics();
        });
      }

      print(
          '✅ Total entrées chargées pour magasin $_magasinId (mobile): ${entrees.length}');
    } catch (e) {
      print('❌ Erreur général chargement entrées par magasin (mobile): $e');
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

  // ===== VÉRIFICATION DES AJUSTEMENTS =====
  Future<void> _checkAndUpdateAdjustmentStatuses() async {
    try {
      print('🔍 Vérification des statuts d\'ajustement (mobile)...');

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

      print('✅ Vérification des ajustements terminée (mobile)');
    } catch (e) {
      print('❌ Erreur lors de la vérification des ajustements (mobile): $e');
    }
  }

  Future<void> _updateEntreeAdjustmentStatus(
      String idEntreprise, String idEntree, bool hasAdjustments) async {
    try {
      await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .doc(idEntreprise)
          .collection('entrees')
          .doc(idEntree)
          .update({'hasAdjustments': hasAdjustments});

      print('✅ Statut d\'ajustement mis à jour pour entrée $idEntree (mobile)');
    } catch (e) {
      print('❌ Erreur mise à jour statut ajustement (mobile): $e');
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

    // Filtrage par type (reste identique mais filtre par magasin)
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
          filtered = filtered
              .where((e) => e.nomEntreprise == _selectedFilter)
              .toList();
          break;
      }
    }

    return filtered;
  }

  // ===== ACTIONS DE BASE =====
  Future<void> _refreshEntrees() async {
    print('🔄 Début actualisation mobile...');
    setState(() => _isLoading = true);

    try {
      await _loadEntreprises();
      await _loadProduits();
      await _loadEntreesByMagasin(); // UTILISE LA NOUVELLE MÉTHODE

      print('✅ Actualisation mobile terminée');
      _showSuccessMessage(
          'Liste des entrées actualisée (${_localEntrees.length} entrées pour magasin $_nomMagasin)');
    } catch (e) {
      print('❌ Erreur actualisation mobile: $e');
      _showErrorMessage('Erreur lors de l\'actualisation: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onEntreeCreated(EntreeStockYedie nouvelles) async {
    await _refreshEntrees();
    _showSuccessMessage(
        'Entrée créée avec succès pour magasin $_nomMagasin (Code: ${nouvelles.codeEntree})');
  }

  // ===== OUVERTURE DES BOTTOMSHEETS =====
  void _ouvrirBottomSheetAjout() {
    print(
        '🔘 Ouverture du BottomSheet d\'ajout entrée pour magasin $_nomMagasin...');

    try {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (context) {
          return FormulaireEntreeEnStockPhone(
            onEntreeCreated: _onEntreeCreated,
            magasinId: widget.magasinId, // NOUVEAU
            userData: _userData,
            onSheetOpen: () {
              print(
                  '✅ BottomSheet d\'ajout entrée ouvert pour magasin $_nomMagasin');
            },
            onSheetClose: () {
              print('✅ BottomSheet d\'ajout entrée fermé');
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

  void _ouvrirBottomSheetAjustement(EntreeStockYedie entree) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        return AjustementDeStockProduitPhone(
          onSheetClose: () {
            // ✅ SOLUTION: Juste logger, pas de navigation
            print('✅ BottomSheet d\'ajustement fermé');
          },
          onAjustementCreated: _onAjustementCreated,
          userData: _userData,
          entreeExistante: entree,
          showEntreeInfo: true,
          magasinId: _magasinId ?? widget.magasinId,
          onSheetOpen: () {
            print(
                '✅ BottomSheet d\'ajustement ouvert pour magasin $_nomMagasin');
          },
        );
      },
    ).then((result) {
      // ✅ SOLUTION: Gérer la fermeture ici
      print('✅ BottomSheet fermé avec résultat: $result');
      // Optionnel: actualiser les données si nécessaire
      if (result != null) {
        _refreshEntrees();
      }
    }).catchError((error) {
      print('❌ Erreur: $error');
      _showErrorMessage('Erreur: $error');
    });
  }

  // ===== OUVERTURE ÉCRAN DÉTAILS =====
  void _openDetailsScreen(EntreeStockYedie entree) {
    print(
        '🔘 Ouverture des détails pour: ${entree.codeEntree} (magasin: ${entree.nomMagasin})');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => VoirDetailsEntreeYediePhone(entree: entree),
      ),
    );
  }

  // ===== CALLBACK APRÈS CRÉATION D'AJUSTEMENT =====
  void _onAjustementCreated(
      AjustementClasses.AjustementStockYedie ajustement) async {
    try {
      print(
          '✅ Ajustement créé pour magasin $_nomMagasin: ${ajustement.codeAjustement}');

      // Mettre à jour le statut d'ajustement de l'entrée
      await _refreshEntrees();

      _showSuccessMessage(
          'Ajustement créé avec succès pour magasin $_nomMagasin (Code: ${ajustement.codeAjustement})');
    } catch (e) {
      print('❌ Erreur lors de la création d\'ajustement (mobile): $e');
      _showErrorMessage('Erreur lors de la sauvegarde de l\'ajustement');
      await _refreshEntrees();
    }
  }

  // ===== GESTION DES ACTIONS DU MENU =====
  void _onEntreeTap(EntreeStockYedie entree) {
    _openDetailsScreen(entree);
  }

  Future<void> _onMenuAction(String action, EntreeStockYedie entree) async {
    switch (action) {
      case 'details':
        _openDetailsScreen(entree);
        break;
      case 'ajustement':
        _ouvrirBottomSheetAjustement(entree);
        break;
      case 'cancel':
        await _cancelEntree(entree);
        break;
    }
  }

  // ===== ANNULATION D'UNE ENTRÉE =====
  Future<void> _cancelEntree(EntreeStockYedie entree) async {
    final bool? confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
            const SizedBox(width: 8),
            const Text('Annuler l\'entrée', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Voulez-vous vraiment annuler l\'entrée "${entree.codeEntree}" ?',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Code', entree.codeEntree),
                  _buildInfoRow('Entreprise', entree.nomEntreprise),
                  _buildInfoRow('Magasin', entree.nomMagasin), // NOUVEAU
                  _buildInfoRow(
                      'Date', _formatDate(entree.dateEntree.toDate())),
                  _buildInfoRow('Produits', entree.nombreProduits.toString()),
                  _buildInfoRow('Quantité totale',
                      entree.quantiteTotale.toStringAsFixed(0)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.red, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Cette action mettra à jour les stocks du magasin en soustrayant les quantités entrées.',
                      style: TextStyle(
                        fontSize: 11,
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
            child: const Text('Annuler', style: TextStyle(fontSize: 14)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
            ),
            child: const Text('Confirmer', style: TextStyle(fontSize: 14)),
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
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label :',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
              fontSize: 11,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              fontSize: 11,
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
          margin: const EdgeInsets.fromLTRB(4, 0, 4, 4),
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
          margin: const EdgeInsets.fromLTRB(4, 0, 4, 4),
        ),
      );
    }
  }

  // ===== ÉTAT DE CHARGEMENT MOBILE =====
  Widget _buildMobileLoadingState() {
    return WidgetChargementYedie.elegante(
      message: 'Chargement des entrées pour $_nomMagasin...',
      couleurPrimaire: AppColors.orange,
      couleurFond: Colors.white,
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
                  AppColors.vert,
                  AppColors.vert.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.vert.withOpacity(0.4),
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
                  print(
                      '🔘 FAB pressé - Ouverture du formulaire entrée pour magasin $_nomMagasin...');
                  _ouvrirBottomSheetAjout();
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_shopping_cart,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'NOUVELLE ENTRÉE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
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

  // ===== BADGE DE RAFRAÎCHISSEMENT MOBILE =====
  Widget _buildMobileRefreshBadge() {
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
              tooltip: 'Actualiser',
              child: _isLoading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.vert,
                      ),
                    )
                  : const Icon(Icons.refresh, size: 18),
            ),
          ),
        );
      },
    );
  }

  // ===== STATISTIQUES RAPIDES AVEC INFO MAGASIN =====
  Widget _buildMobileStats() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // En-tête avec nom du magasin
          Row(
            children: [
              Icon(Icons.store, color: AppColors.orange, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _nomMagasin ?? 'Magasin',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Statistiques
          Row(
            children: [
              Expanded(
                child: _buildMobileStatItem(
                  'Total',
                  _totalEntrees.toString(),
                  Icons.inventory_2,
                  AppColors.vert,
                ),
              ),
              Container(width: 1, height: 30, color: Colors.grey.shade300),
              Expanded(
                child: _buildMobileStatItem(
                  'Ce mois',
                  _entriesCeMois.toString(),
                  Icons.calendar_today,
                  Colors.blue,
                ),
              ),
              Container(width: 1, height: 30, color: Colors.grey.shade300),
              Expanded(
                child: _buildMobileStatItem(
                  'Produits',
                  _totalProduits.toString(),
                  Icons.shopping_bag,
                  Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
          ),
        ),
      ],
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
                    const SizedBox(height: 8),

                    // Statistiques rapides avec info magasin
                    if (!_isLoadingInitial && _localEntrees.isNotEmpty)
                      _buildMobileStats(),

                    // Liste des entrées
                    Expanded(
                      child: _isLoadingInitial
                          ? _buildMobileLoadingState()
                          : Container(
                              margin: const EdgeInsets.fromLTRB(4, 0, 4, 4),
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
                                crossAxisCountDesktop: 1,
                                crossAxisCountTablet: 1,
                                crossAxisCountMobile: _mobileColumns,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // ===== FLOATING ACTION BUTTONS MOBILES =====
            floatingActionButton: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Badge de rafraîchissement
                _buildMobileRefreshBadge(),
                // FAB principal d'ajout
                _buildMobileFAB(),
              ],
            ),
            floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          ),
        );
      },
    );
  }
}
