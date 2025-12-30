import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_categoriecom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_produitscom2.dart';
import 'package:gestion_apps/com%20deux/model_com2/champs_avec_suffixe_categorie.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/produits/raccourci_ajouter_categorie.dart' show RaccourciAjouterCategorie;
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/functions/get_image.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';

import 'package:gestion_apps/variable/couleur.dart';


class AjouterProduitscom2Phone extends StatefulWidget {
  final Function? onProductSaved;
  final Produitcom2? produitAModifier;
  final List<CategorieProduitcom2>? categories;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;
  final String? magasinId; // ID du magasin pour la gestion

  const AjouterProduitscom2Phone({
    super.key,
    this.onProductSaved,
    this.produitAModifier,
    this.categories,
    this.onSheetOpen,
    this.onSheetClose,
    this.magasinId,
  });

  @override
  State<AjouterProduitscom2Phone> createState() =>
      _AjouterProduitscom2PhoneState();
}

class _AjouterProduitscom2PhoneState extends State<AjouterProduitscom2Phone> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _marqueController = TextEditingController();
  final TextEditingController _modelController = TextEditingController(); // ✅ Même nom que version ordi
  final TextEditingController _codeBarreController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();

  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final com2CategoriesService _categoriesService = com2CategoriesService();
  final ImageHandler _imageHandler = ImageHandler();
  final DonneesTableau _donneesTableau = DonneesTableau();

  // ===== VARIABLES D'ÉTAT =====
  CategorieProduitcom2? _categorieSelectionnee;
  List<CategorieProduitcom2> _categories = [];
  String? _selectedImage;
  String? _selectedUnite;
  bool _isCreating = false; // ✅ Même nom que version ordi
  String _progressMessage = '';
  double _progressValue = 0.0;
  bool _estModeModification = false;
  bool _isActif = true;

  @override
  void initState() {
    super.initState();
    print('📱 BottomSheet produit - initState()');
    _initialiserFormulaire();
    _chargerCategories();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
  }

  void _initialiserFormulaire() {
    if (widget.produitAModifier != null) {
      print(
          '📱 Mode modification pour: ${widget.produitAModifier!.nomProduit}');
      _estModeModification = true;
      final produit = widget.produitAModifier!;

      _nomController.text = produit.nomProduit;
      _descriptionController.text = produit.description ?? '';
      _marqueController.text = produit.marque ?? '';
      _modelController.text = produit.modele ?? ''; // ✅ Utilise 'modele' comme version ordi
      _codeBarreController.text = produit.codeBarre ?? '';
      _referenceController.text = produit.reference ?? '';
      _commentairesController.text = produit.commentaires ?? '';
      _selectedUnite = produit.unite;
      _selectedImage = produit.imageUrl;
      _isActif = produit.isActif;

      if (produit.categorieId != null) {
        _chargerCategorieSelectionne(produit.categorieId!);
      }
    } else {
      print('📱 Mode création');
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
    _nomController.dispose();
    _descriptionController.dispose();
    _marqueController.dispose();
    _modelController.dispose(); // ✅ Même nom
    _codeBarreController.dispose();
    _referenceController.dispose();
    _commentairesController.dispose();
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
    // ✅ Suppression de la validation magasinId pour harmoniser avec version ordi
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
          'uploadedBy': 'product_creation_form', // ✅ Même valeur que version ordi
          'productName': productName,
          'productType': 'com2_product',
          // ✅ Suppression du magasinId pour harmoniser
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
    print('📱 Début de la sauvegarde...');

    if (!_validateForm()) return;

    setState(() {
      _isCreating = true; // ✅ Même nom que version ordi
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

      // ✅ STRUCTURE DE DONNÉES IDENTIQUE À LA VERSION ORDINATEUR
      final Map<String, dynamic> produitData = {
        'nomProduit': _nomController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'marque': _marqueController.text.trim().isEmpty
            ? null
            : _marqueController.text.trim(),
        'modele': _modelController.text.trim().isEmpty // ✅ 'modele' au lieu de 'modèle'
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
        'nombreEntreprises': 0, // ✅ Ajout du champ manquant
        'dateCreation': Timestamp.now(),
        'lastModified': Timestamp.now(),
      };

      print('📱 Données à sauvegarder: $produitData');

      _updateProgress(
          _estModeModification ? 'Modification...' : 'Création...', 0.9);

      if (_estModeModification) {
        print('📱 Mise à jour du produit...');
        await _firebaseHelper.updateDocument(
          collectionPath: 'produits_com2',
          documentId: widget.produitAModifier!.idProduit,
          data: produitData,
          merge: true,
        );
        print('✅ Produit mis à jour avec succès');
      } else {
        print('📱 Création du produit...');
        await _firebaseHelper.addDocument(
          collectionPath: 'produits_com2',
          data: produitData,
        );
        print('✅ Produit créé avec succès');
      }

      _updateProgress('Finalisation...', 1.0);

      // ✅ Ajout de la réinitialisation du formulaire comme version ordi
      if (!_estModeModification) {
        _resetForm();
      }

      if (widget.onProductSaved != null) {
        widget.onProductSaved!();
      }

      _showSuccessMessage(_estModeModification
          ? 'Produit modifié avec succès'
          : 'Produit créé avec succès');

      // Auto-fermeture après succès
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerBottomSheet();
        }
      });
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde: $e');
      _showErrorMessage('Erreur lors de la sauvegarde: $e'); // ✅ Message harmonisé
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false; // ✅ Même nom que version ordi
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

  // ✅ AJOUT DE LA MÉTHODE _resetForm COMME VERSION ORDI
  void _resetForm() {
    _nomController.clear();
    _descriptionController.clear();
    _marqueController.clear();
    _modelController.clear();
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

  // ===== MESSAGES =====
  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(message, style: const TextStyle(fontSize: 14))),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 4), // ✅ Même durée que version ordi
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
              const Icon(Icons.check_circle_outline, color: Colors.white, size: 20), // ✅ Même icône
              const SizedBox(width: 8),
              Expanded(
                  child: Text(message, style: const TextStyle(fontSize: 14))),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3), // ✅ Même durée que version ordi
        ),
      );
    }
  }

  /// Affiche le dialog de création rapide de catégorie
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
              _categorieSelectionnee = categorie as CategorieProduitcom2?; // ✅ Même casting
              _categories.add(categorie! as CategorieProduitcom2); // ✅ Même logique
            });
            _showSuccessMessage('Catégorie sélectionnée');
          },
        ),
      ),
    );
  }

  // ===== SECTION AVEC DESIGN MOBILE OPTIMISÉ =====
  Widget _buildMobileSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Color? backgroundColor,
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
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

  // ===== SÉLECTION UNITÉ MOBILE =====
  Widget _buildMobileSelectionUnite() {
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

  // ===== TOGGLE ACTIF MOBILE =====
  Widget _buildMobileToggleActif() {
    return Container(
      padding: const EdgeInsets.all(16),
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
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _isActif ? Colors.green.shade100 : Colors.orange.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isActif ? Icons.check_circle : Icons.pause_circle,
              color: _isActif ? Colors.green.shade700 : Colors.orange.shade700,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statut du produit',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _isActif
                        ? Colors.green.shade800
                        : Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isActif
                      ? 'Produit actif et visible'
                      : 'Produit inactif et masqué',
                  style: TextStyle(
                    fontSize: 12,
                    color: _isActif
                        ? Colors.green.shade600
                        : Colors.orange.shade600,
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
            activeColor: AppColors.orange, // ✅ Harmonisé avec version ordi
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    print('📱 BottomSheet produit - build()');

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

            // ===== HEADER =====
            Container(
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
                      _isCreating // ✅ Même variable
                          ? Icons.hourglass_empty
                          : _estModeModification
                              ? Icons.edit_outlined
                              : Icons.add_box_outlined,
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
                          _isCreating // ✅ Même variable
                              ? (_estModeModification
                                  ? 'Modification...'
                                  : 'Création...')
                              : (_estModeModification
                                  ? 'Modifier produit'
                                  : 'Nouveau produit'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isCreating // ✅ Même variable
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
                    onPressed: _isCreating ? null : _fermerBottomSheet, // ✅ Même variable
                    icon: const Icon(Icons.close, color: Colors.grey),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),

            // ===== BARRE DE PROGRESSION =====
            if (_isCreating) // ✅ Même variable
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                color: Colors.white,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _progressValue,
                        backgroundColor: Colors.grey.shade300,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AppColors.orange),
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
              ),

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
                      // ===== INFORMATIONS PRINCIPALES =====
                      _buildMobileSection(
                        title: 'Informations principales',
                        icon: Icons.inventory_2_outlined,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _nomController,
                            hint: 'Nom du produit (ex: Ordinateur portable, Smartphone...)', // ✅ Même hint
                            label: 'Nom du produit *', // ✅ Ajout du label
                            prefixIcon: Icons.inventory_2_outlined,
                            onTap: () {},
                          ),
                          const SizedBox(height: 20), // ✅ Même espacement
                          ModelChampsAvecSuffixe(
                            controller: _descriptionController,
                            hint: 'Description détaillée du produit', // ✅ Même hint
                            label: 'Description', // ✅ Ajout du label
                            prefixIcon: Icons.description,
                            onTap: () {},
                            maxLines: 3,
                          ),
                          const SizedBox(height: 20),
                          ChampsSelectionCategoriecom2(
                            label: 'Catégorie *', // ✅ Ajout du label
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
                        ],
                      ),

                      const SizedBox(height: 24),

                      // ===== CARACTÉRISTIQUES =====
                      _buildMobileSection(
                        title: 'Caractéristiques',
                        icon: Icons.featured_play_list_outlined,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _marqueController,
                                  hint: 'Marque',
                                  label: 'Marque', // ✅ Ajout du label
                                  prefixIcon: Icons.business,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _modelController,
                                  hint: 'Modèle',
                                  label: 'Modèle', // ✅ Ajout du label
                                  prefixIcon: Icons.model_training,
                                  onTap: () {},
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _referenceController,
                                  hint: 'Référence interne',
                                  label: 'Référence', // ✅ Ajout du label
                                  prefixIcon: Icons.tag,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _codeBarreController,
                                  hint: 'Code-barres',
                                  label: 'Code-barres', // ✅ Ajout du label
                                  prefixIcon: Icons.qr_code,
                                  onTap: () {},
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _buildMobileSelectionUnite(),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // ===== IMAGE ET CONFIGURATION =====
                      _buildMobileSection(
                        title: 'Image et configuration',
                        icon: Icons.image_outlined,
                        children: [
                          // Section Image
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ImageForm(
                                initialImage: _selectedImage,
                                onImageSelected: (image) {
                                  setState(() {
                                    _selectedImage = image;
                                  });
                                },
                                label: 'Image du produit',
                                width: 160,
                                height: 160, // ✅ Même hauteur que version ordi
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Column(
                                  children: [
                                    ModelChampsAvecSuffixe(
                                      controller: _commentairesController,
                                      hint: 'Commentaires ou notes supplémentaires',
                                      label: 'Commentaires', // ✅ Ajout du label
                                      prefixIcon: Icons.comment,
                                      onTap: () {},
                                      maxLines: 4,
                                    ),
                                    const SizedBox(height: 20),
                                    _buildMobileToggleActif(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),

            // ===== BOUTONS D'ACTION =====
            Container(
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
                          color: _isCreating
                              ? Colors.grey.shade300
                              : Colors.grey.shade400,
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
                  // Bouton Principal
                  Expanded(
                    flex: 2,
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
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
                          onTap: _isCreating ? null : _saveProduit,
                          child: Center(
                            child: _isCreating
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          Colors.white),
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _estModeModification
                                            ? Icons.update
                                            : Icons.add_box, // ✅ Même icône que version ordi
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _estModeModification
                                            ? 'MODIFIER PRODUIT' // ✅ Même texte que version ordi
                                            : 'CRÉER PRODUIT', // ✅ Même texte que version ordi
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
            ),
          ],
        ),
      ),
    );
  }

  // ===== MÉTHODE STATIQUE POUR AFFICHER LE BOTTOMSHEET =====
  static Future<T?> show<T>({
    required BuildContext context,
    Function? onProductSaved,
    Produitcom2? produitAModifier,
    List<CategorieProduitcom2>? categories,
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    bool isDismissible = true,
    bool enableDrag = true,
    String? magasinId, // Gardé pour rétrocompatibilité mais non utilisé
  }) {
    print('📱 AjouterProduitscom2Phone.show() appelée');

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        print('📱 Builder du BottomSheet appelé');
        return AjouterProduitscom2Phone(
          onProductSaved: onProductSaved,
          produitAModifier: produitAModifier,
          categories: categories,
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
          magasinId: magasinId, // Gardé mais non utilisé dans la logique
        );
      },
    );
  }
}