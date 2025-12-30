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


class FormulaireEntreeEnStockTablet extends StatefulWidget {
  final Function(EntreeStockYedie)? onEntreeCreated;
  final Map<String, dynamic>? userData;
  final VoidCallback? onScreenOpen;
  final VoidCallback? onScreenClose;

  final String? magasinId;

  const FormulaireEntreeEnStockTablet(
      {super.key,
      this.onEntreeCreated,
      this.userData,
      this.onScreenOpen,
      this.onScreenClose,
      this.magasinId});

  @override
  State<FormulaireEntreeEnStockTablet> createState() =>
      _FormulaireEntreeEnStockTabletState();
}

class _FormulaireEntreeEnStockTabletState
    extends State<FormulaireEntreeEnStockTablet>
    with SingleTickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _numeroFactureController =
      TextEditingController();
  final TextEditingController _fournisseurController = TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();
  // AJOUTER dans la classe
  final ServiceEntreeProduitsEntrepriseYedie _serviceEntree =
      ServiceEntreeProduitsEntrepriseYedie();

  // Animation pour tablet
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  // ===== VARIABLES D'ÉTAT =====
  EntrepriseYedie? _entrepriseSelectionnee;
  List<EntrepriseYedie> _entreprises = [];
  List<ProduitYedie> _produitsDisponibles = [];
  List<ProductItemYedie> _productItems = [];
  DateTime? _dateEntree = DateTime.now();
  bool _isLoading = false;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
  String _codeEntreeGenere = '';

  // ===== DONNÉES UTILISATEUR =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _nomMagasin;
  String? _magasinId;

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
    _initializeUserData(); // ✅ UN SEUL APPEL
    _chargerEntreprises();
    _addNewProductItem();
    _genererCodeEntree();
    _numeroFactureController.text = _codeEntreeGenere;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onScreenOpen != null) {
        widget.onScreenOpen!();
      }
    });
  }

  void _initializeUserData() {
    _userData = widget.userData;
    _magasinId = widget.magasinId; // ✅ ASSIGNATION IMMÉDIATE

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('📱 Tablette - Magasin ID initialisé: $_magasinId');

    // Récupérer le nom du magasin en arrière-plan
    _loadMagasinName();
  }

// 3. ===== MÉTHODE SÉPARÉE POUR LE NOM DU MAGASIN =====
  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Tablette - Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {}); // Rafraîchir l'UI avec le nom du magasin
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

  void _initializeAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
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
    _animationController.dispose();
    _numeroFactureController.dispose();
    _fournisseurController.dispose();
    _commentairesController.dispose();
    for (var item in _productItems) {
      item.qtyController.dispose();
    }
    super.dispose();
  }

  // ===== FERMETURE AVEC CALLBACK =====
  void _fermerEcran() {
    _animationController.reverse().then((_) {
      if (widget.onScreenClose != null) {
        widget.onScreenClose!();
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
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
    print('🔍 === VALIDATION MAGASIN (Tablette) ===');
    print('_magasinId: $_magasinId');
    print('widget.magasinId: ${widget.magasinId}');
    print('_nomMagasin: $_nomMagasin');
    print('=====================================');

    // ✅ FALLBACK: Si _magasinId est null, utiliser widget.magasinId
    final magasinId = _magasinId ?? widget.magasinId;

    if (magasinId == null || magasinId.isEmpty) {
      print('❌ AUCUN ID MAGASIN DISPONIBLE (Tablette)');
      _showErrorMessage('Erreur: Aucun magasin spécifié');
      return false;
    }

    // ✅ CORRECTION: Assigner _magasinId si nécessaire
    if (_magasinId != magasinId) {
      _magasinId = magasinId;
      print('🔧 _magasinId corrigé: $_magasinId');
    }

    if (_entrepriseSelectionnee == null) {
      _showErrorMessage('Veuillez sélectionner une entreprise');
      return false;
    }

    if (_productItems.isEmpty) {
      _showErrorMessage('Veuillez ajouter au moins un produit');
      return false;
    }

    // Reste de la validation...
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

  // ===== MÉTHODES DE SAUVEGARDE =====
  // 5. ===== SAUVEGARDE AMÉLIORÉE =====
  Future<void> _saveEntreeStock() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      // ✅ DOUBLE VÉRIFICATION AVEC FALLBACK
      final magasinId = _magasinId ?? widget.magasinId;
      final nomMagasin = _nomMagasin ?? 'Magasin $magasinId';

      print(
          '🔧 Tablette - Magasin utilisé pour la création: $nomMagasin ($magasinId)');

      _updateProgress(
          'Préparation des données pour magasin $nomMagasin...', 0.1);

      if (magasinId == null || magasinId.isEmpty) {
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

      _updateProgress('Création de l\'entrée via le service...', 0.4);

      // ✅ UTILISER LES VARIABLES LOCALES
      final resultService = await _serviceEntree.creerEntreeStock(
        idEntreprise: _entrepriseSelectionnee!.idEntreprise,
        nomEntreprise: _entrepriseSelectionnee!.nomEntreprise,
        idMagasin: magasinId, // ✅ VARIABLE LOCALE
        nomMagasin: nomMagasin, // ✅ VARIABLE LOCALE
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

      _resetForm();
      _showSuccessMessage(
          'Entrée créée avec succès pour $nomMagasin (Code: ${entreeCreee.codeEntree})');

      print(
          '✅ Entrée tablette créée: ${entreeCreee.codeEntree} - Magasin: $nomMagasin');

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerEcran();
        }
      });
    } catch (e) {
      print('❌ Erreur création entrée tablette: $e');
      _showErrorMessage('Erreur lors de la création de l\'entrée: $e');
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

  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  void _resetForm() {
    _fournisseurController.clear();
    _commentairesController.clear();
    _dateEntree = DateTime.now();

    for (var item in _productItems) {
      item.qtyController.dispose();
    }
    _productItems.clear();
    _addNewProductItem();

    _genererCodeEntree();
    setState(() {});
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

  // ===== MESSAGES =====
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        ),
      );
    }
  }

  // ===== WIDGETS DE STRUCTURE TABLETTE =====
  Widget _buildTabletHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.vert,
            AppColors.vert.withOpacity(0.85),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.vert.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _isCreating
                  ? Icons.hourglass_empty
                  : Icons.add_shopping_cart_outlined,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isCreating
                      ? 'CRÉATION EN COURS...'
                      : 'ENTRÉE EN STOCK YEDIE',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isCreating
                      ? _progressMessage
                      : 'Gestion optimisée pour tablette - Interface étendue',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 16),
            child: IconButton(
              onPressed: _isCreating ? null : _fermerEcran,
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              tooltip: 'Fermer',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

// 8. ===== AMÉLIORATION DES SECTIONS =====
  Widget _buildTabletSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.grey.shade50,
                  Colors.grey.shade100,
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
                // ✅ AFFICHAGE DE L'ID MAGASIN
                if (_magasinId != null &&
                    _nomMagasin != null) // Check both conditions
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.vert.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _nomMagasin!, // Now safe to use since we checked it's not null
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.vert,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletActionButtons() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300, width: 2),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _isCreating ? null : _fermerEcran,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.close,
                        color: _isCreating ? Colors.grey : Colors.grey.shade700,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ANNULER',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color:
                              _isCreating ? Colors.grey : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: _isCreating || _entrepriseSelectionnee == null
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.vert,
                        AppColors.vert.withOpacity(0.8),
                      ],
                    ),
              color: _isCreating || _entrepriseSelectionnee == null
                  ? Colors.grey.shade400
                  : null,
              boxShadow: _isCreating || _entrepriseSelectionnee == null
                  ? null
                  : [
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
                onTap: _isCreating || _entrepriseSelectionnee == null
                    ? null
                    : _saveEntreeStock,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isCreating) ...[
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ] else ...[
                        Icon(
                          Icons.add_shopping_cart,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 16),
                      ],
                      Text(
                        _isCreating
                            ? 'CRÉATION EN COURS...'
                            : 'CRÉER ENTRÉE EN STOCK',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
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
    );
  } // ===== MÉTHODE BUILD PRINCIPALE =====

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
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
                    // ===== HEADER FIXE TABLET =====
                    _buildTabletHeader(),

                    // ===== BARRE DE PROGRESSION =====
                    if (_isCreating)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        color: Colors.white,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _progressValue,
                                backgroundColor: Colors.grey.shade300,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.vert),
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(_progressValue * 100).toInt()}% - $_progressMessage',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.vert,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // ===== CONTENU SCROLLABLE =====
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Bloc 1: Sélection d'entreprise
                            if (_isLoading && _entreprises.isEmpty)
                              Center(
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.vert),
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
                                padding: const EdgeInsets.all(16.0),
                                initialVisibleCount: 3,
                                enableSearch: true,
                                searchHint: 'Rechercher une entreprise...',
                                emptyMessage: 'Aucune entreprise trouvée',
                                itemHeight: 80.0,
                                showCountryFlag: true,
                                showExpandButton: true,
                                showOnlyActive: true,
                                showContractStatus: true,
                                showProductCount: true,
                              ),

                            SizedBox(height: 25),

                            // Bloc 2: Informations de l'entrée
                            _buildTabletSection(
                              title: 'Informations de l\'entrée',
                              icon: Icons.receipt_long_outlined,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _numeroFactureController,
                                        hint:
                                            'Numéro de facture (généré automatiquement)',
                                        prefixIcon: Icons.receipt_outlined,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _fournisseurController,
                                        hint: 'Nom du fournisseur',
                                        prefixIcon: Icons.person_outline,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 1,
                                      child: ModelSelecteurDateSimple(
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
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      flex: 2,
                                      child: ModelChampsAvecSuffixe(
                                        controller: _commentairesController,
                                        hint: 'Commentaires sur cette entrée',
                                        prefixIcon: Icons.comment_outlined,
                                        onTap: () {},
                                        maxLines: 2,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            // Bloc 3:

                            _buildTabletSection(
                              title: 'Gestion des produits',
                              icon: Icons.inventory_2_outlined,
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.vert.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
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
                                      size: 16,
                                      color: AppColors.vert,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Total: ${_calculateTotalQuantity().toStringAsFixed(0)} items',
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
                                  margin: const EdgeInsets.only(bottom: 20),
                                  child: ElevatedButton.icon(
                                    onPressed: _entrepriseSelectionnee != null
                                        ? _addNewProductItem
                                        : null,
                                    icon: const Icon(Icons.add,
                                        color: Colors.white),
                                    label: const Text(
                                      "Ajouter un produit",
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 16),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          _entrepriseSelectionnee != null
                                              ? AppColors.vert
                                              : Colors.grey.shade400,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),

                                // Liste des produits
                                if (_productItems.isEmpty)
                                  Center(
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
                                        ],
                                      ),
                                    ),
                                  )
                                else
                                  ...List.generate(_productItems.length,
                                      (index) {
                                    final item = _productItems[index];
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      child: ModelProduitSelectionResponsive(
                                        selectedProduct: item.selectedProduct,
                                        availableProducts: _produitsDisponibles
                                            .map((p) => p.nomProduit)
                                            .toList(),
                                        onProductSelected: (product) {
                                          if (_entrepriseSelectionnee == null)
                                            return;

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
                                                'Chaque produit ne peut être ajouté qu\'une seule fois par entrée.');
                                            return;
                                          }

                                          setState(() {
                                            item.selectedProduct = product;
                                            if (product != null) {
                                              final produitSelectionne =
                                                  _produitsDisponibles
                                                      .firstWhere((p) =>
                                                          p.nomProduit ==
                                                          product);
                                              item.unitType =
                                                  produitSelectionne.unite ??
                                                      'Pièce';
                                            }
                                          });
                                        },
                                        unitType: item.unitType,
                                        qtyController: item.qtyController,
                                        onDelete: () =>
                                            _removeProductItem(index),
                                        onChanged: () {
                                          setState(() {});
                                        },
                                        primaryColor: AppColors.vert,
                                        showDeleteButton: true,
                                      ),
                                    );
                                  }),
                              ],
                            ),

                            // Message d'information si aucune entreprise sélectionnée
                            if (_entrepriseSelectionnee == null) ...[
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.blue.shade200),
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
                                      'Sélectionnez une entreprise pour $_nomMagasin',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade800,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Une fois l\'entreprise sélectionnée, vous pourrez créer une entrée de stock spécifiquement pour ce magasin.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.blue.shade700,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 32),

                            // ===== BOUTONS D'ACTION =====
                            _buildTabletActionButtons(),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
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
