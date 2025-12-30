import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/functions/get_image.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_categorie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/model%20yedie/champs_avec_suffixe_categorie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/raccourci_ajouter_categorie.dart';


class AjouterProduitYedieOrdi extends StatefulWidget {
  final Function? onProductSaved;
  final ProduitYedie? produitAModifier; // Pour la modification

  const AjouterProduitYedieOrdi({
    super.key,
    this.onProductSaved,
    this.produitAModifier,
  });

  @override
  State<AjouterProduitYedieOrdi> createState() =>
      _AjouterProduitYedieOrdiState();
}

class _AjouterProduitYedieOrdiState extends State<AjouterProduitYedieOrdi> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _marqueController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _codeBarreController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();

  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final YedieCategoriesService _categoriesService = YedieCategoriesService();
  final ImageHandler _imageHandler = ImageHandler();
  final DonneesTableau _donneesTableau = DonneesTableau();

  // ===== VARIABLES D'ÉTAT =====
  CategorieProduitYedie? _categorieSelectionnee;
  List<CategorieProduitYedie> _categories = [];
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
    _initialiserFormulaire();
    _chargerCategories();
  }

  void _initialiserFormulaire() {
    if (widget.produitAModifier != null) {
      _estModeModification = true;
      final produit = widget.produitAModifier!;

      _nomController.text = produit.nomProduit;
      _descriptionController.text = produit.description ?? '';
      _marqueController.text = produit.marque ?? '';
      _modelController.text = produit.modele ?? '';
      _codeBarreController.text = produit.codeBarre ?? '';
      _referenceController.text = produit.reference ?? '';
      _commentairesController.text = produit.commentaires ?? '';
      _selectedUnite = produit.unite;
      _selectedImage = produit.imageUrl;
      _isActif = produit.isActif;

      // Charger la catégorie si elle existe
      if (produit.categorieId != null) {
        _chargerCategorieSelectionne(produit.categorieId!);
      }
    }
  }

  Future<void> _chargerCategories() async {
    try {
      final categories = await _categoriesService.getActiveCategories();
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
          _categorieSelectionnee = categorie as CategorieProduitYedie?;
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
    _modelController.dispose();
    _codeBarreController.dispose();
    _referenceController.dispose();
    _commentairesController.dispose();
    super.dispose();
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
          'uploadedBy': 'product_creation_form',
          'productName': productName,
          'productType': 'yedie_product',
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
          'produits_yedie',
        );
      }

      _updateProgress('Création du produit...', 0.7);

      final Map<String, dynamic> produitData = {
        'nomProduit': _nomController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'marque': _marqueController.text.trim().isEmpty
            ? null
            : _marqueController.text.trim(),
        'modele': _modelController.text.trim().isEmpty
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
        'nombreEntreprises': 0,
        'dateCreation': Timestamp.now(),
        'lastModified': Timestamp.now(),
      };

      _updateProgress(
          _estModeModification ? 'Modification...' : 'Création...', 0.9);

      if (_estModeModification) {
        await _firebaseHelper.updateDocument(
          collectionPath: 'produits_yedie',
          documentId: widget.produitAModifier!.idProduit,
          data: produitData,
          merge: true,
        );
      } else {
        await _firebaseHelper.addDocument(
          collectionPath: 'produits_yedie',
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

  // ===== HEADER FIXE =====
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
                  _isCreating
                      ? Icons.hourglass_empty
                      : _estModeModification
                          ? Icons.edit
                          : Icons.add_box,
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
                          ? (_estModeModification
                              ? 'MODIFICATION...'
                              : 'CRÉATION...')
                          : (_estModeModification
                              ? 'MODIFIER PRODUIT'
                              : 'CRÉER PRODUIT YEDIE'),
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
                          : 'Gestion des produits Yedie',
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

  // ===== BOUTON SCROLLABLE =====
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
                    'Opération en cours... Veuillez patienter sans fermer cette page.',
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
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _isCreating ? null : _saveProduit,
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
                        _estModeModification ? Icons.update : Icons.add_box,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                    ],
                    Text(
                      _isCreating
                          ? (_estModeModification
                              ? 'MODIFICATION...'
                              : 'CRÉATION...')
                          : (_estModeModification
                              ? 'MODIFIER PRODUIT'
                              : 'CRÉER PRODUIT'),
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
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 20),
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
              _categorieSelectionnee = categorie as CategorieProduitYedie?;
              _categories.add(categorie as CategorieProduitYedie);
            });
            _showSuccessMessage('Catégorie sélectionnée');
          },
        ),
      ),
    );
  }

  Widget _buildToggleActif() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Statut du produit',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isActif
                    ? 'Produit actif et visible'
                    : 'Produit inactif et masqué',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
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
          activeColor: AppColors.orange,
        ),
      ],
    );
  }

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
                  // Section informations principales
                  _buildSection(
                    title: 'Informations principales',
                    icon: Icons.inventory_2_outlined,
                    children: [
                      ModelChampsAvecSuffixe(
                        controller: _nomController,
                        hint:
                            'Nom du produit (ex: Ordinateur portable, Smartphone...)',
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
                      const SizedBox(height: 20),
                      ChampsSelectionCategorieYedie(
                        label: 'Catégorie *',
                        hint: 'Sélectionner une catégorie',
                        categories: _categories,
                        selectedCategorie: _categorieSelectionnee,
                        onCategorieSelected: (categorie) {
                          setState(() {
                            _categorieSelectionnee = categorie as CategorieProduitYedie?;
                          });
                        },
                        onAddPressed: () {
                          _showAddCategoryDialog();
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Section caractéristiques
                  _buildSection(
                    title: 'Caractéristiques',
                    icon: Icons.featured_play_list_outlined,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ModelChampsAvecSuffixe(
                              controller: _marqueController,
                              hint: 'Marque',
                              label: 'Marque',
                              prefixIcon: Icons.business,
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ModelChampsAvecSuffixe(
                              controller: _modelController,
                              hint: 'Modèle',
                              label: 'Modèle',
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
                              label: 'Référence',
                              prefixIcon: Icons.tag,
                              onTap: () {},
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ModelChampsAvecSuffixe(
                              controller: _codeBarreController,
                              hint: 'Code-barres',
                              label: 'Code-barres',
                              prefixIcon: Icons.qr_code,
                              onTap: () {},
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildSelectionUnite(),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Section image et configuration
                  _buildSection(
                    title: 'Image et configuration',
                    icon: Icons.image_outlined,
                    children: [
                      // Image du produit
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
                            height: 160,
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _commentairesController,
                                  hint: 'Commentaires ou notes supplémentaires',
                                  label: 'Commentaires',
                                  prefixIcon: Icons.comment,
                                  onTap: () {},
                                  maxLines: 4,
                                ),
                                const SizedBox(height: 20),
                                _buildToggleActif(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),

                  // ===== BOUTON D'ACTION SCROLLABLE =====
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
