import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_categoriecom2.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/class_produitscom2.dart';
import 'package:gestion_apps/com%20deux/model_com2/champs_avec_suffixe_categorie.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/functions/get_image.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';



import 'package:gestion_apps/variable/couleur.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:gestion_apps/yedie/model%20yedie/champs_avec_suffixe_categorie.dart';


class ModifierProduitcom2Ordi extends StatefulWidget {
  final Produitcom2 produit;
  final List<CategorieProduitcom2> categories;
  final Function(Produitcom2) onModified;
  final VoidCallback onClose;

  const ModifierProduitcom2Ordi({
    super.key,
    required this.produit,
    required this.categories,
    required this.onModified,
    required this.onClose,
  });

  @override
  State<ModifierProduitcom2Ordi> createState() => _ModifierProduitcom2OrdiState();
}

class _ModifierProduitcom2OrdiState extends State<ModifierProduitcom2Ordi>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _marqueController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _codeBarreController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();
  
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final com2CategoriesService _categoriesService = com2CategoriesService();
  final ImageHandler _imageHandler = ImageHandler();
  final DonneesTableau _donneesTableau = DonneesTableau();

  // ===== VARIABLES D'ÉTAT =====
  CategorieProduitcom2? _categorieSelectionnee;
  String? _selectedImage;
  String? _selectedUnite;
  bool _isModifying = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
  bool _isActif = true;

  @override
  void initState() {
    super.initState();

    // Configuration de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    // Démarrer l'animation
    _animationController.forward();

    // Initialiser les contrôleurs avec les données du produit
    _initialiserFormulaire();
  }

  void _initialiserFormulaire() {
    _nomController.text = widget.produit.nomProduit;
    _descriptionController.text = widget.produit.description ?? '';
    _marqueController.text = widget.produit.marque ?? '';
    _modelController.text = widget.produit.modele ?? '';
    _codeBarreController.text = widget.produit.codeBarre ?? '';
    _referenceController.text = widget.produit.reference ?? '';
    _commentairesController.text = widget.produit.commentaires ?? '';
    _selectedUnite = widget.produit.unite;
    _selectedImage = widget.produit.imageUrl;
    _isActif = widget.produit.isActif;
    
    // Charger la catégorie sélectionnée
    if (widget.produit.categorieId != null) {
      try {
        _categorieSelectionnee = widget.categories.firstWhere(
          (cat) => cat.idCategorie == widget.produit.categorieId,
        );
      } catch (e) {
        print('Catégorie non trouvée: ${widget.produit.categorieId}');
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nomController.dispose();
    _descriptionController.dispose();
    _marqueController.dispose();
    _modelController.dispose();
    _codeBarreController.dispose();
    _referenceController.dispose();
    _commentairesController.dispose();
    super.dispose();
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      widget.onClose();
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

  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  // ===== GESTION DES IMAGES =====
  Future<void> _handleImageSelection() async {
    try {
      final String? imagePath = await _imageHandler.pickImageFromGallery();
      if (imagePath != null) {
        setState(() {
          _selectedImage = imagePath;
        });
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la sélection de l\'image: $e');
    }
  }

  Future<String?> _processImageUploadOptimized(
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
        return await uploadProductImage(imageFile.path, productName, storageFolder);
      } else if (!selectedImage.startsWith('http')) {
        return await uploadProductImage(selectedImage, productName, storageFolder);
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
          'uploadedBy': 'product_modification_form',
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

  // ===== MODIFICATION =====
  Future<void> _saveModifications() async {
    if (!_validateForm()) return;

    setState(() {
      _isModifying = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      print("🔄 Début de la modification du produit");

      // Capturer les anciennes valeurs pour la notification
      final oldProductName = widget.produit.nomProduit;
      final oldCategoryId = widget.produit.categorieId;
      final oldDescription = widget.produit.description ?? '';
      final oldMarque = widget.produit.marque ?? '';
      final oldModele = widget.produit.modele ?? '';
      final oldUnite = widget.produit.unite;
      final oldIsActif = widget.produit.isActif;

      // Déterminer les changements
      bool nameChanged = oldProductName != _nomController.text.trim();
      bool categoryChanged = oldCategoryId != _categorieSelectionnee?.idCategorie;
      bool descriptionChanged = oldDescription != _descriptionController.text.trim();
      bool marqueChanged = oldMarque != _marqueController.text.trim();
      bool modeleChanged = oldModele != _modelController.text.trim();
      bool uniteChanged = oldUnite != _selectedUnite;
      bool statusChanged = oldIsActif != _isActif;

      _updateProgress('Préparation des données...', 0.2);

      String? imageUrl = widget.produit.imageUrl;
      
      // Upload de la nouvelle image si nécessaire
      if (_selectedImage != null && _selectedImage != widget.produit.imageUrl) {
        _updateProgress('Upload de l\'image...', 0.4);
        imageUrl = await _processImageUploadOptimized(
          _selectedImage!,
          _nomController.text.trim(),
          'produits_com2',
        );
      }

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
        'categorieId': _categorieSelectionnee!.idCategorie,
        'categorieNom': _categorieSelectionnee!.nomCategorie,
        'unite': _selectedUnite,
        'imageUrl': imageUrl,
        'isActif': _isActif,
        'lastModified': FieldValue.serverTimestamp(),
      };

      _updateProgress('Modification...', 0.8);

      // Mettre à jour le produit principal
      await _firebaseHelper.updateDocument(
        collectionPath: 'produits_com2',
        documentId: widget.produit.idProduit,
        data: produitData,
        merge: true,
      );

      // Créer le produit modifié
      final modifiedProduct = Produitcom2(
        idProduit: widget.produit.idProduit,
        nomProduit: _nomController.text.trim(),
        description: _descriptionController.text.trim().isEmpty 
            ? null 
            : _descriptionController.text.trim(),
        marque: _marqueController.text.trim().isEmpty 
            ? null 
            : _marqueController.text.trim(),
        modele: _modelController.text.trim().isEmpty 
            ? null 
            : _modelController.text.trim(),
        codeBarre: _codeBarreController.text.trim().isEmpty 
            ? null 
            : _codeBarreController.text.trim(),
        reference: _referenceController.text.trim().isEmpty 
            ? null 
            : _referenceController.text.trim(),
        commentaires: _commentairesController.text.trim().isEmpty 
            ? null 
            : _commentairesController.text.trim(),
        categorieId: _categorieSelectionnee!.idCategorie,
        categorieNom: _categorieSelectionnee!.nomCategorie,
        unite: _selectedUnite,
        imageUrl: imageUrl,
        isActif: _isActif,
        dateCreation: widget.produit.dateCreation,
        creePar: widget.produit.creePar,
        
        lastModified: Timestamp.now(),
      );

      _updateProgress('Finalisation...', 1.0);

      // Notification système
      await NotificationService().createSystemNotification(
        title: 'Produit modifié',
        body: _buildNotificationBody(
          nameChanged: nameChanged,
          categoryChanged: categoryChanged,
          statusChanged: statusChanged,
          oldProductName: oldProductName,
          newProductName: modifiedProduct.nomProduit,
        ),
        type: 'product_modification',
        additionalData: _buildNotificationData(
          oldProductName: oldProductName,
          newProductName: modifiedProduct.nomProduit,
          productId: modifiedProduct.idProduit,
          nameChanged: nameChanged,
          categoryChanged: categoryChanged,
          descriptionChanged: descriptionChanged,
          marqueChanged: marqueChanged,
          modeleChanged: modeleChanged,
          uniteChanged: uniteChanged,
          statusChanged: statusChanged,
        ),
      );

      // Appeler le callback de modification
      widget.onModified(modifiedProduct);

      _showSuccessMessage('Produit modifié avec succès');

      // Fermer le panneau
      _closePanel();

    } catch (e) {
      print('❌ ERREUR GLOBALE: $e');
      _showErrorMessage('Erreur lors de la modification: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isModifying = false;
          _progressValue = 0.0;
          _progressMessage = '';
        });
      }
    }
  }

  // Construction des données pour la notification
  Map<String, dynamic> _buildNotificationData({
    required String oldProductName,
    required String newProductName,
    required String productId,
    required bool nameChanged,
    required bool categoryChanged,
    required bool descriptionChanged,
    required bool marqueChanged,
    required bool modeleChanged,
    required bool uniteChanged,
    required bool statusChanged,
  }) {
    return {
      'productId': productId,
      'oldProductName': oldProductName,
      'newProductName': newProductName,
      'numberOfChanges': [
        nameChanged,
        categoryChanged,
        descriptionChanged,
        marqueChanged,
        modeleChanged,
        uniteChanged,
        statusChanged,
      ].where((changed) => changed).length,
      'modifiedAt': DateTime.now().toIso8601String(),
      'changes': {
        if (nameChanged) 'name': {'from': oldProductName, 'to': newProductName},
        if (categoryChanged) 'category': 'modified',
        if (descriptionChanged) 'description': 'modified',
        if (marqueChanged) 'marque': 'modified',
        if (modeleChanged) 'modele': 'modified',
        if (uniteChanged) 'unite': 'modified',
        if (statusChanged) 'status': 'modified',
      },
    };
  }

  String _buildNotificationBody({
    required bool nameChanged,
    required bool categoryChanged,
    required bool statusChanged,
    required String oldProductName,
    required String newProductName,
  }) {
    List<String> changes = [];

    if (nameChanged) changes.add('nom modifié');
    if (categoryChanged) changes.add('catégorie modifiée');
    if (statusChanged) changes.add('statut modifié');

    String mainProductName = nameChanged ? newProductName : oldProductName;
    String changeSummary = changes.isNotEmpty ? changes.join(', ') : 'propriétés modifiées';

    return 'Le produit "$mainProductName" a été modifié ($changeSummary)';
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
                  _isModifying ? Icons.hourglass_empty : Icons.inventory_2,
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
                      _isModifying ? 'MODIFICATION...' : 'MODIFIER PRODUIT',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isModifying
                          ? _progressMessage
                          : 'Modification de ${widget.produit.nomProduit}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: _isModifying ? null : _closePanel,
              ),
            ],
          ),
          if (_isModifying) ...[
            const SizedBox(height: 16),
            Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progressValue,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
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

  // ===== BOUTONS D'ACTION =====
  Widget _buildScrollableActionButton() {
    return Column(
      children: [
        if (_isModifying) ...[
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
                Icon(Icons.info_outline, color: Colors.blue.shade600, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Modification en cours... Veuillez patienter sans fermer cette page.',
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
        Row(
          children: [
            Expanded(
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey.shade300,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _isModifying ? null : _closePanel,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.close, color: Colors.white, size: 24),
                        SizedBox(width: 12),
                        Text(
                          'ANNULER',
                          style: TextStyle(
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
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: _isModifying
                      ? null
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.orange,
                            AppColors.orange.withOpacity(0.8),
                          ],
                        ),
                  color: _isModifying ? Colors.grey.shade400 : null,
                  boxShadow: _isModifying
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
                    onTap: _isModifying ? null : _saveModifications,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isModifying) ...[
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ] else ...[
                          const Icon(Icons.update, color: Colors.white, size: 24),
                          const SizedBox(width: 12),
                        ],
                        Text(
                          _isModifying ? 'MODIFICATION...' : 'MODIFIER',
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
        ),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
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
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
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

  Widget _buildStatusSwitch() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isActif ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isActif ? Colors.green.shade200 : Colors.red.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (_isActif ? Colors.green : Colors.red).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isActif ? Icons.check_circle_outline : Icons.do_not_disturb_alt,
              color: _isActif ? Colors.green : Colors.red,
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
                    color: (_isActif ? Colors.green : Colors.red).shade700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isActif ? 'Produit actif et visible' : 'Produit désactivé',
                  style: TextStyle(
                    fontSize: 12,
                    color: (_isActif ? Colors.green : Colors.red).shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isActif,
            onChanged: (value) => setState(() => _isActif = value),
            activeColor: Colors.green,
            inactiveThumbColor: Colors.red,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.55,
          child: Transform.translate(
            offset: Offset(
              MediaQuery.of(context).size.width * 0.55 * _animation.value,
              0,
            ),
            child: Material(
              elevation: 16,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey.shade50, Colors.white],
                  ),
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
                            _buildSection(
                              title: 'Informations générales',
                              icon: Icons.info_outline,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _nomController,
                                  hint: 'Nom du produit *',
                                  prefixIcon: Icons.inventory_2,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                ModelChampsAvecSuffixe(
                                  controller: _descriptionController,
                                  hint: 'Description (optionnel)',
                                  prefixIcon: Icons.description,
                                  onTap: () {},
                                  maxLines: 3,
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildSection(
                              title: 'Détails du produit',
                              icon: Icons.details,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _marqueController,
                                        hint: 'Marque',
                                        prefixIcon: Icons.branding_watermark,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _modelController,
                                        hint: 'Modèle',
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
                                        controller: _codeBarreController,
                                        hint: 'Code-barres',
                                        prefixIcon: Icons.qr_code,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _referenceController,
                                        hint: 'Référence',
                                        prefixIcon: Icons.tag,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                ChampsSelectionSinguliere(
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
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildSection(
                              title: 'Catégorie',
                              icon: Icons.category,
                              children: [
                                ChampsSelectionCategoriecom2(
                                  label: 'Catégorie *',
                                  hint: 'Sélectionner une catégorie',
                                  categories: widget.categories,
                                  selectedCategorie: _categorieSelectionnee,
                                  onCategorieSelected: (category) => setState(() => _categorieSelectionnee = category),
                                  onAddPressed: () {
                                    // TODO: Naviguer vers l'ajout de catégorie
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildSection(
                              title: 'Image du produit',
                              icon: Icons.image,
                              children: [
                                ImageForm(
                                  initialImage: _selectedImage,
                                  onImageSelected: (image) {
                                    setState(() {
                                      _selectedImage = image;
                                    });
                                  },
                                  label: 'Image du produit',
                                  width: 200,
                                  height: 200,
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildSection(
                              title: 'Commentaires et statut',
                              icon: Icons.settings,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _commentairesController,
                                  hint: 'Commentaires (optionnel)',
                                  prefixIcon: Icons.comment,
                                  onTap: () {},
                                  maxLines: 3,
                                ),
                                const SizedBox(height: 20),
                                _buildStatusSwitch(),
                              ],
                            ),
                            const SizedBox(height: 40),
                            _buildScrollableActionButton(),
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