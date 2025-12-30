import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/class_rapport_by_fonction_cloud.dart';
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

class AjouterProduitsOrdi extends StatefulWidget {
  final List<CategorieProduit> categories;
  final Function(ModelPorduitEcranDeLecranDeGestion) onProductCreated;
  final Function(CategorieProduit)? onCategoryAdded;

  const AjouterProduitsOrdi({
    Key? key,
    required this.categories,
    required this.onProductCreated,
    this.onCategoryAdded,
  }) : super(key: key);

  @override
  State<AjouterProduitsOrdi> createState() => _AjouterProduitsOrdiState();
}

class _AjouterProduitsOrdiState extends State<AjouterProduitsOrdi> {
  final TextEditingController _produitNomController = TextEditingController();
  final TextEditingController _qteCritiqueController = TextEditingController();

  String? _selectedCategorie;
  String? _selectedUnite;
  CategorieProduit? _selectedCategoryObject;
  String? _selectedImage;
  final DonneesTableau _donneesunites = DonneesTableau();
  final _firebaseHelper = FirebaseHelper();
  bool _isSubmitting = false;
     final NotificationService _notificationService = NotificationService();
  final LimitsService _limitsService = LimitsService();
  bool _isImageLoading = false;

  final ServiceReportingOptimise _reportingService =
      ServiceReportingOptimise(); // Ajout du service

  @override
  void dispose() {
    _produitNomController.dispose();
    _qteCritiqueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Titre du formulaire
          const Text(
            'ENREGISTRER UN PRODUIT',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.gris),
          ),

          const SizedBox(height: 25),

          // Contenu du formulaire
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Colonne de gauche avec l'image
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Container pour l'image
                    SizedBox(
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
                  ],
                ),

                const SizedBox(width: 20),

                // Colonne de droite avec les champs
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nom du produit
                      ModelChampsAvecSuffixe(
                        controller: _produitNomController,
                        hint: 'Entrer le nom du produit',
                        prefixIcon: Icons.shopping_bag,
                        onTap: () {},
                      ),

                      const SizedBox(height: 13),

                      // Catégorie avec le widget ChampsOnSelect
                      ChampsOnSelect(
                        categories: widget.categories,
                        selectedCategory: _selectedCategoryObject,
                        onCategorySelected: (category) {
                          setState(() {
                            _selectedCategoryObject = category as CategorieProduit;
                            _selectedCategorie = category.nomCategorie;
                          });
                        },
                        onAddNewCategory: () async {
                          final newCategory =
                              await showAddCategoryDialog(context);
                          if (newCategory != null && mounted) {
                            // Vérifier si le widget est toujours monté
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
                                  // Ne pas ajouter directement ici, comme on l'a vu précédemment
                                  _selectedCategoryObject = updatedCategory;
                                  _selectedCategorie =
                                      updatedCategory.nomCategorie;
                                });

                                // Notifier le widget parent pour ajouter la catégorie à la liste globale
                                widget.onCategoryAdded?.call(updatedCategory);

                                // Afficher confirmation
                                scaffoldMessenger.showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Catégorie ajoutée avec succès'),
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

                      // Unité et niveau de rupture sur la même ligne
                      Row(
                        children: [
                          Expanded(
                            child: ChampsSelectionSinguliere(
                              availableUnits: _donneesunites
                                  .unites, // Liste des unités disponibles
                              selectedUnit:
                                  _selectedUnite, // Unité sélectionnée (une seule)
                              onUnitSelected: (unit) {
                                setState(() {
                                  _selectedUnite =
                                      unit; // Mettre à jour l'unité sélectionnée
                                });
                              },
                              onAddNewUnit: () {},
                              showSuffixIcon: false,
                              prefixIcon: Icons.straighten, // Icône du champ
                              suffixIcon: Icons
                                  .add_circle_outline, // Icône pour ajouter une unité
                              hint: 'Unité', // Texte d'indication
                            ),
                          ),
                          const SizedBox(width: 16),

                          // Niveau de rupture (inchangé)
                          Expanded(
                            child: ModelChampsAvecSuffixe(
                              controller: _qteCritiqueController,
                              hint: 'Niveau de ruptures',
                              prefixIcon: Icons.warning,
                              keyboardType: TextInputType.number,
                              onTap: () {},
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SizedBox(
            child: SafeActionButtons.custom(
              text: 'ENEREGISTRER',
              onPressed: _isSubmitting ? () async {} : _saveProduct,
              color: AppColors.orange,
              processingText: 'Enregistrement en cours...',
              icon: Icons.save,
              height: 34,
              width: double.infinity,
              borderRadius: 8,
              onError: (error) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la modification: $error'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              onSuccess: () {
                // Les actions de succès sont déjà incluses dans _saveModifications
              },
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour ajouter une nouvelle catégorie avec sélection d'icône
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
              ),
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
                    availableIcons: iconesData.getAllIconsData(),
                  ),
                ],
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

                        // Créer une nouvelle catégorie avec un ID unique temporaire
                        // (il sera remplacé par l'ID Firebase après création)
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
          duration: const Duration(seconds: 3),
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
      // Capturer toutes les données nécessaires avant le traitement
      final String productName = _produitNomController.text;
      final int qteCritique = int.tryParse(_qteCritiqueController.text) ?? 0;
      final String selectedUnit = _selectedUnite!;
      final CategorieProduit categoryObject = _selectedCategoryObject!;
      final String? capturedImage = _selectedImage;

      // Traiter et uploader l'image
      String imageUrl = '';
      if (capturedImage != null && capturedImage.isNotEmpty) {
        try {
          imageUrl = await _processImageUpload(capturedImage);
          print("📝 URL de l'image après traitement: $imageUrl");
        } catch (e) {
          print("❌ Erreur lors du traitement de l'image: $e");
          // Continuer sans image en cas d'erreur
          imageUrl = '';

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("L'image n'a pas pu être téléchargée: $e"),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      }

      // S'assurer que le widget est toujours monté
      if (!mounted) {
        return;
      }

      setState(() {
        _isImageLoading = false;
      });

      // Préparer les données à enregistrer
      final Map<String, dynamic> produitData = {
        'nomProduit': productName,
        'qteCritique': qteCritique,
        'unites': selectedUnit,
        'categorieId': categoryObject.idCategorie,
        'categorieNom': categoryObject.nomCategorie,
        'iconName': categoryObject.iconName,
        'imageProduit': imageUrl,
        'date': Timestamp.now(),
        'qteEnStock': 0,
        'reference': '',
        'isActif': true,
      };

      // Ajouter le produit à Firestore
      String produitId = await _firebaseHelper.addDocument(
        collectionPath: 'produits',
        data: produitData,
      );

      // Créer l'objet produit
      final newProduct = ModelPorduitEcranDeLecranDeGestion(
        id: produitId,
        nomProduit: productName,
        qteCritique: qteCritique,
        qteEnStock: 0,
        unites: selectedUnit,
        categorieproduit: [categoryObject],
        imageProduit: imageUrl,
        date: Timestamp.now(),
        isActif: true,
      );

      // Notifier le parent de la création réussie sans naviguer ni fermer l'écran
      if (mounted) {
        // Appeler le callback une seule fois
        widget.onProductCreated(newProduct);

        // Réinitialiser le formulaire
        _resetForm();

        // Afficher un message de succès
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produit enregistré avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Lancer l'initialisation dans les magasins en arrière-plan
      _initializeProductInStoresBackground(
        produitId: produitId,
        productName: productName,
        categoryObject: categoryObject,
        selectedUnit: selectedUnit,
        qteCritique: qteCritique,
        imageUrl: imageUrl,
      );
    } catch (e) {
      if (mounted) {
        // Réactiver le bouton en cas d'erreur
        setState(() {
          _isSubmitting = false;
          _isImageLoading = false;
        });

        // Afficher l'erreur
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'enregistrement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Méthode pour réinitialiser le formulaire
  void _resetForm() {
    if (mounted) {
      _produitNomController.clear();
      _qteCritiqueController.clear();
      setState(() {
        _selectedCategorie = null;
        _selectedCategoryObject = null;
        _selectedUnite = null;
        _selectedImage = null;
        _isSubmitting = false;
        _isImageLoading = false;
      });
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
      // Créer des copies locales des données pour éviter les problèmes de null safety
      final String localProductId = produitId;
      final String localProductName = productName;
      final String localCategoryName = categoryObject.nomCategorie;
      final String localCategoryId = categoryObject.idCategorie;
      final String localSelectedUnit = selectedUnit;
      final int localQteCritique = qteCritique;
      final String localImageUrl = imageUrl;

      // 1. Récupérer tous les magasins existants
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      if (magasinsSnapshot.docs.isNotEmpty) {
        // Créer des listes pour traiter les opérations en parallèle
        List<Future> storeOperations = [];
        List<Future> notificationOperations = [];

        // 2. Pour chaque magasin, initialiser le produit dans sa sous-collection
        for (final magasinDoc in magasinsSnapshot.docs) {
          final String magasinId = magasinDoc.id;
          final Map<String, dynamic> magasinData =
              magasinDoc.data() as Map<String, dynamic>;
          final String magasinNom = magasinData['nom'] ?? 'Magasin';

          // Créer un map pour le produit dans le magasin
          final Map<String, dynamic> produitMagasinData = {
            'idProduit': localProductId,
            'nomProduit': localProductName,
            'categorie': localCategoryName,
            'categorieId': localCategoryId,
            'unite': localSelectedUnit,
            'reference': '',
            'prixVente': [],
            'prixAchat': [],
            'isActif': true,
            'qte': 0,
            'dateAjout': Timestamp.now(),
            'qteCritique': localQteCritique,
            'imageProduit': localImageUrl,
          };

          // Ajouter l'opération à la liste sans attendre son exécution
          storeOperations.add(
            FirebaseFirestore.instance
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(localProductId)
                .set(produitMagasinData),
          );

          // Créer une notification pour ce magasin
          notificationOperations.add(
            _notificationService.createProductNotification(
              storeId: magasinId,
              storeName: magasinNom,
              productName: localProductName,
              action: 'create',
              additionalData: {
                'productId': localProductId,
                'categorie': localCategoryName,
                'categorieId': localCategoryId,
                'unite': localSelectedUnit,
                'qteCritique': localQteCritique,
                'qteInitiale': 0,
                'dateCreation': DateTime.now().toIso8601String(),
                'imageProduit': localImageUrl,
              },
            ),
          );
        }

        // Créer une notification système générale
        notificationOperations.add(
          _notificationService.createSystemNotification(
            title: 'Nouveau produit créé',
            body:
                'Le produit "$localProductName" ($localCategoryName) a été ajouté et initialisé dans ${magasinsSnapshot.docs.length} magasins',
            type: 'product_creation',
            additionalData: {
              'productId': localProductId,
              'productName': localProductName,
              'categorie': localCategoryName,
              'categorieId': localCategoryId,
              'unite': localSelectedUnit,
              'qteCritique': localQteCritique,
              'numberOfStores': magasinsSnapshot.docs.length,
              'createdAt': DateTime.now().toIso8601String(),
              'imageProduit': localImageUrl,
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
