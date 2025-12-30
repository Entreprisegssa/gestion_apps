import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selection_icone.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';

class AjouterCategorieYedieBottomSheet extends StatefulWidget {
  final Function? onCategorySaved;
  final CategorieProduitYedie? categorieAModifier;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;

  const AjouterCategorieYedieBottomSheet({
    super.key,
    this.onCategorySaved,
    this.categorieAModifier,
    this.onSheetOpen,
    this.onSheetClose,
  });

  @override
  State<AjouterCategorieYedieBottomSheet> createState() =>
      _AjouterCategorieYedieBottomSheetState();
}

class _AjouterCategorieYedieBottomSheetState
    extends State<AjouterCategorieYedieBottomSheet> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // ===== VARIABLES D'ÉTAT =====
  IconData _selectedIcon = Icons.category;
  String? _couleurSelectionnee;
  bool _isSubmitting = false;
  bool _estModeModification = false;

  // ===== COULEURS DISPONIBLES =====
  final List<Map<String, dynamic>> _couleursDisponibles = [
    {'nom': 'Vert', 'couleur': Colors.green, 'hex': '#4CAF50'},
    {'nom': 'Bleu', 'couleur': Colors.blue, 'hex': '#2196F3'},
    {'nom': 'Rouge', 'couleur': Colors.red, 'hex': '#F44336'},
    {'nom': 'Orange', 'couleur': Colors.orange, 'hex': '#FF9800'},
    {'nom': 'Violet', 'couleur': Colors.purple, 'hex': '#9C27B0'},
    {'nom': 'Rose', 'couleur': Colors.pink, 'hex': '#E91E63'},
  ];

  @override
  void initState() {
    super.initState();
    print('🔘 BottomSheet catégorie - initState()');
    _initialiserFormulaire();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
  }

  void _initialiserFormulaire() {
    if (widget.categorieAModifier != null) {
      print(
          '🔘 Mode modification pour: ${widget.categorieAModifier!.nomCategorie}');
      _estModeModification = true;
      _nomController.text = widget.categorieAModifier!.nomCategorie;
      _descriptionController.text =
          widget.categorieAModifier!.description ?? '';
      _selectedIcon = widget.categorieAModifier!.icon ?? Icons.category;
      _couleurSelectionnee = widget.categorieAModifier!.couleurHex;
    } else {
      print('🔘 Mode création');
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _descriptionController.dispose();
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
      _showErrorMessage('Veuillez entrer un nom de catégorie');
      return false;
    }
    return true;
  }

  // ===== SAUVEGARDE =====
  Future<void> _saveCategorie() async {
    print('🔘 Début de la sauvegarde...');

    if (!_validateForm()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final String iconName = _iconesData.getIconName(_selectedIcon);

      final Map<String, dynamic> categorieData = {
        'nomCategorie': _nomController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'iconName': iconName,
        'couleurHex': _couleurSelectionnee,
        'isActif': true,
        'dateCreation': Timestamp.now(),
        'nombreProduits': 0,
      };

      print('🔘 Données à sauvegarder: $categorieData');

      if (_estModeModification) {
        print('🔘 Mise à jour de la catégorie...');
        await _firebaseHelper.updateDocument(
          collectionPath: 'categories_yedie',
          documentId: widget.categorieAModifier!.idCategorie,
          data: categorieData,
          merge: true,
        );
        print('✅ Catégorie mise à jour avec succès');
      } else {
        print('🔘 Création de la catégorie...');
        await _firebaseHelper.addDocument(
          collectionPath: 'categories_yedie',
          data: categorieData,
        );
        print('✅ Catégorie créée avec succès');
      }

      if (widget.onCategorySaved != null) {
        widget.onCategorySaved!();
      }

      _showSuccessMessage(_estModeModification
          ? 'Catégorie modifiée avec succès'
          : 'Catégorie créée avec succès');

      // Auto-fermeture après succès
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerBottomSheet();
        }
      });
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde: $e');
      _showErrorMessage('Erreur: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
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
          duration: const Duration(seconds: 3),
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
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(message, style: const TextStyle(fontSize: 14))),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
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
                  AppColors.vert.withOpacity(0.08),
                  AppColors.vert.withOpacity(0.12),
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
                    color: AppColors.vert.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 20),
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

  // ===== SÉLECTION COULEUR MOBILE =====
  Widget _buildMobileSelectionCouleur() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choisissez une couleur (optionnel)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _couleursDisponibles.map((couleurData) {
            final bool isSelected = _couleurSelectionnee == couleurData['hex'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  _couleurSelectionnee = isSelected ? null : couleurData['hex'];
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: couleurData['couleur'],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.black87 : Colors.grey.shade300,
                    width: isSelected ? 3 : 2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: couleurData['couleur'].withOpacity(0.4),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 22,
                      )
                    : null,
              ),
            );
          }).toList(),
        ),
        if (_couleurSelectionnee != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.vert.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.vert.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: _couleursDisponibles.firstWhere(
                        (c) => c['hex'] == _couleurSelectionnee)['couleur'],
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_couleursDisponibles.firstWhere((c) => c['hex'] == _couleurSelectionnee)['nom']} sélectionné',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _couleurSelectionnee = null;
                    });
                  },
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    print('🔘 BottomSheet catégorie - build()');

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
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
                    AppColors.vert.withOpacity(0.1),
                    AppColors.vert.withOpacity(0.05),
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
                      color: AppColors.vert,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.vert.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      _estModeModification
                          ? Icons.edit_outlined
                          : Icons.add_circle_outline,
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
                          _estModeModification
                              ? 'Modifier catégorie'
                              : 'Nouvelle catégorie',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Interface mobile optimisée',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting ? null : _fermerBottomSheet,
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
                      // ===== INFORMATIONS GÉNÉRALES =====
                      _buildMobileSection(
                        title: 'Informations générales',
                        icon: Icons.info_outline,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _nomController,
                            hint: 'Nom de la catégorie',
                            prefixIcon: Icons.category,
                            onTap: () {},
                          ),
                          const SizedBox(height: 16),
                          ModelChampsAvecSuffixe(
                            controller: _descriptionController,
                            hint: 'Description (optionnel)',
                            prefixIcon: Icons.description,
                            onTap: () {},
                            maxLines: 3,
                          ),
                        ],
                      ),

                      // ===== SÉLECTION D'ICÔNE =====
                      _buildMobileSection(
                        title: 'Icône de la catégorie',
                        icon: Icons.palette_outlined,
                        children: [
                          ModelSelectionIcone(
                            selectedIcon: _selectedIcon,
                            onIconSelected: (icone) {
                              setState(() {
                                _selectedIcon = icone;
                              });
                            },
                            availableIcons: _iconesData.getAllIconsData(),
                          ),
                        ],
                      ),

                      // ===== SÉLECTION DE COULEUR =====
                      _buildMobileSection(
                        title: 'Couleur de la catégorie',
                        icon: Icons.color_lens_outlined,
                        children: [
                          _buildMobileSelectionCouleur(),
                        ],
                      ),

                      const SizedBox(height: 20),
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
                          color: _isSubmitting
                              ? Colors.grey.shade300
                              : Colors.grey.shade400,
                          width: 1.5,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _isSubmitting ? null : _fermerBottomSheet,
                          child: Center(
                            child: Text(
                              'ANNULER',
                              style: TextStyle(
                                color: _isSubmitting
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
                        gradient: _isSubmitting
                            ? null
                            : LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.vert,
                                  AppColors.vert.withOpacity(0.8),
                                ],
                              ),
                        color: _isSubmitting ? Colors.grey.shade400 : null,
                        boxShadow: _isSubmitting
                            ? null
                            : [
                                BoxShadow(
                                  color: AppColors.vert.withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _isSubmitting ? null : _saveCategorie,
                          child: Center(
                            child: _isSubmitting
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
                                            : Icons.add_circle,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _estModeModification
                                            ? 'MODIFIER'
                                            : 'CRÉER',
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
    Function? onCategorySaved,
    CategorieProduitYedie? categorieAModifier,
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    print('🔘 AjouterCategorieYedieBottomSheetSimple.show() appelée');

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        print('🔘 Builder du BottomSheet appelé');
        return AjouterCategorieYedieBottomSheet(
          onCategorySaved: onCategorySaved,
          categorieAModifier: categorieAModifier,
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
        );
      },
    );
  }
}
