import 'dart:ui';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selecteur_date.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_entree.dart';
import 'package:gestion_apps/yedie/model%20yedie/model_produit_entree_en_stock_sans_prix.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_selection_entreprise.dart';


class FormulaireEntreeEnStockPhone extends StatefulWidget {
  final Function(EntreeStockYedie)? onEntreeCreated;
  final Map<String, dynamic>? userData;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;

  final String? magasinId;

  const FormulaireEntreeEnStockPhone({
    super.key,
    this.onEntreeCreated,
    this.userData,
    this.onSheetOpen,
    this.onSheetClose,
    this.magasinId,
  });

  @override
  State<FormulaireEntreeEnStockPhone> createState() =>
      _FormulaireEntreeEnStockPhoneState();
}

class _FormulaireEntreeEnStockPhoneState
    extends State<FormulaireEntreeEnStockPhone> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _numeroFactureController =
      TextEditingController();
  final TextEditingController _fournisseurController = TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();
  final ServiceEntreeProduitsEntrepriseYedie _serviceEntree =
      ServiceEntreeProduitsEntrepriseYedie();

  // ===== VARIABLES D'ÉTAT =====
  EntrepriseYedie? _entrepriseSelectionnee;
  List<EntrepriseYedie> _entreprises = [];
  List<ProduitYedie> _produitsDisponibles = [];
  List<ProductItemYedie> _productItems = [];
  DateTime? _dateEntree = DateTime.now();
  bool _isLoading = false;
  bool _isSubmitting = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
  String _codeEntreeGenere = '';

  // ===== DONNÉES UTILISATEUR =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    print('📱 BottomSheet entrée stock - initState()');
    _initializeUserData();
    _chargerEntreprises();
    _addNewProductItem();
    _genererCodeEntree();
    _numeroFactureController.text = _codeEntreeGenere;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
  }

  void _initializeUserData() async {
    _userData = widget.userData;

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';

      // AJOUTER ces lignes pour le magasin
      if (widget.magasinId != null) {
        _nomMagasin = await MagasinHelper.getNomMagasin(widget.magasinId!);
      } else {
        _nomMagasin = 'Magasin Inconnu';
      }
    }

    // AJOUTER ce print pour debug
    print(
        '📱 Formulaire mobile initialisé pour magasin: $_nomMagasin (ID: ${widget.magasinId})');
  }

  String _genererCodeEntree() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random random = Random();
    _codeEntreeGenere = String.fromCharCodes(Iterable.generate(
        4, (_) => chars.codeUnitAt(random.nextInt(chars.length))));

    if (_numeroFactureController.text.isEmpty ||
        _numeroFactureController.text == _codeEntreeGenere) {
      _numeroFactureController.text = _codeEntreeGenere;
    }

    return _codeEntreeGenere;
  }

  @override
  void dispose() {
    _numeroFactureController.dispose();
    _fournisseurController.dispose();
    _commentairesController.dispose();
    for (var item in _productItems) {
      item.qtyController.dispose();
    }
    super.dispose();
  }

  // ===== FERMETURE =====
  void _fermerBottomSheet() {
    if (widget.onSheetClose != null) {
      widget.onSheetClose!();
    }
    if (mounted) {
      Navigator.of(context).pop();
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

      // ✅ CORRECTION : Convertir les documents en objets EntrepriseYedie
      _entreprises = snapshot.docs
          .map((doc) => EntrepriseYedie.fromMap({
                'idEntreprise': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // Tri côté client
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
    if (_entrepriseSelectionnee == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('produits_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      _produitsDisponibles = snapshot.docs
          .map((doc) => ProduitYedie.fromMap({
                'idProduit': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      _produitsDisponibles.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));

      setState(() {});
    } catch (e) {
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
      for (var item in _productItems) {
        item.qtyController.dispose();
      }
      _productItems.clear();
      _addNewProductItem();
    });
    _chargerProduitsDisponibles();
  }

  // ===== GESTION DES PRODUITS =====
  void _addNewProductItem() {
    setState(() {
      _productItems.add(
        ProductItemYedie(
          selectedProduct: null,
          qtyController: TextEditingController(),
          unitType: 'Pièce',
        ),
      );
    });
  }

  void _removeProductItem(int index) {
    setState(() {
      final item = _productItems.removeAt(index);
      item.qtyController.dispose();
    });
  }

  // ===== VALIDATION =====
  bool _validateForm() {
    // AJOUTER cette vérification au début
    if (widget.magasinId == null || widget.magasinId!.isEmpty) {
      _showErrorMessage('Erreur: Aucun magasin spécifié');
      return false;
    }
    if (_entrepriseSelectionnee == null) {
      _showErrorMessage('Veuillez sélectionner une entreprise');
      return false;
    }

    if (_productItems.isEmpty) {
      _showErrorMessage('Veuillez ajouter au moins un produit');
      return false;
    }

    for (int i = 0; i < _productItems.length; i++) {
      final item = _productItems[i];

      if (item.selectedProduct == null) {
        _showErrorMessage(
            'Veuillez sélectionner un produit pour la ligne ${i + 1}');
        return false;
      }

      if (item.qtyController.text.isEmpty) {
        _showErrorMessage(
            'Veuillez entrer une quantité pour ${item.selectedProduct}');
        return false;
      }

      final qty = num.tryParse(item.qtyController.text);
      if (qty == null || qty <= 0) {
        _showErrorMessage(
            'Veuillez entrer une quantité valide pour ${item.selectedProduct}');
        return false;
      }
    }

    return true;
  }

  // ===== SAUVEGARDE OPTIMISÉE MOBILE =====
  // REMPLACER ENTIÈREMENT la méthode _saveEntreeStock()
  Future<void> _saveEntreeStock() async {
    print('📱 Début de la sauvegarde mobile segmentée...');

    if (!_validateForm()) return;

    setState(() {
      _isSubmitting = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      _updateProgress(
          'Préparation des données pour magasin $_nomMagasin...', 0.1);

      // Validation du magasin
      if (widget.magasinId == null || widget.magasinId!.isEmpty) {
        throw Exception('ID du magasin manquant');
      }

      _updateProgress('Préparation des produits...', 0.2);

      // Préparer la liste des produits avec informations complètes
      List<Map<String, dynamic>> produitsAjouter = [];

      for (var item in _productItems) {
        final produit = _produitsDisponibles.firstWhere(
          (p) => p.nomProduit == item.selectedProduct,
          orElse: () =>
              throw Exception('Produit "${item.selectedProduct}" introuvable'),
        );

        final quantite = num.tryParse(item.qtyController.text) ?? 0;
        if (quantite <= 0) {
          throw Exception('Quantité invalide pour ${produit.nomProduit}');
        }

        final produitMap = {
          'idProduit': produit.idProduit,
          'nomProduit': produit.nomProduit,
          'quantite': quantite,
          'unite': item.unitType,
          'marque': produit.marque,
          'modele': produit.modele,
          'categorieNom': produit.categorieNom,
          'imageUrl': produit.imageUrl,
          'description': produit.description,
        };

        produitsAjouter.add(produitMap);
      }

      _updateProgress('Création de l\'entrée via le service mobile...', 0.4);

      // UTILISER LE NOUVEAU SERVICE SEGMENTÉ
      final resultService = await _serviceEntree.creerEntreeStock(
        idEntreprise: _entrepriseSelectionnee!.idEntreprise,
        nomEntreprise: _entrepriseSelectionnee!.nomEntreprise,
        idMagasin: widget.magasinId!, // ID DU MAGASIN
        nomMagasin: _nomMagasin!, // NOM DU MAGASIN
        produitsAjouter: produitsAjouter,
        numeroFacture: _numeroFactureController.text.trim().isEmpty
            ? null
            : _numeroFactureController.text.trim(),
        fournisseur: _fournisseurController.text.trim().isEmpty
            ? null
            : _fournisseurController.text.trim(),
        commentaire: _commentairesController.text.trim().isEmpty
            ? null
            : _commentairesController.text.trim(),
        saisiePar: _userName ?? 'Utilisateur',
        saisieParId: _userId,
        typeEntree: 'achat',
      );

      _updateProgress('Finalisation...', 0.9);

      if (!resultService['success']) {
        throw Exception(resultService['message']);
      }

      _updateProgress('Entrée créée avec succès!', 1.0);

      // Récupérer l'entrée créée
      final entreeCreee = resultService['entree'] as EntreeStockYedie;

      // Callback
      if (widget.onEntreeCreated != null) {
        widget.onEntreeCreated!(entreeCreee);
      }

      _showSuccessMessage(
          'Entrée créée avec succès pour $_nomMagasin (Code: ${entreeCreee.codeEntree})');

      print(
          '✅ Entrée mobile créée: ${entreeCreee.codeEntree} - Magasin: $_nomMagasin');

      // Auto-fermeture après succès
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerBottomSheet();
        }
      });
    } catch (e) {
      print('❌ Erreur création entrée mobile: $e');
      _showErrorMessage('Erreur lors de la création de l\'entrée: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _progressValue = 0.0;
          _progressMessage = '';
        });
      }
    }
  }

  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  num _calculateTotalQuantity() {
    num total = 0;
    for (var item in _productItems) {
      if (item.selectedProduct != null && item.qtyController.text.isNotEmpty) {
        try {
          num qty = num.tryParse(item.qtyController.text) ?? 0;
          total += qty;
        } catch (e) {
          // Ignorer les erreurs de conversion
        }
      }
    }
    return total;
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
          // Header de section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.vert.withOpacity(0.08),
                  AppColors.vert.withOpacity(0.12),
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
                    color: AppColors.vert.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 20),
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
          // Contenu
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
            AppColors.vert.withOpacity(0.1),
            AppColors.vert.withOpacity(0.05),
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
              color: AppColors.vert,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.vert.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              _isSubmitting
                  ? Icons.hourglass_empty
                  : Icons.add_shopping_cart_outlined,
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
                  _isSubmitting
                      ? 'Création pour $_nomMagasin...'
                      : 'Entrée stock - $_nomMagasin', // AJOUTER nom du magasin
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isSubmitting
                      ? _progressMessage
                      : 'Interface mobile optimisée',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isSubmitting ? null : _fermerBottomSheet,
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
    if (!_isSubmitting) return const SizedBox.shrink();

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
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(_progressValue * 100).toInt()}% - $_progressMessage',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.vert,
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
          // Bouton Annuler
          Expanded(
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isSubmitting
                      ? Colors.grey.shade300
                      : Colors.grey.shade400,
                  width: 1.5,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isSubmitting ? null : _fermerBottomSheet,
                  child: Center(
                    child: Text(
                      'ANNULER',
                      style: TextStyle(
                        color: _isSubmitting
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
          // Bouton Principal
          Expanded(
            flex: 2,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: _isSubmitting || _entrepriseSelectionnee == null
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.vert,
                          AppColors.vert.withOpacity(0.8),
                        ],
                      ),
                color: _isSubmitting || _entrepriseSelectionnee == null
                    ? Colors.grey.shade400
                    : null,
                boxShadow: _isSubmitting || _entrepriseSelectionnee == null
                    ? null
                    : [
                        BoxShadow(
                          color: AppColors.vert.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _isSubmitting || _entrepriseSelectionnee == null
                      ? null
                      : _saveEntreeStock,
                  child: Center(
                    child: _isSubmitting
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
                                Icons.add_shopping_cart,
                                color: Colors.white,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'CRÉER ENTRÉE',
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

  Widget _buildMobileEmptyProductState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              "Aucun produit ajouté",
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Ajoutez des produits pour continuer",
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
            'Une fois l\'entreprise sélectionnée, vous pourrez ajouter des produits à votre entrée en stock.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.blue.shade700,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  } // ===== MÉTHODE BUILD PRINCIPALE MOBILE =====

  @override
  Widget build(BuildContext context) {
    print('📱 BottomSheet entrée stock - build()');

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
                                AlwaysStoppedAnimation<Color>(AppColors.vert),
                          ),
                        )
                      else
                        WidgetSelectionEntreprise(
                          entreprises: _entreprises,
                          selectedEntrepriseId:
                              _entrepriseSelectionnee?.idEntreprise,
                          onEntrepriseSelected: _onEntrepriseSelected,
                          primaryColor: AppColors.vert,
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
                      SizedBox(height: 16),
                      // ===== INFORMATIONS DE L'ENTRÉE =====
                      _buildMobileSection(
                        title: 'Informations de l\'entrée',
                        icon: Icons.receipt_long_outlined,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _numeroFactureController,
                            hint: 'Numéro de facture (auto-généré)',
                            prefixIcon: Icons.receipt_outlined,
                            onTap: () {},
                          ),
                          const SizedBox(height: 16),
                          ModelChampsAvecSuffixe(
                            controller: _fournisseurController,
                            hint: 'Nom du fournisseur (optionnel)',
                            prefixIcon: Icons.person_outline,
                            onTap: () {},
                          ),
                          const SizedBox(height: 16),
                          ModelSelecteurDateSimple(
                            selectedDate: _dateEntree,
                            onDateSelected: (date) {
                              setState(() {
                                _dateEntree = date;
                              });
                            },
                            hintText: 'Date d\'entrée',
                            selectedColor: AppColors.vert,
                            height: 48,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            borderRadius: 8,
                          ),
                          const SizedBox(height: 16),
                          ModelChampsAvecSuffixe(
                            controller: _commentairesController,
                            hint: 'Commentaires (optionnel)',
                            prefixIcon: Icons.comment_outlined,
                            onTap: () {},
                            maxLines: 2,
                          ),
                        ],
                      ),

                      // ===== GESTION DES PRODUITS =====
                      _buildMobileSection(
                        title: 'Gestion des produits',
                        icon: Icons.inventory_2_outlined,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.vert.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.vert.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shopping_cart_outlined,
                                size: 14,
                                color: AppColors.vert,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${_calculateTotalQuantity().toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.vert,
                                ),
                              ),
                            ],
                          ),
                        ),
                        children: [
                          // Bouton ajouter produit
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            child: ElevatedButton.icon(
                              onPressed: _entrepriseSelectionnee != null
                                  ? _addNewProductItem
                                  : null,
                              icon: const Icon(Icons.add,
                                  color: Colors.white, size: 18),
                              label: const Text(
                                "Ajouter un produit",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 14),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _entrepriseSelectionnee != null
                                    ? AppColors.vert
                                    : Colors.grey.shade400,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),

                          // Liste des produits
                          if (_productItems.isEmpty)
                            _buildMobileEmptyProductState()
                          else
                            ...List.generate(_productItems.length, (index) {
                              final item = _productItems[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ModelProduitSelectionResponsive(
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
                                        i < _productItems.length;
                                        i++) {
                                      var otherItem = _productItems[i];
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
                                          'Ce produit est déjà présent dans la ligne $duplicateIndex. '
                                          'Chaque produit ne peut être ajouté qu\'une seule fois.');
                                      return;
                                    }

                                    setState(() {
                                      item.selectedProduct = product;
                                      if (product != null) {
                                        final produitSelectionne =
                                            _produitsDisponibles.firstWhere(
                                                (p) => p.nomProduit == product);
                                        item.unitType =
                                            produitSelectionne.unite ?? 'Pièce';
                                      }
                                    });
                                  },
                                  unitType: item.unitType,
                                  qtyController: item.qtyController,
                                  onDelete: () => _removeProductItem(index),
                                  onChanged: () {
                                    setState(() {});
                                  },
                                  primaryColor: AppColors.vert,
                                  showDeleteButton: true,
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  borderRadius: 12,
                                ),
                              );
                            }),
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
    Function(EntreeStockYedie)? onEntreeCreated,
    Map<String, dynamic>? userData,
    String? magasinId, // AJOUTER ce paramètre
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    print('📱 FormulaireEntreeEnStockPhone.show() appelée');

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        print('📱 Builder du BottomSheet entrée stock appelé');
        return FormulaireEntreeEnStockPhone(
          onEntreeCreated: onEntreeCreated,
          userData: userData,
          magasinId: magasinId, // AJOUTER ce paramètre
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
        );
      },
    );
  }
}

// ===== CLASSE COMPLÉMENTAIRE =====
class ProductItemYedie {
  String? selectedProduct;
  String unitType;
  final TextEditingController qtyController;

  ProductItemYedie({
    this.selectedProduct,
    this.unitType = 'Pièce',
    required this.qtyController,
  });
}
