import 'dart:ui';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_ajustement_yedie.dart' as AjustementClasses;
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_ajustement_yedie.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_selection_entreprise.dart';

class AjustementDeStockProduitPhone extends StatefulWidget {
  final Function(AjustementClasses.AjustementStockYedie)? onAjustementCreated;
  final Map<String, dynamic>? userData;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;
  final EntreeStockYedie? entreeExistante;
  final bool showEntreeInfo;

  final String? magasinId;

  const AjustementDeStockProduitPhone(
      {super.key,
      this.onAjustementCreated,
      this.userData,
      this.onSheetOpen,
      this.onSheetClose,
      this.entreeExistante,
      this.showEntreeInfo = false,
      this.magasinId});

  @override
  State<AjustementDeStockProduitPhone> createState() =>
      _AjustementDeStockProduitPhoneState();
}

class _AjustementDeStockProduitPhoneState
    extends State<AjustementDeStockProduitPhone> {
  // ===== CONTRÔLEURS =====
  final TextEditingController _commentairesController = TextEditingController();

  // ===== VARIABLES D'ÉTAT =====
  EntrepriseYedie? _entrepriseSelectionnee;
  List<EntrepriseYedie> _entreprises = [];
  List<ProduitYedie> _produitsDisponibles = [];
  List<StockProduitYedie> _produitsEnStock = [];
  List<AjustementItemSimple> _ajustementItems = [];
  DateTime? _dateAjustement = DateTime.now();
  bool _isLoading = false;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;

  // ===== DONNÉES UTILISATEUR =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;

  String? _magasinId; // NOUVEAU
  String? _nomMagasin; // NOUVEAU

  @override
  void initState() {
    super.initState();
    print('📱 BottomSheet ajustement stock - initState()');
    _initializeUserData();
    _chargerEntreprises();

    if (widget.showEntreeInfo && widget.entreeExistante != null) {
      _preSelectionnerEntrepriseFromEntree();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
  }

  // 1. Dans _initializeUserData(), remplacez par :
  void _initializeUserData() {
    _userData = widget.userData;
    _magasinId = widget.magasinId; // ✅ ASSIGNATION IMMÉDIATE

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('🏪 Ajustement initialisé pour magasin ID: $_magasinId');

    // ✅ CHARGEMENT ASYNCHRONE DU NOM EN ARRIÈRE-PLAN
    _loadMagasinName();
  }

// 2. NOUVELLE MÉTHODE SÉPARÉE pour charger le nom du magasin
  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {}); // Rafraîchir l'UI avec le nom
        }
      } catch (e) {
        print('❌ Erreur récupération nom magasin: $e');
        _nomMagasin = 'Magasin $_magasinId';
        if (mounted) {
          setState(() {});
        }
      }
    } else {
      _nomMagasin = 'Magasin Inconnu';
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _commentairesController.dispose();
    for (var item in _ajustementItems) {
      item.dispose();
    }
    super.dispose();
  }

  // ===== FERMETURE =====
  void _fermerBottomSheet() {
    try {
      if (widget.onSheetClose != null) {
        widget.onSheetClose!();
      }

      // ✅ SOLUTION: Vérifier si on peut encore faire pop()
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      print('❌ Erreur lors de la fermeture: $e');
    }
  }

  bool _isProductAlreadyAdjusted(String nomProduit) {
    int count = _ajustementItems
        .where((item) => item.selectedProduct == nomProduit)
        .length;
    return count > 1;
  }

  void _preSelectionnerEntrepriseFromEntree() async {
    while (_entreprises.isEmpty && _isLoading) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    try {
      final entreprise = _entreprises.firstWhere(
        (e) => e.idEntreprise == widget.entreeExistante!.idEntreprise,
      );

      setState(() {
        _entrepriseSelectionnee = entreprise;
      });

      await _chargerProduitsDisponibles();
    } catch (e) {
      _showErrorMessage('Entreprise de l\'entrée non trouvée');
    }
  } // ===== CHARGEMENT DES DONNÉES =====

  Future<void> _chargerEntreprises() async {
    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      _entreprises = snapshot.docs
          .map((doc) => EntrepriseYedie.fromMap({
                'idEntreprise': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      _entreprises.sort((a, b) => a.nomEntreprise
          .toLowerCase()
          .compareTo(b.nomEntreprise.toLowerCase()));

      setState(() {});
    } catch (e) {
      _showErrorMessage('Erreur lors du chargement des entreprises: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _chargerProduitsDisponibles() async {
    if (_entrepriseSelectionnee == null || _magasinId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Charger tous les produits disponibles
      QuerySnapshot produitSnapshot = await FirebaseFirestore.instance
          .collection('produits_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      _produitsDisponibles = produitSnapshot.docs
          .map((doc) => ProduitYedie.fromMap({
                'idProduit': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // NOUVEAU : Charger les stocks du magasin spécifique
      QuerySnapshot stockSnapshot = await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .doc(_entrepriseSelectionnee!.idEntreprise)
          .collection(
              'produits_stock_$_magasinId') // Collection spécifique au magasin
          .get();

      _produitsEnStock = stockSnapshot.docs
          .map((doc) => StockProduitYedie.fromMap({
                'idStock': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      _produitsDisponibles.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));
      _produitsEnStock.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));

      print(
          '📦 Produits en stock chargés pour magasin $_magasinId: ${_produitsEnStock.length}');

      setState(() {});
    } catch (e) {
      print('❌ Erreur chargement produits magasin: $e');
      _showErrorMessage('Erreur lors du chargement des produits: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onEntrepriseSelected(EntrepriseYedie entreprise) {
    setState(() {
      _entrepriseSelectionnee = entreprise;
      for (var item in _ajustementItems) {
        item.dispose();
      }
      _ajustementItems.clear();
    });
    _chargerProduitsDisponibles();
  }

  // ===== GESTION DES AJUSTEMENTS =====
  // 3. Dans _addNewAjustementItem(), modifiez pour gérer le cas où _nomMagasin est null :
  void _addNewAjustementItem() {
    final item = AjustementItemSimple(
      qtyController: TextEditingController(),
      motifController: TextEditingController(),
    );

    // ✅ ASSIGNATION SÉCURISÉE AVEC FALLBACK
    if (_magasinId != null) {
      final nomMagasin = _nomMagasin ?? 'Magasin $_magasinId';
      item.setMagasin(_magasinId!, nomMagasin);
    }

    setState(() {
      _ajustementItems.add(item);
    });
  }

  void _removeAjustementItem(int index) {
    setState(() {
      final item = _ajustementItems.removeAt(index);
      item.dispose();
    });
  }

  num _getStockActuel(String? nomProduit) {
    if (nomProduit == null) return 0;

    try {
      final stockProduit = _produitsEnStock.firstWhere(
        (stock) => stock.nomProduit == nomProduit,
      );
      return stockProduit.quantiteEnStock;
    } catch (e) {
      return 0;
    }
  }

  String _getUniteProduit(String? nomProduit) {
    if (nomProduit == null) return 'Pièce';

    try {
      final produit = _produitsDisponibles.firstWhere(
        (p) => p.nomProduit == nomProduit,
      );
      return produit.unite ?? 'Pièce';
    } catch (e) {
      return 'Pièce';
    }
  }

  // 4. Dans _validateForm(), améliorer la validation :
  bool _validateForm() {
    // ✅ VALIDATION ROBUSTE AVEC MESSAGES CLAIRS
    if (_magasinId == null || _magasinId!.isEmpty) {
      _showErrorMessage('Erreur: Aucun magasin spécifié pour l\'ajustement');
      return false;
    }

    if (_entrepriseSelectionnee == null) {
      _showErrorMessage('Veuillez sélectionner une entreprise');
      return false;
    }

    if (_ajustementItems.isEmpty) {
      _showErrorMessage('Veuillez ajouter au moins un ajustement');
      return false;
    }

    // Reste de la validation...
    for (int i = 0; i < _ajustementItems.length; i++) {
      final item = _ajustementItems[i];

      if (!item.isValid) {
        _showErrorMessage(
            'Veuillez compléter correctement l\'ajustement ligne ${i + 1}');
        return false;
      }

      if (item.stockResultant < 0) {
        _showErrorMessage(
            'L\'ajustement ligne ${i + 1} génère un stock négatif (${item.stockResultant})');
        return false;
      }
    }

    return true;
  }

  // ===== SAUVEGARDE OPTIMISÉE MOBILE =====
  Future<void> _saveAjustements() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      // ✅ TRIPLE VÉRIFICATION AVEC FALLBACKS MULTIPLES
      final magasinId = _magasinId ?? widget.magasinId;
      final nomMagasin = _nomMagasin ??
          (_magasinId != null
              ? 'Magasin $_magasinId'
              : 'Magasin ${widget.magasinId}');

      print('🔧 DEBUG - magasinId: $magasinId');
      print('🔧 DEBUG - nomMagasin: $nomMagasin');
      print('🔧 DEBUG - _magasinId: $_magasinId');
      print('🔧 DEBUG - widget.magasinId: ${widget.magasinId}');

      if (magasinId == null || magasinId.isEmpty) {
        throw Exception(
            'ID du magasin manquant - impossible de continuer l\'ajustement');
      }

      if (nomMagasin == null || nomMagasin.isEmpty) {
        throw Exception(
            'Nom du magasin manquant - impossible de continuer l\'ajustement');
      }

      _updateProgress('Préparation des ajustements pour $nomMagasin...', 0.1);

      // Reste du code identique...
      List<Map<String, dynamic>> produitsAjustesData = [];

      for (int i = 0; i < _ajustementItems.length; i++) {
        final item = _ajustementItems[i];

        _updateProgress(
            'Préparation ajustement ${i + 1}/${_ajustementItems.length}...',
            0.3 + (i * 0.2 / _ajustementItems.length));

        final produit = _produitsDisponibles.firstWhere(
          (p) => p.nomProduit == item.selectedProduct,
        );

        final mapProduitAjuste = item.toAjustementMap(
          idProduit: produit.idProduit,
          marque: produit.marque,
          modele: produit.modele,
          categorieNom: produit.categorieNom,
          imageUrl: produit.imageUrl,
          description: produit.description,
        );

        if (mapProduitAjuste != null) {
          produitsAjustesData.add(mapProduitAjuste);
        }
      }

      _updateProgress('Création de l\'ajustement consolidé...', 0.6);

      AjustementClasses.AjustementStockYedie ajustementConsolide;

      if (widget.showEntreeInfo && widget.entreeExistante != null) {
        // Validation : vérifier que l'entrée est du même magasin
        if (widget.entreeExistante!.idMagasin != magasinId) {
          throw Exception(
              'L\'entrée sélectionnée n\'appartient pas au magasin $nomMagasin');
        }

        ajustementConsolide =
            AjustementClasses.AjustementStockYedie.creerAjustementDepuisEntree(
          entreeStock: widget.entreeExistante!,
          produitsAjustesData: produitsAjustesData,
          ajustePar: _userName,
          ajusteParId: _userId,
          commentaire: _commentairesController.text.trim().isEmpty
              ? null
              : _commentairesController.text.trim(),
          motifGeneral:
              'Ajustement basé sur le bon d\'entrée ${widget.entreeExistante!.codeEntree} - Magasin $nomMagasin',
        );
      } else {
        // Ajustement manuel avec contexte magasin
        ajustementConsolide =
            AjustementClasses.AjustementStockYedie.creerAjustementManuel(
          idEntreprise: _entrepriseSelectionnee!.idEntreprise,
          nomEntreprise: _entrepriseSelectionnee!.nomEntreprise,
          idMagasin: magasinId, // ✅ UTILISER LA VARIABLE LOCALE
          nomMagasin: nomMagasin, // ✅ UTILISER LA VARIABLE LOCALE
          produitsAjustesData: produitsAjustesData,
          ajustePar: _userName,
          ajusteParId: _userId,
          commentaire: _commentairesController.text.trim().isEmpty
              ? null
              : _commentairesController.text.trim(),
          motifGeneral:
              'Ajustement manuel - ${_ajustementItems.length} produit(s) - Magasin $nomMagasin',
        );
      }

      _updateProgress('Enregistrement dans la base de données...', 0.8);

      final batch = FirebaseFirestore.instance.batch();

      final ajustementRef = FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .doc(_entrepriseSelectionnee!.idEntreprise)
          .collection('ajustements')
          .doc(ajustementConsolide.idAjustement);

      batch.set(ajustementRef, ajustementConsolide.toMap());

      // NOUVEAU : Mettre à jour les stocks dans la collection spécifique du magasin
      for (var produitAjuste in produitsAjustesData) {
        final stockRef = FirebaseFirestore.instance
            .collection('entreprises_yedie')
            .doc(_entrepriseSelectionnee!.idEntreprise)
            .collection(
                'produits_stock_$magasinId') // ✅ UTILISER LA VARIABLE LOCALE
            .doc(produitAjuste['idProduit']);

        batch.update(stockRef, {
          'quantiteEnStock': produitAjuste['quantiteApres'],
          'statut': produitAjuste['quantiteApres'] > 0 ? 'en_stock' : 'rupture',
          'lastModified': Timestamp.now(),
          'lastAjustementDate': Timestamp.now(),
          'lastAjustementCode': ajustementConsolide.codeAjustement,
          'lastAjustementMagasin': nomMagasin, // ✅ UTILISER LA VARIABLE LOCALE
        });
      }

      if (widget.showEntreeInfo && widget.entreeExistante != null) {
        final entreeRef = FirebaseFirestore.instance
            .collection('entreprises_yedie')
            .doc(_entrepriseSelectionnee!.idEntreprise)
            .collection('entrees')
            .doc(widget.entreeExistante!.idEntree);

        batch.update(entreeRef, {
          'hasAdjustments': true,
          'lastAjustementDate': Timestamp.now(),
          'lastAjustementCode': ajustementConsolide.codeAjustement,
          'adjustmentCodes':
              FieldValue.arrayUnion([ajustementConsolide.codeAjustement]),
        });
      }

      _updateProgress('Finalisation...', 0.9);
      await batch.commit();

      _updateProgress('Terminé!', 1.0);

      if (widget.onAjustementCreated != null) {
        widget.onAjustementCreated!(ajustementConsolide);
      }

      _resetForm();
      _showSuccessMessage(
          'Ajustement créé avec succès: ${ajustementConsolide.nombreProduitsAjustes} produit(s) ajusté(s)');

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerBottomSheet();
        }
      });
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde mobile ajustement: $e');
      _showErrorMessage('Erreur: $e');
    } finally {
      if (mounted) {
        // Optionnel: fermer après un délai plus court
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        });
      }
    }
  }

  // ===== UTILITAIRES =====
  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  void _resetForm() {
    _commentairesController.clear();
    _dateAjustement = DateTime.now();

    for (var item in _ajustementItems) {
      item.dispose();
    }
    _ajustementItems.clear();

    setState(() {});
  } // ===== MESSAGES OPTIMISÉS MOBILE =====

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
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
        ),
      );
    }
  }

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
        ),
      );
    }
  }

  // ===== WIDGETS DE STRUCTURE MOBILE =====
  Widget _buildMobileSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Color? backgroundColor,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.orange.withOpacity(0.08),
                  AppColors.orange.withOpacity(0.12),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.orange.withOpacity(0.1),
            AppColors.orange.withOpacity(0.05),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.orange.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              _isCreating ? Icons.hourglass_empty : Icons.tune,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isCreating
                      ? 'Ajustement en cours...'
                      : widget.showEntreeInfo
                          ? 'Ajustement sur entrée'
                          : 'Nouvel ajustement stock',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isCreating ? _progressMessage : 'Interface mobile optimisée',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isCreating ? null : _fermerBottomSheet,
            icon: const Icon(Icons.close, color: Colors.grey),
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey.shade100,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileProgressBar() {
    if (!_isCreating) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      color: Colors.white,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _progressValue,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(_progressValue * 100).toInt()}% - $_progressMessage',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.orange,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileActionButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            spreadRadius: 1,
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      _isCreating ? Colors.grey.shade300 : Colors.grey.shade400,
                  width: 1.5,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isCreating ? null : _fermerBottomSheet,
                  child: Center(
                    child: Text(
                      'ANNULER',
                      style: TextStyle(
                        color: _isCreating
                            ? Colors.grey.shade400
                            : Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: _isCreating || _entrepriseSelectionnee == null
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.orange,
                          AppColors.orange.withOpacity(0.8),
                        ],
                      ),
                color: _isCreating || _entrepriseSelectionnee == null
                    ? Colors.grey.shade400
                    : null,
                boxShadow: _isCreating || _entrepriseSelectionnee == null
                    ? null
                    : [
                        BoxShadow(
                          color: AppColors.orange.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isCreating || _entrepriseSelectionnee == null
                      ? null
                      : _saveAjustements,
                  child: Center(
                    child: _isCreating
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.tune,
                                color: Colors.white,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'AJUSTER STOCKS',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileEmptyAjustementState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.tune,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              "Aucun ajustement ajouté",
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Ajoutez des ajustements pour continuer",
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileInfoMessage() {
    if (_entrepriseSelectionnee != null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        children: [
          Icon(
            Icons.info_outline,
            size: 48,
            color: Colors.blue.shade600,
          ),
          const SizedBox(height: 12),
          Text(
            'Sélectionnez une entreprise pour continuer',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Une fois l\'entreprise sélectionnée, vous pourrez ajouter des ajustements de stock.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.blue.shade700,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ===== WIDGETS D'INFORMATIONS D'ENTRÉE =====
  Widget _buildMobileInfoEntreeWidget() {
    final entree = widget.entreeExistante!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMobileInfoItem(
            'Code d\'entrée',
            entree.codeEntree,
            Icons.qr_code_2_outlined,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildMobileInfoItem(
                  'Fournisseur',
                  entree.fournisseur ?? 'Non renseigné',
                  Icons.person_outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMobileInfoItem(
                  'Facture',
                  entree.numeroFacture ?? 'Non renseigné',
                  Icons.receipt_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildMobileInfoItem(
            'Date d\'entrée',
            '${entree.dateEntree.toDate().day.toString().padLeft(2, '0')}/'
                '${entree.dateEntree.toDate().month.toString().padLeft(2, '0')}/'
                '${entree.dateEntree.toDate().year}',
            Icons.calendar_today_outlined,
          ),
          if (entree.commentaire != null && entree.commentaire!.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildMobileInfoItem(
              'Commentaire',
              entree.commentaire!,
              Icons.comment_outlined,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobileInfoItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.orange),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileProduitsEntreeWidget() {
    final produits = widget.entreeExistante!.produits;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: List.generate(produits.length, (index) {
          final produit = produits[index];
          final stockActuel = _getStockActuel(produit['nomProduit']);

          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: index < produits.length - 1
                      ? Colors.grey.shade200
                      : Colors.transparent,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        produit['nomProduit'] ?? 'Produit inconnu',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Stock: ${stockActuel.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Avant: ${produit['quantiteAvant']?.toStringAsFixed(0) ?? '0'}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Entrée: +${produit['quantite']?.toStringAsFixed(0) ?? '0'}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ===== RÉSUMÉ DES AJUSTEMENTS =====
  Widget _buildMobileResumeAjustements() {
    if (_ajustementItems.isEmpty) {
      return const SizedBox.shrink();
    }

    int validAjustements =
        _ajustementItems.where((item) => item.isValid).length;
    int totalAjustements = _ajustementItems.length;

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: validAjustements == totalAjustements
            ? Colors.green.shade50
            : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: validAjustements == totalAjustements
              ? Colors.green.shade200
              : Colors.orange.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            validAjustements == totalAjustements
                ? Icons.check_circle_outline
                : Icons.warning_amber_outlined,
            color: validAjustements == totalAjustements
                ? Colors.green
                : Colors.orange,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              validAjustements == totalAjustements
                  ? '$totalAjustements ajustement(s) prêt(s) à être enregistré(s)'
                  : '$validAjustements/$totalAjustements ajustement(s) valide(s)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: validAjustements == totalAjustements
                    ? Colors.green.shade700
                    : Colors.orange.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== MÉTHODE BUILD PRINCIPALE MOBILE =====
  @override
  Widget build(BuildContext context) {
    print('📱 BottomSheet ajustement stock - build()');

    return DraggableScrollableSheet(
      initialChildSize: 0.95,
      minChildSize: 0.6,
      maxChildSize: 0.98,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== POIGNÉE DU BOTTOM SHEET =====
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // ===== HEADER MOBILE =====
            _buildMobileHeader(),

            // ===== BARRE DE PROGRESSION =====
            _buildMobileProgressBar(),

            // ===== CONTENU DU FORMULAIRE =====
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.grey.shade50,
                      Colors.white,
                    ],
                  ),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ===== SÉLECTION D'ENTREPRISE =====
                      if (_isLoading && _entreprises.isEmpty)
                        Center(
                          child: CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(AppColors.orange),
                          ),
                        )
                      else
                        IgnorePointer(
                          ignoring: widget.showEntreeInfo,
                          child: Opacity(
                            opacity: widget.showEntreeInfo ? 0.6 : 1.0,
                            child: WidgetSelectionEntreprise(
                              entreprises: _entreprises,
                              selectedEntrepriseId:
                                  _entrepriseSelectionnee?.idEntreprise,
                              onEntrepriseSelected: _onEntrepriseSelected,
                              primaryColor: AppColors.orange,
                              backgroundColor: Colors.white,
                              borderRadius: 12.0,
                              padding: const EdgeInsets.all(12.0),
                              initialVisibleCount: 2,
                              enableSearch: true,
                              searchHint: 'Rechercher une entreprise...',
                              emptyMessage: 'Aucune entreprise trouvée',
                              itemHeight: 70.0,
                              showCountryFlag: false,
                              showExpandButton: true,
                              showOnlyActive: true,
                              showContractStatus: false,
                              showProductCount: true,
                            ),
                          ),
                        ),
                      SizedBox(height: 16),
                      // ===== INFORMATIONS DE L'ENTRÉE (si applicable) =====
                      if (widget.showEntreeInfo &&
                          widget.entreeExistante != null) ...[
                        _buildMobileSection(
                          title: 'Informations du bon d\'entrée',
                          icon: Icons.receipt_long_outlined,
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: AppColors.orange.withOpacity(0.3)),
                            ),
                            child: Text(
                              widget.entreeExistante!.codeEntree,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                              ),
                            ),
                          ),
                          children: [
                            _buildMobileInfoEntreeWidget(),
                          ],
                        ),
                        _buildMobileSection(
                          title: 'Produits du bon d\'entrée',
                          icon: Icons.inventory_2_outlined,
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: Colors.green.withOpacity(0.3)),
                            ),
                            child: Text(
                              '${widget.entreeExistante!.nombreProduits} produit(s)',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ),
                          children: [
                            _buildMobileProduitsEntreeWidget(),
                          ],
                        ),
                      ],

                      // ===== COMMENTAIRES =====
                      _buildMobileSection(
                        title: 'Commentaires',
                        icon: Icons.comment_outlined,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _commentairesController,
                            hint: 'Commentaires sur l\'ajustement (optionnel)',
                            prefixIcon: Icons.comment_outlined,
                            onTap: () {},
                            maxLines: 3,
                          ),
                        ],
                      ),

                      // ===== GESTION DES AJUSTEMENTS =====
                      _buildMobileSection(
                        title: 'Ajustements de stock',
                        icon: Icons.tune,
                        trailing: _ajustementItems.isNotEmpty
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.orange.withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.tune,
                                      size: 14,
                                      color: AppColors.orange,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${_ajustementItems.length}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.orange,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : null,
                        children: [
                          // Bouton ajouter ajustement
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            child: ElevatedButton.icon(
                              onPressed: _entrepriseSelectionnee != null
                                  ? _addNewAjustementItem
                                  : null,
                              icon: const Icon(Icons.add,
                                  color: Colors.white, size: 18),
                              label: const Text(
                                "Ajouter un ajustement",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 14),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _entrepriseSelectionnee != null
                                    ? AppColors.orange
                                    : Colors.grey.shade400,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),

                          // Liste des ajustements
                          if (_ajustementItems.isEmpty)
                            _buildMobileEmptyAjustementState()
                          else
                            ...List.generate(_ajustementItems.length, (index) {
                              final item = _ajustementItems[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ModelAjustementStockResponsive(
                                  selectedProduct: item.selectedProduct,
                                  availableProducts: _produitsDisponibles
                                      .map((p) => p.nomProduit)
                                      .toList(),
                                  onProductSelected: (product) {
                                    if (_entrepriseSelectionnee == null) return;

                                    // Vérifier les doublons
                                    bool isDuplicate = false;
                                    int duplicateIndex = -1;

                                    for (int i = 0;
                                        i < _ajustementItems.length;
                                        i++) {
                                      var otherItem = _ajustementItems[i];
                                      if (otherItem != item &&
                                          otherItem.selectedProduct ==
                                              product) {
                                        isDuplicate = true;
                                        duplicateIndex = i + 1;
                                        break;
                                      }
                                    }

                                    if (isDuplicate) {
                                      _showErrorMessage(
                                          'Ce produit est déjà présent dans l\'ajustement ligne $duplicateIndex. '
                                          'Chaque produit ne peut être ajusté qu\'une seule fois.');
                                      return;
                                    }

                                    setState(() {
                                      item.selectedProduct = product;
                                      if (product != null) {
                                        item.unitType =
                                            _getUniteProduit(product);
                                        item.currentStock =
                                            _getStockActuel(product);
                                        item.isAlreadyAdjusted =
                                            _isProductAlreadyAdjusted(product);
                                      }
                                    });
                                  },
                                  unitType: item.unitType,
                                  currentStock: item.currentStock,
                                  isAlreadyAdjusted: item.isAlreadyAdjusted,
                                  qtyController: item.qtyController,
                                  motifController: item.motifController,
                                  typeAjustement: item.typeAjustement,
                                  onTypeChanged: (type) {
                                    setState(() {
                                      item.typeAjustement = type;
                                    });
                                  },
                                  onDelete: () => _removeAjustementItem(index),
                                  onChanged: () {
                                    setState(() {});
                                  },
                                  primaryColor: AppColors.orange,
                                  showPreview: true,
                                ),
                              );
                            }),
                          _buildMobileResumeAjustements(),
                        ],
                      ),

                      // ===== MESSAGE D'INFORMATION =====
                      _buildMobileInfoMessage(),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),

            // ===== BOUTONS D'ACTION =====
            _buildMobileActionButtons(),
          ],
        ),
      ),
    );
  }

  // ===== MÉTHODE STATIQUE POUR AFFICHER LE BOTTOMSHEET =====
  static Future<T?> show<T>({
    required BuildContext context,
    Function(AjustementClasses.AjustementStockYedie)? onAjustementCreated,
    Map<String, dynamic>? userData,
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    EntreeStockYedie? entreeExistante,
    bool showEntreeInfo = false,
    bool isDismissible = true,
    bool enableDrag = true,
    String? magasinId, // ✅ AJOUT DU PARAMÈTRE
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        return AjustementDeStockProduitPhone(
          onAjustementCreated: onAjustementCreated,
          userData: userData,
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
          entreeExistante: entreeExistante,
          showEntreeInfo: showEntreeInfo,
          magasinId: magasinId, // ✅ SOLUTION
        );
      },
    );
  }
}
