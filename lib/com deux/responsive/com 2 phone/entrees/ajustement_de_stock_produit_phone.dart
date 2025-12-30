import 'dart:ui';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_ajustement_com2.dart' as AjustementClasses;
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_produitscom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/donnees_produits_magasincom2.dart';
import 'package:gestion_apps/com%20deux/model_com2/widget_ajustement_com2.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';

import 'package:gestion_apps/variable/couleur.dart';

class AjustementDeStockProduitcom2Phone extends StatefulWidget {
  final void Function(AjustementClasses.AjustementStockcom2)? onAjustementCreated;
  final Map<String, dynamic>? userData;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;
  final EntreeStockcom2? entreeExistante;
  final bool showEntreeInfo;
  final String magasinId; // Obligatoire maintenant

  const AjustementDeStockProduitcom2Phone({
    super.key,
    this.onAjustementCreated,
    this.userData,
    this.onSheetOpen,
    this.onSheetClose,
    this.entreeExistante,
    this.showEntreeInfo = false,
    required this.magasinId, // Requis
  });

  @override
  State<AjustementDeStockProduitcom2Phone> createState() =>
      _AjustementDeStockProduitcom2PhoneState();
}

class _AjustementDeStockProduitcom2PhoneState
    extends State<AjustementDeStockProduitcom2Phone> {
  // ===== CONTRÔLEURS =====
  final TextEditingController _commentairesController = TextEditingController();

  // ===== VARIABLES D'ÉTAT =====
  List<Produitcom2> _produitsDisponibles = [];
  List<StockProduitcom2> _produitsEnStock = [];
  List<AjustementItemSimplecom2> _ajustementItems = [];
  DateTime? _dateAjustement = DateTime.now();
  bool _isLoading = false;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;

  // ===== DONNÉES UTILISATEUR ET MAGASIN =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    print('📱 BottomSheet ajustement stock com2 - initState()');
    _initializeUserData();
    _chargerProduitsDisponibles();

    if (widget.showEntreeInfo && widget.entreeExistante != null) {
      _preSelectionnerFromEntree();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
  }

  void _initializeUserData() {
    _userData = widget.userData;

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('🏪 Ajustement mobile initialisé pour magasin ID: ${widget.magasinId}');
    _loadMagasinName();
  }

  Future<void> _loadMagasinName() async {
    try {
      _nomMagasin = await MagasinHelper.getNomMagasin(widget.magasinId);
      print('📛 Nom du magasin mobile récupéré: $_nomMagasin');

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('❌ Erreur récupération nom magasin mobile: $e');
      _nomMagasin = 'Magasin ${widget.magasinId}';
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

  void _fermerBottomSheet() {
    try {
      if (widget.onSheetClose != null) {
        widget.onSheetClose!();
      }

      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      print('❌ Erreur lors de la fermeture mobile: $e');
    }
  }

  bool _isProductAlreadyAdjusted(String nomProduit) {
    int count = _ajustementItems
        .where((item) => item.selectedProduct == nomProduit)
        .length;
    return count > 1;
  }

  void _preSelectionnerFromEntree() async {
    if (widget.entreeExistante != null) {
      // Vérifier que l'entrée appartient bien au bon magasin
      if (widget.entreeExistante!.idMagasin != widget.magasinId) {
        _showErrorMessage('L\'entrée sélectionnée n\'appartient pas à ce magasin');
        return;
      }

      // Attendre que les produits soient chargés
      while (_produitsDisponibles.isEmpty && _isLoading) {
        await Future.delayed(const Duration(milliseconds: 100));
      }

      try {
        print('✅ Produits préchargés pour l\'entrée existante mobile com2');
      } catch (e) {
        _showErrorMessage('Erreur lors du chargement des produits de l\'entrée');
      }
    }
  }

  // ===== CHARGEMENT DES DONNÉES - HARMONISÉ AVEC VERSION ORDINATEUR =====
  Future<void> _chargerProduitsDisponibles() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print('🔄 Chargement des produits mobile pour magasin: ${widget.magasinId}');

      // ✅ CORRECTION 1: Charger tous les produits depuis la collection générale "produits_com2"
      // MÊME STRUCTURE QUE VERSION ORDINATEUR
      QuerySnapshot produitSnapshot = await FirebaseFirestore.instance
          .collection('produits_com2')
          .where('isActif', isEqualTo: true)
          .get();

      print('📦 Produits généraux trouvés mobile: ${produitSnapshot.docs.length}');

      _produitsDisponibles = produitSnapshot.docs
          .map((doc) => Produitcom2.fromMap({
                'idProduit': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // ✅ CORRECTION 2: Charger les stocks spécifiques au magasin
      // MÊME STRUCTURE QUE VERSION ORDINATEUR: magasins/{magasinId}/produits_stock
      QuerySnapshot stockSnapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .collection('produits_stock')
          .get();

      print('📊 Stocks trouvés pour magasin mobile ${widget.magasinId}: ${stockSnapshot.docs.length}');

      _produitsEnStock = stockSnapshot.docs
          .map((doc) => StockProduitcom2.fromMap({
                'idStock': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // ✅ CORRECTION 3: Si pas de stocks, initialiser les stocks à 0 pour tous les produits
      // MÊME LOGIQUE QUE VERSION ORDINATEUR
      if (_produitsEnStock.isEmpty && _produitsDisponibles.isNotEmpty) {
        print('⚠️ Aucun stock trouvé mobile, initialisation des stocks à 0');
        
        for (var produit in _produitsDisponibles) {
          _produitsEnStock.add(StockProduitcom2(
            idStock: produit.idProduit,
            idProduit: produit.idProduit,
            nomProduit: produit.nomProduit,
            quantiteEnStock: 0,
            unite: produit.unite ?? 'Pièce',
            marque: produit.marque,
            modele: produit.modele,
            categorieNom: produit.categorieNom,
            imageUrl: produit.imageUrl,
            statut: 'rupture',
            dateCreation: Timestamp.now(),
            lastModified: Timestamp.now(),
            isActif: true, 
            idMagasin: '', 
            nomMagasin: '',
          ));
        }
      }

      // ✅ CORRECTION 4: Filtrer les produits disponibles pour ne garder que ceux qui ont un stock
      // MÊME LOGIQUE QUE VERSION ORDINATEUR
      List<String> produitsAvecStock = _produitsEnStock.map((s) => s.nomProduit).toSet().toList();
      _produitsDisponibles = _produitsDisponibles
          .where((p) => produitsAvecStock.contains(p.nomProduit))
          .toList();

      _produitsDisponibles.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));
      _produitsEnStock.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));

      print('✅ Résumé chargement mobile com2:');
      print('   - Produits disponibles: ${_produitsDisponibles.length}');
      print('   - Stocks chargés: ${_produitsEnStock.length}');
      print('   - Magasin: $_nomMagasin (${widget.magasinId})');

      setState(() {});
    } catch (e) {
      print('❌ Erreur chargement produits magasin mobile com2: $e');
      _showErrorMessage('Erreur lors du chargement des produits: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // ===== GESTION DES AJUSTEMENTS =====
  void _addNewAjustementItem() {
    final item = AjustementItemSimplecom2(
      qtyController: TextEditingController(),
      motifController: TextEditingController(),
    );

    // ✅ ASSIGNATION SÉCURISÉE AVEC FALLBACK - MÊME QUE VERSION ORDINATEUR
    final nomMagasin = _nomMagasin ?? 'Magasin ${widget.magasinId}';
    item.setMagasin(widget.magasinId, nomMagasin);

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
      print('⚠️ Stock non trouvé mobile pour $nomProduit');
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

  bool _validateForm() {
    // ✅ VALIDATION ROBUSTE - MÊME QUE VERSION ORDINATEUR
    if (widget.magasinId.isEmpty) {
      _showErrorMessage('Erreur: Aucun magasin spécifié pour l\'ajustement');
      return false;
    }

    if (_ajustementItems.isEmpty) {
      _showErrorMessage('Veuillez ajouter au moins un ajustement');
      return false;
    }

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

  // ===== SAUVEGARDE - HARMONISÉE AVEC VERSION ORDINATEUR =====
  Future<void> _saveAjustements() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      final nomMagasin = _nomMagasin ?? 'Magasin ${widget.magasinId}';
      
      _updateProgress('Préparation des ajustements pour $nomMagasin...', 0.1);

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
          // ✅ NOUVEAU: Ajouter les informations du magasin - MÊME QUE VERSION ORDINATEUR
          mapProduitAjuste['idMagasin'] = widget.magasinId;
          mapProduitAjuste['nomMagasin'] = _nomMagasin!;
          produitsAjustesData.add(mapProduitAjuste);
        }
      }

      _updateProgress('Création de l\'ajustement consolidé...', 0.6);

      AjustementClasses.AjustementStockcom2 ajustementConsolide;

      if (widget.showEntreeInfo && widget.entreeExistante != null) {
        // ✅ Ajustement basé sur une entrée - vérifier que l'entrée est du même magasin
        if (widget.entreeExistante!.idMagasin != widget.magasinId) {
          throw Exception(
              'L\'entrée sélectionnée n\'appartient pas au magasin $nomMagasin');
        }

        ajustementConsolide =
            AjustementClasses.AjustementStockcom2.creerAjustementDepuisEntree(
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
        // ✅ Ajustement manuel avec contexte magasin - MÊME QUE VERSION ORDINATEUR
        ajustementConsolide =
            AjustementClasses.AjustementStockcom2.creerAjustementManuel(
          idMagasin: widget.magasinId,
          nomMagasin: nomMagasin,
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

      // ✅ CORRECTION: Enregistrer l'ajustement consolidé dans magasins - MÊME QUE VERSION ORDINATEUR
      final ajustementRef = FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .collection('ajustements')
          .doc(ajustementConsolide.idAjustement);

      batch.set(ajustementRef, ajustementConsolide.toMap());

      // ✅ CORRECTION: Mettre à jour les stocks dans magasins/{magasinId}/produits_stock
      // MÊME STRUCTURE QUE VERSION ORDINATEUR
      for (var produitAjuste in produitsAjustesData) {
        final stockRef = FirebaseFirestore.instance
            .collection('magasins')
            .doc(widget.magasinId)
            .collection('produits_stock')
            .doc(produitAjuste['idProduit']);

        // ✅ CORRECTION: Créer ou mettre à jour le document de stock - MÊME QUE VERSION ORDINATEUR
        batch.set(stockRef, {
          'idProduit': produitAjuste['idProduit'],
          'nomProduit': produitAjuste['nomProduit'],
          'quantiteEnStock': produitAjuste['quantiteApres'],
          'unite': produitAjuste['unite'],
          'marque': produitAjuste['marque'],
          'modele': produitAjuste['modele'],
          'categorieNom': produitAjuste['categorieNom'],
          'imageUrl': produitAjuste['imageUrl'],
          'statut': produitAjuste['quantiteApres'] > 0 ? 'en_stock' : 'rupture',
          'lastModified': Timestamp.now(),
          'lastAjustementDate': Timestamp.now(),
          'lastAjustementCode': ajustementConsolide.codeAjustement,
          'lastAjustementMagasin': _nomMagasin!,
          'dateCreation': Timestamp.now(),
          'isActif': true,
        }, SetOptions(merge: true));
      }

      // ✅ Mettre à jour le document du bon d'entrée si applicable - MÊME QUE VERSION ORDINATEUR
      if (widget.showEntreeInfo && widget.entreeExistante != null) {
        try {
          final entreeRef = FirebaseFirestore.instance
              .collection('magasins')
              .doc(widget.magasinId)
              .collection('entrees')  // ✅ Même structure que version ordinateur
              .doc(widget.entreeExistante!.idEntree);

          final entreeDoc = await entreeRef.get();
          if (entreeDoc.exists) {
            batch.update(entreeRef, {
              'hasAdjustments': true,
              'lastAjustementDate': Timestamp.now(),
              'lastAjustementCode': ajustementConsolide.codeAjustement,
              'lastAjustementMagasin': _nomMagasin!,
              'adjustmentCodes': FieldValue.arrayUnion([ajustementConsolide.codeAjustement]),
            });
          }
        } catch (e) {
          print('⚠️ Mise à jour entrée échouée mobile (non critique): $e');
        }
      }

      _updateProgress('Finalisation...', 0.9);
      await batch.commit();

      _updateProgress('Terminé!', 1.0);

      if (widget.onAjustementCreated != null) {
        widget.onAjustementCreated!(ajustementConsolide);
      }

      _resetForm();
      _showSuccessMessage(
          'Ajustement créé avec succès pour $nomMagasin: ${ajustementConsolide.nombreProduitsAjustes} produit(s) ajusté(s)');

      print('✅ Ajustement mobile com2 créé: ${ajustementConsolide.codeAjustement} - Magasin: $nomMagasin');

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerBottomSheet();
        }
      });
    } catch (e) {
      print('❌ Erreur création ajustement mobile com2: $e');
      _showErrorMessage('Erreur lors de la sauvegarde: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
          _progressValue = 0.0;
          _progressMessage = '';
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
  }

  // ===== MESSAGES OPTIMISÉS MOBILE =====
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
                  _isCreating
                      ? _progressMessage
                      : 'Magasin: ${_nomMagasin ?? widget.magasinId}',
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
                gradient: _isCreating || _ajustementItems.isEmpty
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.orange,
                          AppColors.orange.withOpacity(0.8),
                        ],
                      ),
                color: _isCreating || _ajustementItems.isEmpty
                    ? Colors.grey.shade400
                    : null,
                boxShadow: _isCreating || _ajustementItems.isEmpty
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
                  onTap: _isCreating || _ajustementItems.isEmpty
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
          // ✅ CORRECTION : Info magasin en premier - MÊME QUE VERSION ORDINATEUR
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.orange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.store, size: 16, color: AppColors.orange),
                const SizedBox(width: 6),
                Text(
                  'Magasin: ${entree.nomMagasin ?? _nomMagasin}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildMobileInfoItem(
                  'Saisi par',
                  entree.saisiePar ?? 'Inconnu',
                  Icons.person_pin_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMobileInfoItem(
                  'Nb produits',
                  '${entree.nombreProduits} produit(s)',
                  Icons.inventory_2_outlined,
                ),
              ),
            ],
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
        children: [
          // En-tête du tableau avec info magasin - MÊME QUE VERSION ORDINATEUR
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.store, size: 16, color: AppColors.orange),
                const SizedBox(width: 6),
                Text(
                  'Stocks actuels dans $_nomMagasin',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppColors.orange,
                  ),
                ),
              ],
            ),
          ),
          // Liste des produits
          ...List.generate(produits.length, (index) {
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              produit['nomProduit'] ?? 'Produit inconnu',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            if (produit['marque'] != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                produit['marque'],
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ],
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
                          'Avant: ${produit['quantiteAvant']?.toStringAsFixed(0) ?? '0'} ${produit['unite'] ?? ''}',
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
                          'Entrée: +${produit['quantite']?.toStringAsFixed(0) ?? '0'} ${produit['unite'] ?? ''}',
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
        ],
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
                  ? '$totalAjustements ajustement(s) prêt(s) pour $_nomMagasin'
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
    print('📱 BottomSheet ajustement stock com2 - build()');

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
                      // ===== INFORMATIONS DU MAGASIN =====
                      _buildMobileSection(
                        title: 'Magasin',
                        icon: Icons.store_outlined,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: AppColors.orange.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.store, 
                                     color: AppColors.orange, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _nomMagasin ?? 'Magasin ${widget.magasinId}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // ===== SECTION DEBUG - À supprimer en production =====
                      if (_isLoading || _produitsDisponibles.isEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.info, color: Colors.blue, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'État du chargement mobile',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('Magasin ID: ${widget.magasinId}'),
                              Text('Nom magasin: $_nomMagasin'),
                              Text('Chargement en cours: $_isLoading'),
                              Text('Produits disponibles: ${_produitsDisponibles.length}'),
                              Text('Stocks chargés: ${_produitsEnStock.length}'),
                              
                              if (_isLoading) ...[
                                const SizedBox(height: 12),
                                Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.orange),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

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
                          title: 'Produits du bon d\'entrée - $_nomMagasin',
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
                      if (_produitsDisponibles.isNotEmpty)
                        _buildMobileSection(
                          title: 'Ajustements pour $_nomMagasin',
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
                                onPressed: _produitsDisponibles.isNotEmpty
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
                                  backgroundColor: _produitsDisponibles.isNotEmpty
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
                              Center(
                                child: Text(
                                  "Aucun ajustement ajouté pour $_nomMagasin",
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              )
                            else
                              ...List.generate(_ajustementItems.length, (index) {
                                final item = _ajustementItems[index];
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ModelAjustementStockResponsivecom2(
                                    selectedProduct: item.selectedProduct,
                                    availableProducts: _produitsDisponibles
                                        .map((p) => p.nomProduit)
                                        .toList(),
                                    onProductSelected: (product) {
                                      if (_produitsDisponibles.isEmpty) return;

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

                      // ✅ Message d'attente ou d'erreur amélioré - MÊME QUE VERSION ORDINATEUR
                      if (_produitsDisponibles.isEmpty && !_isLoading) ...[
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.inventory_outlined,
                                size: 48,
                                color: Colors.orange.shade600,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Aucun produit disponible pour $_nomMagasin',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange.shade800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Les produits sont chargés depuis:\n• Collection générale: produits_com2\n• Stocks magasin: magasins/${widget.magasinId}/produits_stock',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.orange.shade600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: _chargerProduitsDisponibles,
                                icon: const Icon(Icons.refresh, color: Colors.white),
                                label: const Text(
                                  'Recharger les produits',
                                  style: TextStyle(color: Colors.white),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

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
    void Function(AjustementClasses.AjustementStockcom2)? onAjustementCreated,
    Map<String, dynamic>? userData,
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    EntreeStockcom2? entreeExistante,
    bool showEntreeInfo = false,
    bool isDismissible = true,
    bool enableDrag = true,
    required String magasinId, // Obligatoire
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        return AjustementDeStockProduitcom2Phone(
          onAjustementCreated: onAjustementCreated,
          userData: userData,
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
          entreeExistante: entreeExistante,
          showEntreeInfo: showEntreeInfo,
          magasinId: magasinId,
        );
      },
    );
  }
}