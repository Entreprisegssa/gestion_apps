import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_on_select.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selection_icone.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AjouterProduitPhone extends StatefulWidget {
  final DonneesProduitEcranDeGestionEtCategoriproduit appData;
  final VoidCallback onProductAdded;

  const AjouterProduitPhone(
      {super.key, required this.appData, required this.onProductAdded});

  @override
  State<AjouterProduitPhone> createState() => _AjouterProduitPhoneState();
}

class _AjouterProduitPhoneState extends State<AjouterProduitPhone> {
  final TextEditingController _produitNomController = TextEditingController();
  final TextEditingController _qteCritiqueController = TextEditingController();

  String? _selectedCategorie;
  String? _selectedUnite;
  CategorieProduit? _selectedCategoryObject;
  String? _selectedImage;
  final DonneesTableau _donneesunites = DonneesTableau();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  bool _isSubmitting = false;
  final NotificationService _notificationService = NotificationService();
  bool _isImageLoading = false;
  // 2. Ensuite, dans la classe _AjouterProduitsOrdiState, ajoutez une instance du service
  final LimitsService _limitsService = LimitsService();

  @override
  void dispose() {
    _produitNomController.dispose();
    _qteCritiqueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ajouter un Produit',
          style: TextStyle(color: Colors.black87),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      // Utilisez LayoutBuilder pour garantir que les contraintes sont transmises correctement
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight,
                minWidth: constraints.maxWidth,
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 10,
                          spreadRadius: 1,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Zone pour l'image du produit
                        Center(
                          child: SizedBox(
                            width: 180,
                            height: 180,
                            child: ImageForm(
                              initialImage: _selectedImage,
                              onImageSelected: (image) {
                                setState(() {
                                  _selectedImage = image;
                                });
                              },
                              label: 'Image produit',
                            ),
                          ),
                        ),
              
                        const SizedBox(height: 24),
              
                        // Nom du produit
                        ModelChampsAvecSuffixe(
                          controller: _produitNomController,
                          hint: 'Entrer le nom du produit',
                          prefixIcon: Icons.shopping_bag,
                          onTap: () {},
                        ),
              
                        const SizedBox(height: 16),
              
                        // Catégorie
                        ChampsOnSelect(
                          categories: widget.appData.categories,
                          selectedCategory: _selectedCategoryObject,
                          onCategorySelected: (category) {
                            setState(() {
                              _selectedCategoryObject = category as CategorieProduit?;
                              _selectedCategorie = category?.nomCategorie;
                            });
                          },
                          onAddNewCategory: () async {
                            final newCategory =
                                await showAddCategoryDialog(context);
                            if (newCategory != null && mounted) {
                              try {
                                // Capturer le ScaffoldMessenger avant les opérations asynchrones
                                final scaffoldMessenger =
                                    ScaffoldMessenger.of(context);
              
                                // Afficher un indicateur de chargement
                                scaffoldMessenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Création de la catégorie en cours...'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
              
                                // Préparer les données de la catégorie
                                final Map<String, dynamic> categorieData = {
                                  'nomCategorie': newCategory.nomCategorie,
                                  'iconName': newCategory.iconName,
                                  'date': Timestamp.now(),
                                };
              
                                // Ajouter la catégorie à Firebase
                                final String categorieId =
                                    await _firebaseHelper.addDocument(
                                  collectionPath: 'categories',
                                  data: categorieData,
                                );
              
                                // Mettre à jour l'ID de la catégorie avec celui généré par Firebase
                                final CategorieProduit updatedCategory =
                                    CategorieProduit(
                                  idCategorie: categorieId,
                                  nomCategorie: newCategory.nomCategorie,
                                  date: newCategory.date,
                                  icon: newCategory.icon,
                                  iconName: newCategory.iconName,
                                );
              
                                // Vérifier à nouveau si le widget est toujours monté après les opérations asynchrones
                                if (mounted) {
                                  setState(() {
                                    widget.appData.categories
                                        .add(updatedCategory);
                                    _selectedCategoryObject = updatedCategory;
                                    _selectedCategorie =
                                        updatedCategory.nomCategorie;
                                  });
              
                                  // Afficher confirmation
                                  scaffoldMessenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Catégorie ajoutée avec succès'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                }
                              } catch (e) {
                                // Vérifier si le widget est toujours monté avant d'afficher l'erreur
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Erreur lors de l\'ajout de la catégorie: $e'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            }
                          },
                          prefixIcon: Icons.category,
                          suffixIcon: Icons.add_circle_outline,
                          hint: 'Sélectionner la catégorie',
                        ),
              
                        const SizedBox(height: 16),
              
                        // Unité
                        ChampsSelectionSinguliere(
                          availableUnits: _donneesunites.unites,
                          selectedUnit: _selectedUnite,
                          onUnitSelected: (unit) {
                            setState(() {
                              _selectedUnite = unit;
                            });
                          },
                          onAddNewUnit: () {},
                          prefixIcon: Icons.straighten,
                          suffixIcon: Icons.add_circle_outline,
                          showSuffixIcon: false,
                          hint: 'Unité',
                        ),
              
                        const SizedBox(height: 16),
              
                        // Niveau de rupture
                        ModelChampsAvecSuffixe(
                          controller: _qteCritiqueController,
                          hint: 'Niveau de ruptures',
                          prefixIcon: Icons.warning,
                          keyboardType: TextInputType.number,
                          onTap: () {},
                        ),
              
                        const SizedBox(height: 32),
              
                        // Boutons d'action
                        Container(
                          child: Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  onPressed: _isSubmitting
                                      ? null
                                      : () {
                                          Navigator.pop(context);
                                        },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    backgroundColor: Colors.grey[200],
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text(
                                    'ANNULER',
                                    style: TextStyle(
                                      color: AppColors.gris,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              SafeActionButtons.custom(
                                text: 'ENEREGISTRER',
                                onPressed: _isSubmitting
                                    ? () async {}
                                    : _saveProduct,
                                color: AppColors.orange,
                                processingText: 'Enregistrement en cours...',
                                icon: Icons.save,
                                height: 34,
                                borderRadius: 8,
                                onError: (error) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Erreur lors de la modification: $error'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                },
                                onSuccess: () {
                                  // Les actions de succès sont déjà incluses dans _saveModifications
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  } // Widget pour ajouter une nouvelle catégorie avec sélection d'icône

  Future<CategorieProduit?> showAddCategoryDialog(BuildContext context) async {
    final TextEditingController controller = TextEditingController();
    final IconesProduitsForestiersPulverisation iconesData =
        IconesProduitsForestiersPulverisation();
    CategorieProduit? newCategory;
    IconData selectedIcon = Icons.science; // Icône par défaut

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (statefulContext, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.blanc,
            title: const Text(
              'Ajouter une catégorie',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
            ),
            content: Container(
              width: MediaQuery.of(statefulContext).size.width * 0.8,
              constraints: const BoxConstraints(
                maxWidth: 400,
                maxHeight: 400, // Limiter la hauteur maximale du contenu
              ),
              child: SingleChildScrollView(
                // Rendre le contenu scrollable
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Champ nom
                    TextField(
                      controller: controller,
                      decoration: InputDecoration(
                        hintText: 'Nom de la catégorie',
                        prefixIcon:
                            const Icon(Icons.category, color: AppColors.vert),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(
                            color: Color(0xFFEEEEEE),
                            width: 1.0,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 14.0,
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                      autofocus: true,
                    ),

                    const SizedBox(height: 16),

                    // Sélection d'icône
                    ModelSelectionIcone(
                      selectedIcon: selectedIcon,
                      onIconSelected: (icon) {
                        setDialogState(() {
                          selectedIcon = icon;
                        });
                      },
                      maxLines: 4,
                      availableIcons: iconesData.getAllIconsData(),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 10.0,
                      ),
                      backgroundColor: Colors.grey[200],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'ANNULER',
                      style: TextStyle(
                        color: AppColors.gris,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () {
                      if (controller.text.isNotEmpty) {
                        // Obtenir le nom de l'icône
                        final String iconName =
                            iconesData.getIconName(selectedIcon);

                        // Créer une nouvelle catégorie avec un ID temporaire
                        newCategory = CategorieProduit(
                          idCategorie:
                              'temp_${DateTime.now().millisecondsSinceEpoch}',
                          nomCategorie: controller.text,
                          date: Timestamp.now(),
                          icon: selectedIcon,
                          iconName: iconName,
                        );
                        Navigator.pop(dialogContext, newCategory);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.vert,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 10.0,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'ENREGISTRER',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 24.0,
            ),
          );
        },
      ),
    );

    return newCategory;
  }

  // Nouvelle fonction pour traiter et uploader l'image
  Future<String> _processImageUpload(String? selectedImage) async {
    if (selectedImage == null || selectedImage.isEmpty) {
      return ''; // Pas d'image sélectionnée
    }

    print("🖼️ Traitement de l'image détecté");

    // Si l'image est déjà une URL
    if (selectedImage.startsWith('http')) {
      print("📝 Image déjà en URL: $selectedImage");
      return selectedImage;
    }

    try {
      // Traitement pour Base64 ou chemin de fichier local
      if (selectedImage.startsWith('data:image/') ||
          selectedImage.startsWith('/9j/')) {
        print("🔄 Traitement de l'image Base64");

        // Compression et conversion Base64 -> File
        final File tempFile = await ImageCompressor.compressAndGetFile(
          selectedImage,
          'produit_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );

        return await uploadProductImage(
            tempFile.path, _produitNomController.text);
      } else if (!selectedImage.startsWith('http')) {
        print("🔄 Upload du fichier local");
        return await uploadProductImage(
            selectedImage, _produitNomController.text);
      }
    } catch (e) {
      print("❌ Erreur lors de l'upload de l'image: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Erreur lors de l'upload de l'image: $e"),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ));
      }
    }

    return ''; // En cas d'échec, retourner une chaîne vide
  }

  // Fonction pour uploader l'image sur Firebase Storage
  Future<String> uploadProductImage(
      String imagePath, String productName) async {
    try {
      // Sanitize le nom du produit pour l'utiliser dans le nom du fichier
      String sanitizedProductName = productName
          .replaceAll(RegExp(r'[^\w\s]+'), '')
          .replaceAll(' ', '_')
          .toLowerCase();

      // Créer une référence unique pour l'image
      String fileName =
          'product_${sanitizedProductName}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference storageReference =
          FirebaseStorage.instance.ref().child('products').child(fileName);

      // Créer un fichier depuis le chemin
      File imageFile = File(imagePath);

      // Uploader le fichier
      print("🔄 Début de l'upload sur Firebase Storage");
      TaskSnapshot uploadTask = await storageReference.putFile(imageFile);

      // Obtenir l'URL de téléchargement
      String downloadUrl = await uploadTask.ref.getDownloadURL();
      print("✅ Image uploadée avec succès: $downloadUrl");

      return downloadUrl;
    } catch (e) {
      print("❌ Erreur lors de l'upload sur Firebase Storage: $e");
      // Relancer l'exception pour que l'appelant puisse la gérer
      throw Exception('Erreur lors de l\'upload de l\'image: $e');
    }
  }

  Future<void> _saveProduct() async {
    // Vérifier que les champs requis sont remplis
    if (_produitNomController.text.isEmpty ||
        _qteCritiqueController.text.isEmpty ||
        _selectedCategoryObject == null ||
        _selectedUnite == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir tous les champs obligatoires'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Vérifier si la création d'un nouveau produit est autorisée
    bool canCreate = await _limitsService.canCreateProduct(context);
    if (!canCreate) {
      // La fonction canCreateProduct affichera automatiquement une alerte animée
      return;
    }

    setState(() {
      _isSubmitting = true;
      _isImageLoading = true;
    });

    try {
      // Créer un Completer pour suivre la complétion du processus principal
      final Completer<String> mainProcessCompleter = Completer<String>();

      // Traiter et uploader l'image d'abord
      String imageUrl = '';
      if (_selectedImage != null && _selectedImage!.isNotEmpty) {
        try {
          // Afficher un indicateur de progression pour l'image
          if (mounted) {
            // ScaffoldMessenger.of(context).showSnackBar(
            //   const SnackBar(
            //     content: Text('Traitement de l\'image en cours...'),
            //     duration: Duration(seconds: 1),
            //   ),
            // );
          }

          imageUrl = await _processImageUpload(_selectedImage);

          print("📝 URL de l'image après traitement: $imageUrl");
        } catch (e) {
          print("❌ Erreur lors du traitement de l'image: $e");
          // Continuer sans image en cas d'erreur
          imageUrl = '';
        }
      }

      setState(() {
        _isImageLoading = false;
      });

      // Préparer les données à enregistrer
      final Map<String, dynamic> produitData = {
        'nomProduit': _produitNomController.text,
        'qteCritique': int.tryParse(_qteCritiqueController.text) ?? 0,
        'unites': _selectedUnite,
        'categorieId': _selectedCategoryObject!.idCategorie,
        'categorieNom': _selectedCategoryObject!.nomCategorie,
        'iconName': _selectedCategoryObject!.iconName,
        'imageProduit': imageUrl, // Utiliser l'URL obtenue
        'date': Timestamp.now(),
        'qteEnStock': 0, // Ajouter un stock initial à zéro
        'reference': '', // Référence vide par défaut
        'isActif': true, // Ajouter le statut d'activité
      };

      // Créer le produit principal et l'initialiser uniquement dans les magasins les plus récents
      // Après cette phase, l'UI sera libérée immédiatement
      Future.microtask(() async {
        try {
          // Ajouter le produit à Firestore
          String produitId = await _firebaseHelper.addDocument(
            collectionPath: 'produits',
            data: produitData,
          );

          // Compléter le Completer pour indiquer que la phase principale est terminée
          mainProcessCompleter.complete(produitId);

          // Créer l'objet produit pour mise à jour locale immédiate
          final newProduct = ModelPorduitEcranDeLecranDeGestion(
            id: produitId,
            nomProduit: _produitNomController.text,
            qteCritique: int.tryParse(_qteCritiqueController.text) ?? 0,
            qteEnStock: 0,
            unites: _selectedUnite!,
            categorieproduit: [_selectedCategoryObject!],
            imageProduit: imageUrl,
            date: Timestamp.now(),
            isActif: true,
          );

          // Mise à jour de la liste locale immédiate pour une UI réactive
          if (mounted) {
            setState(() {
              widget.appData.produits.add(newProduct);
            });
          }

          // Notifier le parent de la création réussie
          widget.onProductAdded();

          // Fermer l'écran immédiatement après succès
          if (mounted) {
            Navigator.pop(context);
          }
        } catch (e) {
          if (!mainProcessCompleter.isCompleted) {
            mainProcessCompleter.completeError(e);
          }
          throw e;
        }
      });

      // Attendre que le processus principal soit terminé
      String produitId = await mainProcessCompleter.future;

      // Lancer l'initialisation dans les magasins en arrière-plan
      // Cette tâche de fond n'empêche pas l'utilisateur de continuer à utiliser l'app
      _initializeProductInStoresBackground(
        produitId: produitId,
        productName: _produitNomController.text,
        categoryObject: _selectedCategoryObject!,
        selectedUnit: _selectedUnite!,
        qteCritique: int.tryParse(_qteCritiqueController.text) ?? 0,
        imageUrl: imageUrl,
      );

      // Réinitialiser les champs uniquement si nécessaire (au cas où on reste sur la page)
      _produitNomController.clear();
      _qteCritiqueController.clear();
      setState(() {
        _selectedCategorie = null;
        _selectedCategoryObject = null;
        _selectedUnite = null;
        _selectedImage = null;
        _isSubmitting = false;
      });
    } catch (e) {
      // Réactiver le bouton
      setState(() {
        _isSubmitting = false;
        _isImageLoading = false;
      });

      // Afficher l'erreur
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'enregistrement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Méthode en arrière-plan pour initialiser le produit dans les magasins
  Future<void> _initializeProductInStoresBackground({
    required String produitId,
    required String productName,
    required CategorieProduit categoryObject,
    required String selectedUnit,
    required int qteCritique,
    required String imageUrl,
  }) async {
    try {
      // 1. Récupérer tous les magasins existants
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      if (magasinsSnapshot.docs.isNotEmpty) {
        // Créer des listes pour traiter les opérations en parallèle
        List<Future> storeOperations = [];
        List<Future> notificationOperations = [];

        // 2. Pour chaque magasin, initialiser le produit dans sa sous-collection
        for (final magasinDoc in magasinsSnapshot.docs) {
          final magasinId = magasinDoc.id;
          final magasinData = magasinDoc.data() as Map<String, dynamic>;
          final magasinNom = magasinData['nom'] ?? 'Magasin';

          // Créer un map pour le produit dans le magasin
          final Map<String, dynamic> produitMagasinData = {
            'idProduit': produitId,
            'nomProduit': productName,
            'categorie': categoryObject.nomCategorie,
            'categorieId': categoryObject.idCategorie,
            'unite': selectedUnit,
            'reference': '',
            'prixVente': [], // Liste vide pour les prix de vente
            'prixAchat': [], // Liste vide pour les prix d'achat
            'isActif': true,
            'qte': 0, // Quantité initiale à zéro
            'dateAjout': Timestamp.now(),
            'qteCritique': qteCritique,
            'imageProduit': imageUrl, // Ajouter l'URL de l'image
          };

          // Ajouter l'opération à la liste sans attendre son exécution
          storeOperations.add(
            FirebaseFirestore.instance
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(produitId)
                .set(produitMagasinData),
          );

          // Créer une notification pour ce magasin
          notificationOperations.add(
            _notificationService.createProductNotification(
              storeId: magasinId,
              storeName: magasinNom,
              productName: productName,
              action: 'create',
              additionalData: {
                'productId': produitId,
                'categorie': categoryObject.nomCategorie,
                'categorieId': categoryObject.idCategorie,
                'unite': selectedUnit,
                'qteCritique': qteCritique,
                'qteInitiale': 0,
                'dateCreation': DateTime.now().toIso8601String(),
                'imageProduit': imageUrl,
              },
            ),
          );
        }

        // Créer une notification système générale
        notificationOperations.add(
          _notificationService.createSystemNotification(
            title: 'Nouveau produit créé',
            body:
                'Le produit "$productName" (${categoryObject.nomCategorie}) a été ajouté et initialisé dans ${magasinsSnapshot.docs.length} magasins',
            type: 'product_creation',
            additionalData: {
              'productId': produitId,
              'productName': productName,
              'categorie': categoryObject.nomCategorie,
              'categorieId': categoryObject.idCategorie,
              'unite': selectedUnit,
              'qteCritique': qteCritique,
              'numberOfStores': magasinsSnapshot.docs.length,
              'createdAt': DateTime.now().toIso8601String(),
              'imageProduit': imageUrl,
            },
          ),
        );

        // Exécuter toutes les opérations d'enregistrement de produit en parallèle
        await Future.wait(storeOperations);

        // Puis exécuter toutes les opérations de notification en parallèle
        await Future.wait(notificationOperations);

        print(
            '✅ Produit initialisé dans ${magasinsSnapshot.docs.length} magasins en arrière-plan');
      }
    } catch (e) {
      print(
          '❌ Erreur lors de l\'initialisation du produit dans les magasins: $e');
      // Cette erreur est simplement loggée, car c'est une opération en arrière-plan
    }
  }
}
