import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selection_icone.dart';
import 'package:gestion_apps/variable/couleur.dart';


class AjouterCategoriePhone extends StatefulWidget {
  final CategorieProduit? categorieToEdit;
  final bool isEditMode;

  const AjouterCategoriePhone({
    Key? key,
    this.categorieToEdit,
    this.isEditMode = false,
  }) : super(key: key);

  @override
  State<AjouterCategoriePhone> createState() => _AjouterCategoriePhoneState();
}

class _AjouterCategoriePhoneState extends State<AjouterCategoriePhone> {
  final TextEditingController _categorieNomController = TextEditingController();
  final DonneesProduitEcranDeGestionEtCategoriproduit _appData =
      DonneesProduitEcranDeGestionEtCategoriproduit();
  final IconesProduitsForestiersPulverisation _iconsData =
      IconesProduitsForestiersPulverisation();
  final FirebaseHelper _firebaseHelper =
      FirebaseHelper(); // Add Firebase helper

  // Constante pour le chemin de la collection Firebase
  static const String _categoriesCollectionPath = 'categories';

  IconData _selectedIcon = Icons.category;
  bool _isSaving = false; // Add a loading state

  @override
  void initState() {
    super.initState();

    // Si nous sommes en mode édition, initialiser les champs avec les valeurs existantes
    if (widget.isEditMode && widget.categorieToEdit != null) {
      _categorieNomController.text = widget.categorieToEdit!.nomCategorie;
      _selectedIcon = widget.categorieToEdit!.icon ?? Icons.category;
    }
  }

  @override
  void dispose() {
    _categorieNomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.blanc,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec indicateur de drag et titre
          Container(
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
            decoration: const BoxDecoration(
              color: AppColors.vert,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // Indicateur de drag pour le bottom sheet
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Text(
                      widget.isEditMode
                          ? 'MODIFIER LA CATÉGORIE'
                          : 'AJOUTER UNE CATÉGORIE',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Contenu principal scrollable (important pour les petits écrans)
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Champ nom de catégorie
                  const Text(
                    'Nom de la catégorie',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.gris,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ModelChampsAvecSuffixe(
                    controller: _categorieNomController,
                    hint: 'Entrez le nom de la catégorie',
                    prefixIcon: Icons.category,
                    onTap: () {},
                  ),

                  const SizedBox(height: 20),

                  // Sélection d'icône
                  const Text(
                    'Choisir une icône',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.gris,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Wrapper pour limiter la hauteur sur les petits écrans
                  SizedBox(
                    height: 180, // Hauteur fixe pour le sélecteur d'icônes
                    child: ModelSelectionIcone(
                      selectedIcon: _selectedIcon,
                      onIconSelected: (icon) {
                        setState(() {
                          _selectedIcon = icon;
                        });
                      },
                      availableIcons: _iconsData.getAllIconsData(),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          // Pied de page avec les boutons
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  offset: const Offset(0, -2),
                  blurRadius: 5,
                ),
              ],
            ),
            child: Row(
              children: [
                // Bouton Annuler
                Expanded(
                  child: TextButton(
                    onPressed: _isSaving
                        ? null
                        : () {
                            Navigator.pop(context);
                          },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.grey.shade200,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'ANNULER',
                      style: TextStyle(
                        color: AppColors.gris,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Bouton Enregistrer ou Modifier
                Expanded(
                    child: // Bouton Enregistrer ou Modifier avec indicateur de chargement
                        SafeActionButtons.custom(
                  text: widget.isEditMode ? 'MODIFIER' : 'ENREGISTRER',
                  onPressed: _isSaving ? () async {} : _saveCategorie,
                  color: AppColors.orange,
                  processingText: 'En cours...',
                  icon: Icons.save,
                  height: 36,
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
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Enregistrer ou modifier une catégorie avec Firebase
  Future<void> _saveCategorie() async {
    // Vérifier que le nom n'est pas vide
    if (_categorieNomController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez entrer un nom de catégorie'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Obtenir le nom de l'icône
      final String iconName = _iconsData.getIconName(_selectedIcon);

      // Préparer les données à enregistrer
      final Map<String, dynamic> categorieData = {
        'nomCategorie': _categorieNomController.text,
        'iconName': iconName,
        'isActif': true,
      };

      if (widget.isEditMode && widget.categorieToEdit != null) {
        // Mode édition - Mettre à jour une catégorie existante dans Firebase
        categorieData['date'] =
            widget.categorieToEdit!.date; // Conserver la date originale

        // 1. Mise à jour dans la collection 'categories'
        await _firebaseHelper.updateDocument(
          collectionPath: _categoriesCollectionPath,
          documentId: widget.categorieToEdit!.idCategorie,
          data: categorieData,
          merge: true,
        );

        // 2. Mise à jour dans la collection 'produits'
        final QuerySnapshot produitsSnapshot = await FirebaseFirestore.instance
            .collection('produits')
            .where('categorieId',
                isEqualTo: widget.categorieToEdit!.idCategorie)
            .get();

        for (final produitDoc in produitsSnapshot.docs) {
          await FirebaseFirestore.instance
              .collection('produits')
              .doc(produitDoc.id)
              .update({
            'categorieNom': _categorieNomController.text,
            'iconName': iconName,
          });
        }

        // 3. Mise à jour dans les sous-collections 'produits' de chaque 'magasin'
        final QuerySnapshot magasinsSnapshot =
            await FirebaseFirestore.instance.collection('magasins').get();

        for (final magasinDoc in magasinsSnapshot.docs) {
          final String magasinId = magasinDoc.id;

          // Récupérer tous les produits de ce magasin qui utilisent cette catégorie
          final QuerySnapshot produitsMagasinSnapshot = await FirebaseFirestore
              .instance
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .where('categorieId',
                  isEqualTo: widget.categorieToEdit!.idCategorie)
              .get();

          // Mettre à jour chaque produit
          for (final produitMagasinDoc in produitsMagasinSnapshot.docs) {
            await FirebaseFirestore.instance
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(produitMagasinDoc.id)
                .update({
              'categorie': _categorieNomController.text,
            });
          }
        }

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Catégorie modifiée avec succès dans tous les produits et magasins'),
              backgroundColor: Colors.green,
            ),
          );

          Navigator.pop(context, true);
        }
      } else {
        // Mode création - Ajouter une nouvelle catégorie à Firebase
        categorieData['date'] = Timestamp.now(); // Nouvelle date pour création

        final String documentId = await _firebaseHelper.addDocument(
          collectionPath: _categoriesCollectionPath,
          data: categorieData,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Catégorie enregistrée avec succès'),
              backgroundColor: Colors.green,
            ),
          );

          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      // Gérer l'erreur
      if (context.mounted) {
        setState(() {
          _isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'opération: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (context.mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
}
