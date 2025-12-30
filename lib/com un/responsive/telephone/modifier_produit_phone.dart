import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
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

class ModifierProduitPhone extends StatefulWidget {
  final ModelPorduitEcranDeLecranDeGestion produit;
  final Function(ModelPorduitEcranDeLecranDeGestion) onModified;
  final List<CategorieProduit> categories;
  final List<String> unites;
  final VoidCallback onClose;

  const ModifierProduitPhone({
    Key? key,
    required this.produit,
    required this.onModified,
    required this.categories,
    required this.unites,
    required this.onClose,
  }) : super(key: key);

  @override
  State<ModifierProduitPhone> createState() => _ModifierProduitPhoneState();
}

class _ModifierProduitPhoneState extends State<ModifierProduitPhone>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  final TextEditingController _produitNomController = TextEditingController();
  final TextEditingController _qteCritiqueController = TextEditingController();

  String? _selectedCategorie;
  String? _selectedUnite;
  CategorieProduit? _selectedCategoryObject;
  String? _selectedImage;
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  bool _isSubmitting = false;

  bool _isImageLoading = true;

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
    _produitNomController.text = widget.produit.nomProduit;
    _qteCritiqueController.text = widget.produit.qteCritique.toString();
    _selectedUnite =
        widget.produit.unites.isNotEmpty ? widget.produit.unites : null;
    _selectedImage = widget.produit.imageProduit;

    if (widget.produit.categorieproduit.isNotEmpty) {
      _selectedCategoryObject = widget.produit.categorieproduit.first;
      _selectedCategorie = _selectedCategoryObject?.nomCategorie;
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _produitNomController.dispose();
    _qteCritiqueController.dispose();
    super.dispose();
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      widget.onClose();
    });
  }

  // Méthode pour charger l'image de manière asynchrone
  Future<void> _loadProductImage() async {
    setState(() {
      _isImageLoading = true;
    });

    try {
      if (widget.produit.imageProduit.isNotEmpty) {
        _selectedImage = widget.produit.imageProduit;
        print(
            "🖼️ Image chargée: ${_selectedImage != null ? (_selectedImage!.length > 50 ? '[Image longue]' : _selectedImage) : 'null'}");
      }
    } catch (e) {
      print("❌ Erreur lors du chargement de l'image: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isImageLoading = false;
        });
      }
    }
  }

  // Structure principale pour enregistrer les modifications
  Future<void> _saveModifications() async {
    // Vérification des champs requis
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

    try {
      print("🔄 Début de la modification du produit");

      // Capturer les anciennes valeurs pour la notification
      final oldProductName = widget.produit.nomProduit;
      final oldCategory = widget.produit.categorieproduit.isNotEmpty
          ? widget.produit.categorieproduit.first.nomCategorie
          : '';
      final oldUnit = widget.produit.unites;
      final oldQteCritique = widget.produit.qteCritique;
      final oldImageUrl = widget.produit.imageProduit;

      // Déterminer les changements pour la notification
      bool nameChanged = oldProductName != _produitNomController.text;
      bool categoryChanged =
          oldCategory != _selectedCategoryObject?.nomCategorie;
      bool unitChanged = oldUnit != _selectedUnite;
      bool qteCritiqueChanged =
          oldQteCritique != (num.tryParse(_qteCritiqueController.text) ?? 0);

      // Gérer l'upload de l'image d'abord
      String imageUrl = oldImageUrl;
      if (_selectedImage != null && _selectedImage != oldImageUrl) {
        // Traitement de l'image en priorité
        imageUrl = await _processImageUpload(_selectedImage!, oldImageUrl);
      }

      // Créer un produit modifié (conserver l'ID et la date d'origine)
      final modifiedProduct = ModelPorduitEcranDeLecranDeGestion(
        id: widget.produit.id,
        nomProduit: _produitNomController.text,
        qteCritique: num.tryParse(_qteCritiqueController.text) ?? 0,
        date: widget.produit.date,
        unites: _selectedUnite!,
        categorieproduit: [_selectedCategoryObject!],
        imageProduit: imageUrl,
        qteEnStock: widget.produit.qteEnStock,
      );

      // Préparation des données pour Firestore
      final Map<String, dynamic> produitData = {
        'nomProduit': modifiedProduct.nomProduit,
        'qteCritique': modifiedProduct.qteCritique,
        'unites': modifiedProduct.unites,
        'categorieId': modifiedProduct.categorieproduit.isNotEmpty
            ? modifiedProduct.categorieproduit.first.idCategorie
            : '',
        'categorieNom': modifiedProduct.categorieproduit.isNotEmpty
            ? modifiedProduct.categorieproduit.first.nomCategorie
            : '',
        'iconName': modifiedProduct.categorieproduit.isNotEmpty
            ? modifiedProduct.categorieproduit.first.iconName
            : 'category',
        'imageProduit': modifiedProduct.imageProduit,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Mettre à jour le produit principal
      if (modifiedProduct.id != null && modifiedProduct.id!.isNotEmpty) {
        await _firebaseHelper.updateDocument(
          collectionPath: 'produits',
          documentId: modifiedProduct.id!,
          data: produitData,
          merge: true,
        );
      }

      // Appeler le callback de modification pour mettre à jour l'UI immédiatement
      widget.onModified(modifiedProduct);

      // Afficher confirmation
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produit modifié avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Fermer le panneau
      _closePanel();

      // Lancer les mises à jour en arrière-plan sans attendre
      _updateProductInStores(
        modifiedProduct: modifiedProduct,
        oldProductName: oldProductName,
        oldCategory: oldCategory,
        oldUnit: oldUnit,
        oldQteCritique: oldQteCritique,
        nameChanged: nameChanged,
        categoryChanged: categoryChanged,
        unitChanged: unitChanged,
        qteCritiqueChanged: qteCritiqueChanged,
      );
    } catch (e) {
      print('❌ ERREUR GLOBALE: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la modification: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Traitement de l'image séparé pour plus de clarté
  Future<String> _processImageUpload(
      String selectedImage, String oldImageUrl) async {
    print("🖼️ Traitement de l'image détecté");

    if (selectedImage.startsWith('http')) {
      print("📝 Nouvelle image URL: $selectedImage");
      return selectedImage; // L'image est déjà une URL valide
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
            context, tempFile.path, _produitNomController.text);
      } else if (!selectedImage.startsWith('http')) {
        print("🔄 Upload du fichier local");
        return await uploadProductImage(
            context, selectedImage, _produitNomController.text);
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

    // Retourner l'ancienne URL par défaut en cas d'échec
    return oldImageUrl.isNotEmpty ? oldImageUrl : '';
  }

  Map<String, dynamic> _buildNotificationData({
    required String oldProductName,
    required String newProductName,
    required String oldCategory,
    required String newCategory,
    required String oldUnit,
    required String newUnit,
    required num oldQteCritique,
    required num newQteCritique,
    required String productId,
    required bool nameChanged,
    required bool categoryChanged,
    required bool unitChanged,
    required bool qteCritiqueChanged,
  }) {
    return {
      'productId': productId,
      'oldProductName': oldProductName,
      'changes': {
        if (nameChanged)
          'name': {
            'from': oldProductName,
            'to': newProductName,
          },
        if (categoryChanged)
          'category': {
            'from': oldCategory,
            'to': newCategory,
          },
        if (unitChanged)
          'unit': {
            'from': oldUnit,
            'to': newUnit,
          },
        if (qteCritiqueChanged)
          'criticalQty': {
            'from': oldQteCritique,
            'to': newQteCritique,
          },
      },
      'modifiedAt': DateTime.now().toIso8601String(),
      'modificationSummary': _buildModificationSummary(
        nameChanged: nameChanged,
        categoryChanged: categoryChanged,
        unitChanged: unitChanged,
        qteCritiqueChanged: qteCritiqueChanged,
        oldProductName: oldProductName,
        newProductName: newProductName,
        oldCategory: oldCategory,
        newCategory: newCategory,
      ),
    };
  }

  String _buildModificationSummary({
    required bool nameChanged,
    required bool categoryChanged,
    required bool unitChanged,
    required bool qteCritiqueChanged,
    required String oldProductName,
    required String newProductName,
    required String oldCategory,
    required String newCategory,
  }) {
    List<String> changes = [];

    if (nameChanged) {
      changes.add('nom: "$oldProductName" → "$newProductName"');
    }
    if (categoryChanged) {
      changes.add('catégorie: "$oldCategory" → "$newCategory"');
    }
    if (unitChanged) {
      changes.add('unité modifiée');
    }
    if (qteCritiqueChanged) {
      changes.add('niveau de rupture modifié');
    }

    return changes.join(', ');
  }

  // Mise à jour du produit dans tous les magasins - exécuté en arrière-plan
  Future<void> _updateProductInStores({
    required ModelPorduitEcranDeLecranDeGestion modifiedProduct,
    required String oldProductName,
    required String oldCategory,
    required String oldUnit,
    required num oldQteCritique,
    required bool nameChanged,
    required bool categoryChanged,
    required bool unitChanged,
    required bool qteCritiqueChanged,
  }) async {
    print("🏬 Mise à jour du produit dans les magasins (arrière-plan)");

    try {
      // Récupérer tous les magasins
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      if (magasinsSnapshot.docs.isEmpty) {
        print("ℹ️ Aucun magasin trouvé pour la mise à jour");
        return;
      }

      // Préparer les données à mettre à jour dans les sous-collections des magasins
      final Map<String, dynamic> produitMagasinData = {
        'nomProduit': modifiedProduct.nomProduit,
        'categorie': modifiedProduct.categorieproduit.isNotEmpty
            ? modifiedProduct.categorieproduit.first.nomCategorie
            : 'Non catégorisé',
        'categorieId': modifiedProduct.categorieproduit.isNotEmpty
            ? modifiedProduct.categorieproduit.first.idCategorie
            : '',
        'unite': modifiedProduct.unites,
        // Ne pas modifier les autres champs comme qte, prixVente, prixAchat, etc.
      };

      // Liste pour collecter les opérations à effectuer
      List<Future> updateOperations = [];

      // Préparer toutes les opérations de mise à jour
      for (final magasinDoc in magasinsSnapshot.docs) {
        final String magasinId = magasinDoc.id;
        final magasinData = magasinDoc.data() as Map<String, dynamic>;
        final magasinNom = magasinData['nom'] ?? 'Magasin';

        // Vérifier si le produit existe dans ce magasin
        final docRef = FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(modifiedProduct.id);

        final doc = await docRef.get();

        if (doc.exists) {
          // Ajouter l'opération de mise à jour du produit
          updateOperations.add(docRef.update(produitMagasinData));

          // Ajouter l'opération de création de notification
          updateOperations.add(NotificationService().createProductNotification(
            storeId: magasinId,
            storeName: magasinNom,
            productName: modifiedProduct.nomProduit,
            action: 'update',
            additionalData: _buildNotificationData(
              oldProductName: oldProductName,
              newProductName: modifiedProduct.nomProduit,
              oldCategory: oldCategory,
              newCategory: modifiedProduct.categorieproduit.isNotEmpty
                  ? modifiedProduct.categorieproduit.first.nomCategorie
                  : '',
              oldUnit: oldUnit,
              newUnit: modifiedProduct.unites,
              oldQteCritique: double.parse(oldQteCritique.toStringAsFixed(1)),
              newQteCritique:
                  double.parse(modifiedProduct.qteCritique.toStringAsFixed(1)),
              productId: modifiedProduct.id!,
              nameChanged: nameChanged,
              categoryChanged: categoryChanged,
              unitChanged: unitChanged,
              qteCritiqueChanged: qteCritiqueChanged,
            ),
          ));
        }
      }

      // Ajouter la notification système
      updateOperations.add(NotificationService().createSystemNotification(
        title: 'Produit modifié',
        body: _buildGlobalNotificationBody(
          nameChanged: nameChanged,
          categoryChanged: categoryChanged,
          unitChanged: unitChanged,
          qteCritiqueChanged: qteCritiqueChanged,
          oldProductName: oldProductName,
          newProductName: modifiedProduct.nomProduit,
          numberOfStores: magasinsSnapshot.docs.length,
        ),
        type: 'product_modification',
        additionalData: _buildSystemNotificationData(
          oldProductName: oldProductName,
          newProductName: modifiedProduct.nomProduit,
          oldCategory: oldCategory,
          newCategory: modifiedProduct.categorieproduit.isNotEmpty
              ? modifiedProduct.categorieproduit.first.nomCategorie
              : '',
          oldUnit: oldUnit,
          newUnit: modifiedProduct.unites,
          oldQteCritique: double.parse(oldQteCritique.toStringAsFixed(1)),
          newQteCritique:
              double.parse(modifiedProduct.qteCritique.toStringAsFixed(1)),
          productId: modifiedProduct.id!,
          nameChanged: nameChanged,
          categoryChanged: categoryChanged,
          unitChanged: unitChanged,
          qteCritiqueChanged: qteCritiqueChanged,
          numberOfStores: magasinsSnapshot.docs.length,
        ),
      ));

      // Exécuter toutes les opérations en parallèle
      await Future.wait(updateOperations);

      print(
          '✅ Produit mis à jour dans les magasins avec succès (arrière-plan)');
    } catch (e) {
      print('❌ Erreur lors de la mise à jour en arrière-plan: $e');
      // Ne pas notifier l'utilisateur car c'est une tâche en arrière-plan
    }
  }

  // Construction des données pour la notification système
  Map<String, dynamic> _buildSystemNotificationData({
    required String oldProductName,
    required String newProductName,
    required String oldCategory,
    required String newCategory,
    required String oldUnit,
    required String newUnit,
    required num oldQteCritique,
    required num newQteCritique,
    required String productId,
    required bool nameChanged,
    required bool categoryChanged,
    required bool unitChanged,
    required bool qteCritiqueChanged,
    required int numberOfStores,
  }) {
    return {
      'productId': productId,
      'oldProductName': oldProductName,
      'newProductName': newProductName,
      'numberOfChanges': [
        nameChanged,
        categoryChanged,
        unitChanged,
        qteCritiqueChanged
      ].where((changed) => changed).length,
      'numberOfStores': numberOfStores,
      'modifiedAt': DateTime.now().toIso8601String(),
      'changes': {
        if (nameChanged)
          'name': {
            'from': oldProductName,
            'to': newProductName,
          },
        if (categoryChanged)
          'category': {
            'from': oldCategory,
            'to': newCategory,
          },
        if (unitChanged)
          'unit': {
            'from': oldUnit,
            'to': newUnit,
          },
        if (qteCritiqueChanged)
          'criticalQty': {
            'from': oldQteCritique,
            'to': newQteCritique,
          },
      },
    };
  }

// Fonction pour construire le corps de la notification globale
  String _buildGlobalNotificationBody({
    required bool nameChanged,
    required bool categoryChanged,
    required bool unitChanged,
    required bool qteCritiqueChanged,
    required String oldProductName,
    required String newProductName,
    required int numberOfStores,
  }) {
    List<String> changes = [];

    if (nameChanged) {
      changes.add('nom modifié');
    }
    if (categoryChanged) {
      changes.add('catégorie modifiée');
    }
    if (unitChanged) {
      changes.add('unité modifiée');
    }
    if (qteCritiqueChanged) {
      changes.add('niveau de rupture modifié');
    }

    String mainProductName = nameChanged ? newProductName : oldProductName;
    String changeSummary = changes.join(', ');

    return 'Le produit "$mainProductName" a été modifié ($changeSummary) dans $numberOfStores magasins';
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
                maxWidth: 350,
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
                    onPressed: () async {
                      if (controller.text.isNotEmpty) {
                        // Obtenir le nom de l'icône
                        final String iconName =
                            iconesData.getIconName(selectedIcon);

                        try {
                          // Afficher un indicateur de chargement
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Création de la catégorie en cours...'),
                              duration: Duration(seconds: 1),
                            ),
                          );

                          // Préparer les données de la catégorie
                          final Map<String, dynamic> categorieData = {
                            'nomCategorie': controller.text,
                            'iconName': iconName,
                            'date': Timestamp.now(),
                          };

                          // Ajouter la catégorie à Firebase
                          final String categorieId =
                              await _firebaseHelper.addDocument(
                            collectionPath: 'categories',
                            data: categorieData,
                          );

                          // Créer la nouvelle catégorie avec l'ID Firebase
                          newCategory = CategorieProduit(
                            idCategorie: categorieId,
                            nomCategorie: controller.text,
                            date: Timestamp.now(),
                            icon: selectedIcon,
                            iconName: iconName,
                          );

                          Navigator.pop(dialogContext, newCategory);
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Erreur lors de l\'ajout de la catégorie: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          Navigator.pop(dialogContext);
                        }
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

  // Widget pour ajouter une nouvelle unité
  Future<String?> _showAddUnitDialog(BuildContext context) async {
    final TextEditingController controller = TextEditingController();
    String? newUnit;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Ajouter une unité',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.7,
          constraints: const BoxConstraints(
            maxWidth: 350,
          ),
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Nom de l\'unité',
              prefixIcon: const Icon(Icons.straighten, color: AppColors.vert),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
                borderSide: const BorderSide(
                  color: Color(0xFFEEEEEE),
                  width: 1.0,
                ),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
              filled: true,
              fillColor: Colors.grey[50],
            ),
            autofocus: true,
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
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
                    newUnit = controller.text;
                    Navigator.pop(context, newUnit);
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
                  'AJOUTER',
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
      ),
    );

    return newUnit;
  }

  @override
  Widget build(BuildContext context) {
    // Pour les téléphones, nous utilisons un modal bottom sheet animé qui monte depuis le bas
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: MediaQuery.of(context).size.height *
              0.9, // 90% de la hauteur de l'écran
          child: Transform.translate(
            offset: Offset(
                0, MediaQuery.of(context).size.height * 0.9 * _animation.value),
            child: Material(
              elevation: 16,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Poignée de défilement en haut
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
          ),

          // En-tête avec titre et bouton de fermeture
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Modifier le produit ${widget.produit.nomProduit}',
                    style: const TextStyle(
                      color: AppColors.gris,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.gris),
                  onPressed: _isSubmitting ? null : _closePanel,
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Contenu du formulaire
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section pour l'image
                  Center(
                    child: SizedBox(
                      width: 150, // Légèrement plus petit pour téléphone
                      height: 150,
                      child: ImageForm(
                        initialImage: _selectedImage,
                        onImageSelected: (image) {
                          setState(() {
                            _selectedImage = image!.isNotEmpty ? image : null;
                            print(
                                "🖼️ Image sélectionnée mise à jour: ${_selectedImage != null ? (_selectedImage!.length > 50 ? '[Image longue]' : _selectedImage) : 'null'}");
                          });
                        },
                        label: 'Image produit',
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Nom du produit
                  ModelChampsAvecSuffixe(
                    controller: _produitNomController,
                    hint: 'Nom du produit',
                    prefixIcon: Icons.shopping_bag,
                    onTap: () {},
                  ),

                  const SizedBox(height: 16),

                  // Catégorie
                  ChampsOnSelect(
                    categories: widget.categories,
                    selectedCategory: _selectedCategoryObject,
                    onCategorySelected: (category) {
                      setState(() {
                        if (category is CategorieProduit) {
                          _selectedCategoryObject = category;
                          _selectedCategorie = category.nomCategorie;
                        } else {
                          _selectedCategoryObject = null;
                          _selectedCategorie = null;
                        }
                      });
                    },
                    onAddNewCategory: () async {
                      final newCategory = await showAddCategoryDialog(context);
                      if (newCategory != null && mounted) {
                        setState(() {
                          widget.categories.add(newCategory);
                          _selectedCategoryObject = newCategory;
                          _selectedCategorie = newCategory.nomCategorie;
                        });

                        // Afficher confirmation
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Catégorie ajoutée avec succès'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                    prefixIcon: Icons.category,
                    suffixIcon: Icons.add_circle_outline,
                    hint: 'Catégorie',
                  ),

                  const SizedBox(height: 16),

                  // Unité (sélection unique maintenant)
                  ChampsSelectionSinguliere(
                    availableUnits: widget.unites,
                    selectedUnit: _selectedUnite,
                    showSuffixIcon: false,
                    onUnitSelected: (unit) {
                      setState(() {
                        _selectedUnite = unit;
                      });
                    },
                    onAddNewUnit: () async {
                      final newUnit = await _showAddUnitDialog(context);
                      if (newUnit != null && !widget.unites.contains(newUnit)) {
                        setState(() {
                          widget.unites.add(newUnit);
                          _selectedUnite = newUnit;
                        });
                      }
                    },
                    prefixIcon: Icons.straighten,
                    suffixIcon: Icons.add_circle_outline,
                    hint: 'Unité',
                  ),

                  const SizedBox(height: 16),

                  // Niveau de rupture
                  ModelChampsAvecSuffixe(
                    controller: _qteCritiqueController,
                    hint: 'Niveau de rupture',
                    prefixIcon: Icons.warning,
                    keyboardType: TextInputType.number,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),

          // Boutons d'action en bas
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  spreadRadius: 1,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting ? null : _closePanel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.gris),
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
                Expanded(
                  // Utilisation du SafeActionButton pour le bouton de modification
                  child: SafeActionButtons.custom(
                    text: 'MODIFIER',
                    onPressed: _saveModifications,
                    color: AppColors.vert,
                    processingText: 'Modification en cours...',
                    icon: Icons.save,
                    height: 34,
                    borderRadius: 8,
                    onError: (error) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text('Erreur lors de la modification: $error'),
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
          ),
        ],
      ),
    );
  }
}
