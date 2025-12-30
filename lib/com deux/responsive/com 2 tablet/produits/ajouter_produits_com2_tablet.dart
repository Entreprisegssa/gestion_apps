import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_categoriecom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_produitscom2.dart';
import 'package:gestion_apps/com%20deux/model_com2/champs_avec_suffixe_categorie.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/produits/raccourci_ajouter_categorie.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/functions/get_image.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';

import 'package:gestion_apps/variable/couleur.dart';

import '../../../../com un/models/model_champs_avec_suffixe.dart';

class AjouterProduitscom2Tablet extends StatefulWidget {
  final Function? onProductSaved;
  final Produitcom2? produitAModifier;
  final List<CategorieProduitcom2>? categories;
  final VoidCallback? onScreenOpen;
  final VoidCallback? onScreenClose;

  const AjouterProduitscom2Tablet({
    super.key,
    this.onProductSaved,
    this.produitAModifier,
    this.categories,
    this.onScreenOpen,
    this.onScreenClose,
  });

  @override
  State<AjouterProduitscom2Tablet> createState() => _AjouterProduitscom2TabletState();
}

class _AjouterProduitscom2TabletState extends State<AjouterProduitscom2Tablet>
    with SingleTickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _marqueController = TextEditingController();
  final TextEditingController _modelController = TextEditingController(); // Corrigé: _modelController au lieu de _modeleController
  final TextEditingController _codeBarreController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();
  
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final com2CategoriesService _categoriesService = com2CategoriesService();
  final ImageHandler _imageHandler = ImageHandler();
  final DonneesTableau _donneesTableau = DonneesTableau();
  
  // Animation pour tablet
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  // ===== VARIABLES D'ÉTAT =====
  CategorieProduitcom2? _categorieSelectionnee;
  List<CategorieProduitcom2> _categories = [];
  String? _selectedImage;
  String? _selectedUnite;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
  bool _estModeModification = false;
  bool _isActif = true;

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
    _initialiserFormulaire();
    _chargerCategories();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onScreenOpen != null) {
        widget.onScreenOpen!();
      }
    });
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

  void _initialiserFormulaire() {
    if (widget.produitAModifier != null) {
      _estModeModification = true;
      final produit = widget.produitAModifier!;

      _nomController.text = produit.nomProduit;
      _descriptionController.text = produit.description ?? '';
      _marqueController.text = produit.marque ?? '';
      _modelController.text = produit.modele ?? ''; // Corrigé: modele au lieu de modèle
      _codeBarreController.text = produit.codeBarre ?? '';
      _referenceController.text = produit.reference ?? '';
      _commentairesController.text = produit.commentaires ?? '';
      _selectedUnite = produit.unite;
      _selectedImage = produit.imageUrl;
      _isActif = produit.isActif;

      if (produit.categorieId != null) {
        _chargerCategorieSelectionne(produit.categorieId!);
      }
    }
  }

  Future<void> _chargerCategories() async {
    try {
      List<CategorieProduitcom2> categories;
      if (widget.categories != null && widget.categories!.isNotEmpty) {
        categories = widget.categories!;
      } else {
        categories = await _categoriesService.getActiveCategories();
      }
      setState(() {
        _categories = categories;
      });
    } catch (e) {
      _showErrorMessage('Erreur lors du chargement des catégories: $e');
    }
  }

  Future<void> _chargerCategorieSelectionne(String categorieId) async {
    try {
      final categorie = await _categoriesService.getCategoryById(categorieId);
      if (categorie != null) {
        setState(() {
          _categorieSelectionnee = categorie;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement de la catégorie: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nomController.dispose();
    _descriptionController.dispose();
    _marqueController.dispose();
    _modelController.dispose(); // Corrigé
    _codeBarreController.dispose();
    _referenceController.dispose();
    _commentairesController.dispose();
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
  }

  // ===== VALIDATION =====
  bool _validateForm() {
    if (_nomController.text.trim().isEmpty) {
      _showErrorMessage('Veuillez entrer un nom de produit');
      return false;
    }
    if (_categorieSelectionnee == null) {
      _showErrorMessage('Veuillez sélectionner une catégorie');
      return false;
    }
    return true;
  }

  // ===== GESTION D'IMAGE =====
  Future<String> _processImageUploadOptimized(
    String selectedImage,
    String productName,
    String storageFolder,
  ) async {
    if (selectedImage.startsWith('http')) return selectedImage;

    try {
      File? imageFile;
      if (selectedImage.startsWith('data:image/') ||
          selectedImage.startsWith('/9j/')) {
        imageFile = await ImageCompressor.compressAndGetFile(
          selectedImage,
          'product_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        return await uploadProductImage(
            imageFile.path, productName, storageFolder);
      } else if (!selectedImage.startsWith('http')) {
        return await uploadProductImage(
            selectedImage, productName, storageFolder);
      }
    } catch (e) {
      print("❌ Erreur traitement image: $e");
      rethrow;
    }
    return '';
  }

  Future<String> uploadProductImage(
    String imagePath,
    String productName,
    String storageFolder,
  ) async {
    try {
      File imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        throw Exception('Le fichier image n\'existe pas: $imagePath');
      }

      int fileSize = await imageFile.length();
      if (fileSize == 0) {
        throw Exception('Le fichier image est vide');
      }

      String sanitizedProductName = productName
          .replaceAll(RegExp(r'[^\w\s]+'), '')
          .replaceAll(' ', '_')
          .toLowerCase();

      String fileName =
          'product_${sanitizedProductName}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      Reference storageReference =
          FirebaseStorage.instance.ref().child(storageFolder).child(fileName);

      SettableMetadata metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': 'product_creation_form_tablet',
          'productName': productName,
          'productType': 'com2_product',
        },
      );

      TaskSnapshot uploadTask =
          await storageReference.putFile(imageFile, metadata);
      String downloadUrl = await uploadTask.ref.getDownloadURL();
      print("✅ Image uploadée avec succès: $downloadUrl");

      return downloadUrl;
    } catch (e) {
      print("❌ Erreur lors de l'upload sur Firebase Storage: $e");
      throw Exception('Erreur lors de l\'upload de l\'image: $e');
    }
  }

  // ===== CRÉATION/MODIFICATION =====
  Future<void> _saveProduit() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      _updateProgress('Préparation des données...', 0.2);

      String? imageUrl;
      if (_selectedImage != null && _selectedImage!.isNotEmpty) {
        _updateProgress('Upload de l\'image...', 0.4);
        imageUrl = await _processImageUploadOptimized(
          _selectedImage!,
          _nomController.text.trim(),
          'produits_com2',
        );
      }

      _updateProgress('Création du produit...', 0.7);

      // Structure de données identique à la version ordinateur
      final Map<String, dynamic> produitData = {
        'nomProduit': _nomController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'marque': _marqueController.text.trim().isEmpty
            ? null
            : _marqueController.text.trim(),
        'modele': _modelController.text.trim().isEmpty // Corrigé: modele au lieu de modèle
            ? null
            : _modelController.text.trim(),
        'codeBarre': _codeBarreController.text.trim().isEmpty
            ? null
            : _codeBarreController.text.trim(),
        'reference': _referenceController.text.trim().isEmpty
            ? null
            : _referenceController.text.trim(),
        'commentaires': _commentairesController.text.trim().isEmpty
            ? null
            : _commentairesController.text.trim(),
        'unite': _selectedUnite,
        'categorieId': _categorieSelectionnee!.idCategorie,
        'categorieNom': _categorieSelectionnee!.nomCategorie,
        'imageUrl': imageUrl,
        'isActif': _isActif,
        'nombreEntreprises': 0, // Ajouté pour correspondre à la version ordinateur
        'dateCreation': Timestamp.now(),
        'lastModified': Timestamp.now(),
      };

      _updateProgress(
          _estModeModification ? 'Modification...' : 'Création...', 0.9);

      if (_estModeModification) {
        await _firebaseHelper.updateDocument(
          collectionPath: 'produits_com2',
          documentId: widget.produitAModifier!.idProduit,
          data: produitData,
          merge: true,
        );
      } else {
        await _firebaseHelper.addDocument(
          collectionPath: 'produits_com2',
          data: produitData,
        );
      }

      _updateProgress('Finalisation...', 1.0);

      if (!_estModeModification) {
        _resetForm();
      }

      if (widget.onProductSaved != null) {
        widget.onProductSaved!();
      }

      _showSuccessMessage(_estModeModification
          ? 'Produit modifié avec succès'
          : 'Produit créé avec succès');

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerEcran();
        }
      });
    } catch (e) {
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

  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  void _resetForm() {
    _nomController.clear();
    _descriptionController.clear();
    _marqueController.clear();
    _modelController.clear(); // Corrigé
    _codeBarreController.clear();
    _referenceController.clear();
    _commentairesController.clear();
    setState(() {
      _categorieSelectionnee = null;
      _selectedImage = null;
      _selectedUnite = null;
      _isActif = true;
    });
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

  void _showAddCategoryDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        content: RaccourciAjouterCategorie(
          onCategorySaved: () {
            _chargerCategories();
            _showSuccessMessage('Liste mise à jour');
          },
          onCategorySelected: (categorie) {
            setState(() {
              _categorieSelectionnee = categorie as CategorieProduitcom2?;
              _categories.add(categorie!);
            });
            _showSuccessMessage('Catégorie sélectionnée');
          },
        ),
      ),
    );
  }

  // ===== HEADER ADAPTÉ POUR TABLET =====
  Widget _buildTabletHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.orange,
            AppColors.orange.withOpacity(0.85),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withOpacity(0.3),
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
                  : _estModeModification
                      ? Icons.edit_outlined
                      : Icons.add_box_outlined,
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
                      ? (_estModeModification ? 'MODIFICATION...' : 'CRÉATION...')
                      : (_estModeModification ? 'MODIFIER PRODUIT' : 'CRÉER PRODUIT com2'),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== SECTION AVEC DESIGN AMÉLIORÉ =====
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
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 24),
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

  Widget _buildSelectionUnite() {
    return ChampsSelectionSinguliere(
      availableUnits: _donneesTableau.unites,
      selectedUnit: _selectedUnite,
      onUnitSelected: (unit) {
        setState(() {
          _selectedUnite = unit;
        });
      },
      onAddNewUnit: () {
        // TODO: Ajouter une nouvelle unité si nécessaire
      },
      showSuffixIcon: false,
      prefixIcon: Icons.straighten,
      suffixIcon: Icons.add_circle_outline,
      hint: 'Sélectionner une unité',
    );
  }

  Widget _buildToggleActif() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _isActif ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isActif ? Colors.green.shade200 : Colors.orange.shade200,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _isActif ? Colors.green.shade100 : Colors.orange.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isActif ? Icons.check_circle : Icons.pause_circle,
              color: _isActif ? Colors.green.shade700 : Colors.orange.shade700,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statut du produit',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _isActif ? Colors.green.shade800 : Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isActif
                      ? 'Produit actif et visible dans les listes'
                      : 'Produit inactif et masqué des listes',
                  style: TextStyle(
                    fontSize: 14,
                    color: _isActif ? Colors.green.shade600 : Colors.orange.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isActif,
            onChanged: (bool value) {
              setState(() {
                _isActif = value;
              });
            },
            activeColor: Colors.green.shade600,
            inactiveThumbColor: Colors.orange.shade600,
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
                          color: _isCreating ? Colors.grey : Colors.grey.shade700,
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
              gradient: _isCreating
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.orange,
                        AppColors.orange.withOpacity(0.8),
                      ],
                    ),
              color: _isCreating ? Colors.grey.shade400 : null,
              boxShadow: _isCreating
                  ? null
                  : [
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
                onTap: _isCreating ? null : _saveProduit,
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
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ] else ...[
                        Icon(
                          _estModeModification ? Icons.update : Icons.add_box,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 16),
                      ],
                      Text(
                        _isCreating
                            ? (_estModeModification ? 'MODIFICATION...' : 'CRÉATION...')
                            : (_estModeModification ? 'MODIFIER PRODUIT' : 'CRÉER PRODUIT'),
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
  }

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
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        color: Colors.white,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _progressValue,
                                backgroundColor: Colors.grey.shade300,
                                valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(_progressValue * 100).toInt()}% - $_progressMessage',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.orange,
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
                            // ===== TOUS LES BLOCS ALIGNÉS VERTICALEMENT =====
                            
                            // Bloc 1: Informations principales
                            _buildTabletSection(
                              title: 'Informations principales',
                              icon: Icons.inventory_2_outlined,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _nomController,
                                  hint: 'Nom du produit (ex: Ordinateur portable...)',
                                  label: 'Nom du produit *',
                                  prefixIcon: Icons.inventory_2_outlined,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                ModelChampsAvecSuffixe(
                                  controller: _descriptionController,
                                  hint: 'Description détaillée du produit',
                                  label: 'Description',
                                  prefixIcon: Icons.description,
                                  onTap: () {},
                                  maxLines: 3,
                                ),
                              ],
                            ),

                            // Bloc 2: Catégorie
                            _buildTabletSection(
                              title: 'Catégorie',
                              icon: Icons.category_outlined,
                              children: [
                                ChampsSelectionCategoriecom2(
                                  label: 'Catégorie *',
                                  hint: 'Sélectionner une catégorie',
                                  categories: _categories,
                                  selectedCategorie: _categorieSelectionnee,
                                  onCategorieSelected: (categorie) {
                                    setState(() {
                                      _categorieSelectionnee = categorie as CategorieProduitcom2?;
                                    });
                                  },
                                  onAddPressed: () {
                                    _showAddCategoryDialog();
                                  },
                                ),
                                const SizedBox(height: 20),
                                _buildSelectionUnite(),
                              ],
                            ),

                            // Bloc 3: Caractéristiques
                            _buildTabletSection(
                              title: 'Caractéristiques',
                              icon: Icons.featured_play_list_outlined,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _marqueController,
                                  hint: 'Marque du produit',
                                  label: 'Marque',
                                  prefixIcon: Icons.business,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 16),
                                ModelChampsAvecSuffixe(
                                  controller: _modelController,
                                  hint: 'Modèle du produit',
                                  label: 'Modèle',
                                  prefixIcon: Icons.model_training,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 16),
                                ModelChampsAvecSuffixe(
                                  controller: _referenceController,
                                  hint: 'Référence interne',
                                  label: 'Référence',
                                  prefixIcon: Icons.tag,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 16),
                                ModelChampsAvecSuffixe(
                                  controller: _codeBarreController,
                                  hint: 'Code-barres',
                                  label: 'Code-barres',
                                  prefixIcon: Icons.qr_code,
                                  onTap: () {},
                                ),
                              ],
                            ),

                            // Bloc 4: Image et Configuration
                            _buildTabletSection(
                              title: 'Image et Configuration',
                              icon: Icons.image_outlined,
                              children: [
                                // Section Image
                                Center(
                                  child: ImageForm(
                                    initialImage: _selectedImage,
                                    onImageSelected: (image) {
                                      setState(() {
                                        _selectedImage = image;
                                      });
                                    },
                                    label: 'Image du produit',
                                    width: 200,
                                    height: 160,
                                  ),
                                ),
                                
                                const SizedBox(height: 24),
                                
                                // Section Configuration (Toggle actif)
                                _buildToggleActif(),
                              ],
                            ),

                            // Bloc 5: Commentaires
                            _buildTabletSection(
                              title: 'Commentaires et notes',
                              icon: Icons.comment_outlined,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _commentairesController,
                                  hint: 'Commentaires ou notes supplémentaires sur le produit',
                                  label: 'Commentaires',
                                  prefixIcon: Icons.comment,
                                  onTap: () {},
                                  maxLines: 3,
                                ),
                              ],
                            ),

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