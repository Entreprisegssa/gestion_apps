import 'dart:ui';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_produitscom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_entree_com2.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selecteur_date.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/model%20yedie/model_produit_entree_en_stock_sans_prix.dart';


class ProductItemcom2 {
  String? selectedProduct;
  String unitType;
  final TextEditingController qtyController;

  ProductItemcom2({
    this.selectedProduct,
    this.unitType = 'Pièce',
    required this.qtyController,
  });
}

class FormulaireEntreecom2 extends StatefulWidget {
  final Function(EntreeStockcom2)? onEntreeCreated;
  final Map<String, dynamic>? userData;
  final String? magasinId; // ID DU MAGASIN

  const FormulaireEntreecom2({
    super.key,
    this.onEntreeCreated,
    this.userData,
    this.magasinId,
  });

  @override
  State<FormulaireEntreecom2> createState() => _FormulaireEntreecom2State();
}

class _FormulaireEntreecom2State extends State<FormulaireEntreecom2> {
  // ===== SERVICES =====
  final ServiceEntreeProduitscom2 _serviceEntree = ServiceEntreeProduitscom2();

  // ===== CONTRÔLEURS =====
  final TextEditingController _numeroFactureController =
      TextEditingController();
  final TextEditingController _fournisseurController = TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();

  // ===== VARIABLES D'ÉTAT =====
  List<Produitcom2> _produitsDisponibles = [];
  List<ProductItemcom2> _productItems = [];
  DateTime? _dateEntree = DateTime.now();
  bool _isLoading = false;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
  String _codeEntreeGenere = '';

  // ===== DONNÉES UTILISATEUR ET MAGASIN =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _magasinId;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    // ✅ APPEL IMMÉDIAT (synchrone) pour _magasinId
    _initializeUserData();
    _chargerProduitsDisponibles();
    _addNewProductItem();
    _genererCodeEntree();
    // Initialiser le numéro de facture avec le code généré
    _numeroFactureController.text = _codeEntreeGenere;
  }

  void _initializeUserData() {
    _userData = widget.userData;

    // ✅ CORRECTION : Assigner IMMÉDIATEMENT l'ID du magasin
    _magasinId = widget.magasinId;

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    // ✅ AJOUTER ce print pour vérifier
    print('🔧 _magasinId assigné immédiatement: $_magasinId');

    // Récupérer le nom du magasin en arrière-plan (asynchrone)
    _loadMagasinName();
  }

  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        // Rafraîchir l'UI si nécessaire
        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        print('❌ Erreur récupération nom magasin: $e');
        _nomMagasin = 'Magasin $_magasinId';
      }
    } else {
      _nomMagasin = 'Magasin Inconnu';
    }
  }

  // ===== GÉNÉRATION DU CODE DE 4 CARACTÈRES =====
  String _genererCodeEntree() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random random = Random();
    _codeEntreeGenere = String.fromCharCodes(Iterable.generate(
        4, (_) => chars.codeUnitAt(random.nextInt(chars.length))));

    // Mettre à jour automatiquement le champ facture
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

  // ===== CHARGEMENT DES PRODUITS (PLUS D'ENTREPRISES) =====
  Future<void> _chargerProduitsDisponibles() async {
    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('produits_com2')
          .where('isActif', isEqualTo: true)
          .get();

      _produitsDisponibles = snapshot.docs
          .map((doc) => Produitcom2.fromMap({
                'idProduit': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // Tri côté client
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

  // ===== GESTION DES PRODUITS =====
  void _addNewProductItem() {
    setState(() {
      _productItems.add(
        ProductItemcom2(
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
    print('🔍 === VALIDATION MAGASIN (Mobile) ===');
    print('_magasinId: $_magasinId');
    print('widget.magasinId: ${widget.magasinId}');
    print('=====================================');

    // ✅ FALLBACK: Si _magasinId est null, utiliser widget.magasinId
    final magasinId = _magasinId ?? widget.magasinId;

    if (magasinId == null || magasinId.isEmpty) {
      print('❌ AUCUN ID MAGASIN DISPONIBLE (Mobile)');
      _showErrorMessage('Erreur: Aucun magasin spécifié');
      return false;
    }

    // ✅ CORRECTION: Assigner _magasinId si nécessaire
    if (_magasinId != magasinId) {
      _magasinId = magasinId;
      print('🔧 _magasinId corrigé: $_magasinId');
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

  // ===== NOUVELLE LOGIQUE DE SAUVEGARDE DIRECTE AU MAGASIN =====
  Future<void> _saveEntreeStock() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      // ✅ DOUBLE VÉRIFICATION
      final magasinId = _magasinId ?? widget.magasinId;
      final nomMagasin = _nomMagasin ?? 'Magasin $magasinId';

      print(
          '🔧 Magasin utilisé pour la création (Mobile): $nomMagasin ($magasinId)');

      _updateProgress(
          'Préparation des données pour magasin $nomMagasin...', 0.1);

      if (magasinId == null || magasinId.isEmpty) {
        throw Exception('ID du magasin manquant');
      }

      _updateProgress('Préparation des produits...', 0.2);

      // Préparer la liste des produits à ajouter avec informations complètes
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

        // Créer la map du produit avec toutes ses informations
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

      // ✅ UTILISER LES VARIABLES LOCALES - PLUS D'ENTREPRISE
      final resultService = await _serviceEntree.creerEntreeStock(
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
      final entreeCreee = resultService['entree'] as EntreeStockcom2;

      // Callback
      if (widget.onEntreeCreated != null) {
        widget.onEntreeCreated!(entreeCreee);
      }

      _resetForm();
      _showSuccessMessage(
          'Entrée créée avec succès pour $nomMagasin (Code: ${entreeCreee.codeEntree})');

      print(
          '✅ Entrée mobile créée: ${entreeCreee.codeEntree} - Magasin: $nomMagasin');
    } catch (e) {
      print('❌ Erreur création entrée mobile: $e');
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
    _fournisseurController.clear();
    _commentairesController.clear();
    _dateEntree = DateTime.now();

    // Réinitialiser les produits
    for (var item in _productItems) {
      item.qtyController.dispose();
    }
    _productItems.clear();
    _addNewProductItem();

    // Générer un nouveau code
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

  // ===== WIDGETS DE STRUCTURE =====
  Widget _buildFixedHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.orange,
            AppColors.orange.withOpacity(0.8),
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isCreating ? Icons.hourglass_empty : Icons.add_shopping_cart,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isCreating
                          ? 'CRÉATION EN COURS...'
                          : 'ENTRÉE STOCK - $_nomMagasin',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isCreating
                          ? _progressMessage
                          : 'Gestion des stocks pour ce magasin',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isCreating) ...[
            const SizedBox(height: 16),
            Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progressValue,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(_progressValue * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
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
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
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

  Widget _buildScrollableActionButton() {
    return Column(
      children: [
        if (_isCreating) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.blue.shade600,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Création en cours pour $_nomMagasin... Veuillez patienter.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        Container(
          height: 56,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: !_isCreating
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.orange,
                      AppColors.orange.withOpacity(0.8),
                    ],
                  )
                : null,
            color: _isCreating ? Colors.grey.shade400 : null,
            boxShadow: !_isCreating
                ? [
                    BoxShadow(
                      color: AppColors.orange.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: !_isCreating ? _saveEntreeStock : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isCreating) ...[
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ] else ...[
                      Icon(
                        Icons.add_shopping_cart,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                    ],
                    Text(
                      _isCreating
                          ? 'CRÉATION POUR $_nomMagasin...'
                          : 'CRÉER ENTRÉE - $_nomMagasin',
                      style: const TextStyle(
                        fontSize: 16,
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
      ],
    );
  }

  // ===== MÉTHODE BUILD =====
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.grey.shade50, Colors.white],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _buildFixedHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section informations de l'entrée
                  _buildSection(
                    title: 'Informations de l\'entrée - $_nomMagasin',
                    icon: Icons.receipt_long_outlined,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _magasinId ?? 'N/A',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ModelChampsAvecSuffixe(
                              controller: _numeroFactureController,
                              hint: 'Code généré automatiquement',
                              label: 'Numéro de facture',
                              prefixIcon: Icons.receipt_outlined,
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ModelChampsAvecSuffixe(
                              controller: _fournisseurController,
                              hint: 'Nom du fournisseur',
                              label: 'Fournisseur',
                              prefixIcon: Icons.person_outline,
                              onTap: () {},
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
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
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: ModelChampsAvecSuffixe(
                              controller: _commentairesController,
                              hint: 'Commentaires sur cette entrée',
                              label: 'Commentaires',
                              prefixIcon: Icons.comment_outlined,
                              onTap: () {},
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Section produits avec info magasin
                  _buildSection(
                    title: 'Produits pour $_nomMagasin',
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
                        margin: const EdgeInsets.only(bottom: 16),
                        child: ElevatedButton.icon(
                          onPressed: _addNewProductItem,
                          icon: const Icon(Icons.add, color: Colors.white),
                          label: const Text(
                            "Ajouter un produit",
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.vert,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),

                      // Liste des produits
                      if (_productItems.isEmpty)
                        Center(
                          child: Text(
                            "Aucun produit ajouté pour $_nomMagasin",
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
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
                                // Vérifier les doublons
                                bool isDuplicate = false;
                                int duplicateIndex = -1;

                                for (int i = 0; i < _productItems.length; i++) {
                                  var otherItem = _productItems[i];
                                  if (otherItem != item &&
                                      otherItem.selectedProduct == product) {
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
                            ),
                          );
                        }),
                    ],
                  ),

                  const SizedBox(height: 40),

                  // Bouton d'action
                  _buildScrollableActionButton(),

                  // Espacement final
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}