import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selection_icone.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';


class ModifierCategorieYedie extends StatefulWidget {
  final CategorieProduitYedie categorie;
  final Function(CategorieProduitYedie) onModified;
  final VoidCallback onClose;

  const ModifierCategorieYedie({
    super.key,
    required this.categorie,
    required this.onModified,
    required this.onClose,
  });

  @override
  State<ModifierCategorieYedie> createState() => _ModifierCategorieYedieState();
}

class _ModifierCategorieYedieState extends State<ModifierCategorieYedie>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // ===== VARIABLES D'ÉTAT =====
  IconData _selectedIcon = Icons.category;
  String? _couleurSelectionnee;
  bool _isModifying = false;
  String _progressMessage = '';
  double _progressValue = 0.0;

  // ===== COULEURS DISPONIBLES =====
  final List<Map<String, dynamic>> _couleursDisponibles = [
    {'nom': 'Vert', 'couleur': Colors.green, 'hex': '#4CAF50'},
    {'nom': 'Bleu', 'couleur': Colors.blue, 'hex': '#2196F3'},
    {'nom': 'Rouge', 'couleur': Colors.red, 'hex': '#F44336'},
    {'nom': 'Orange', 'couleur': Colors.orange, 'hex': '#FF9800'},
    {'nom': 'Violet', 'couleur': Colors.purple, 'hex': '#9C27B0'},
    {'nom': 'Rose', 'couleur': Colors.pink, 'hex': '#E91E63'},
    {'nom': 'Indigo', 'couleur': Colors.indigo, 'hex': '#3F51B5'},
    {'nom': 'Teal', 'couleur': Colors.teal, 'hex': '#009688'},
  ];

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

    // Initialiser les contrôleurs avec les données de la catégorie
    _initialiserFormulaire();
  }

  void _initialiserFormulaire() {
    _nomController.text = widget.categorie.nomCategorie;
    _descriptionController.text = widget.categorie.description ?? '';
    _selectedIcon = widget.categorie.icon ?? Icons.category;
    _couleurSelectionnee = widget.categorie.couleurHex;
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nomController.dispose();
    _descriptionController.dispose();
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
      _showErrorMessage('Veuillez entrer un nom de catégorie');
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
  } // ===== MODIFICATION =====

  Future<void> _saveModifications() async {
    if (!_validateForm()) return;

    setState(() {
      _isModifying = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      print("🔄 Début de la modification de la catégorie");

      // Capturer les anciennes valeurs pour la notification
      final oldCategoryName = widget.categorie.nomCategorie;
      final oldDescription = widget.categorie.description ?? '';
      final oldIconName = widget.categorie.iconName;
      final oldColor = widget.categorie.couleurHex;

      // Déterminer les changements
      bool nameChanged = oldCategoryName != _nomController.text.trim();
      bool descriptionChanged =
          oldDescription != _descriptionController.text.trim();
      bool iconChanged = oldIconName != _iconesData.getIconName(_selectedIcon);
      bool colorChanged = oldColor != _couleurSelectionnee;

      // Progression
      _updateProgress('Préparation des données...', 0.2);

      final String iconName = _iconesData.getIconName(_selectedIcon);

      final Map<String, dynamic> categorieData = {
        'nomCategorie': _nomController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'iconName': iconName,
        'couleurHex': _couleurSelectionnee,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      _updateProgress('Modification...', 0.6);

      // Mettre à jour la catégorie principale
      await _firebaseHelper.updateDocument(
        collectionPath: 'categories_yedie',
        documentId: widget.categorie.idCategorie,
        data: categorieData,
        merge: true,
      );

      // Créer la catégorie modifiée
      // Créer la catégorie modifiée
      final modifiedCategory = CategorieProduitYedie(
        idCategorie: widget.categorie.idCategorie,
        nomCategorie: _nomController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dateCreation: widget.categorie.dateCreation,
        icon: _selectedIcon,
        iconName: iconName,
        couleurHex: _couleurSelectionnee,
        isActif: widget.categorie.isActif,
        creePar: widget.categorie.creePar,
        nombreProduits: widget.categorie.nombreProduits,
      );

      _updateProgress('Finalisation...', 1.0);

      // Appeler le callback de modification pour mettre à jour l'UI immédiatement
      widget.onModified(modifiedCategory);

      _showSuccessMessage('Catégorie modifiée avec succès');

      // Fermer le panneau
      _closePanel();

      // Lancer les mises à jour en arrière-plan
      _updateCategoryInProducts(
        modifiedCategory: modifiedCategory,
        oldCategoryName: oldCategoryName,
        nameChanged: nameChanged,
        descriptionChanged: descriptionChanged,
        iconChanged: iconChanged,
        colorChanged: colorChanged,
      );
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

  // Mise à jour de la catégorie dans les produits - exécuté en arrière-plan
  Future<void> _updateCategoryInProducts({
    required CategorieProduitYedie modifiedCategory,
    required String oldCategoryName,
    required bool nameChanged,
    required bool descriptionChanged,
    required bool iconChanged,
    required bool colorChanged,
  }) async {
    print("📦 Mise à jour de la catégorie dans les produits (arrière-plan)");

    try {
      // Récupérer tous les produits qui utilisent cette catégorie
      final QuerySnapshot produitsSnapshot = await FirebaseFirestore.instance
          .collection('produitsYedie')
          .where('categorieId', isEqualTo: modifiedCategory.idCategorie)
          .get();

      if (produitsSnapshot.docs.isEmpty) {
        print("ℹ️ Aucun produit trouvé pour cette catégorie");
        return;
      }

      // Préparer les données à mettre à jour dans les produits
      final Map<String, dynamic> categorieDataForProducts = {
        'categorieNom': modifiedCategory.nomCategorie,
        'categorieIconName': modifiedCategory.iconName,
        'categorieCouleur': modifiedCategory.couleurHex,
      };

      // Liste pour collecter les opérations à effectuer
      List<Future> updateOperations = [];

      // Mettre à jour chaque produit
      for (final produitDoc in produitsSnapshot.docs) {
        updateOperations
            .add(produitDoc.reference.update(categorieDataForProducts));
      }

      // Ajouter la notification système
      updateOperations.add(NotificationService().createSystemNotification(
        title: 'Catégorie modifiée',
        body: _buildGlobalNotificationBody(
          nameChanged: nameChanged,
          iconChanged: iconChanged,
          colorChanged: colorChanged,
          oldCategoryName: oldCategoryName,
          newCategoryName: modifiedCategory.nomCategorie,
          numberOfProducts: produitsSnapshot.docs.length,
        ),
        type: 'category_modification',
        additionalData: _buildSystemNotificationData(
          oldCategoryName: oldCategoryName,
          newCategoryName: modifiedCategory.nomCategorie,
          categoryId: modifiedCategory.idCategorie,
          nameChanged: nameChanged,
          descriptionChanged: descriptionChanged,
          iconChanged: iconChanged,
          colorChanged: colorChanged,
          numberOfProducts: produitsSnapshot.docs.length,
        ),
      ));

      // Exécuter toutes les opérations en parallèle
      await Future.wait(updateOperations);

      print(
          '✅ Catégorie mise à jour dans les produits avec succès (arrière-plan)');
    } catch (e) {
      print('❌ Erreur lors de la mise à jour en arrière-plan: $e');
    }
  } // Construction des données pour la notification système

  Map<String, dynamic> _buildSystemNotificationData({
    required String oldCategoryName,
    required String newCategoryName,
    required String categoryId,
    required bool nameChanged,
    required bool descriptionChanged,
    required bool iconChanged,
    required bool colorChanged,
    required int numberOfProducts,
  }) {
    return {
      'categoryId': categoryId,
      'oldCategoryName': oldCategoryName,
      'newCategoryName': newCategoryName,
      'numberOfChanges': [
        nameChanged,
        descriptionChanged,
        iconChanged,
        colorChanged
      ].where((changed) => changed).length,
      'numberOfProducts': numberOfProducts,
      'modifiedAt': DateTime.now().toIso8601String(),
      'changes': {
        if (nameChanged)
          'name': {
            'from': oldCategoryName,
            'to': newCategoryName,
          },
        if (iconChanged) 'icon': 'modified',
        if (colorChanged) 'color': 'modified',
        if (descriptionChanged) 'description': 'modified',
      },
    };
  }

  // Fonction pour construire le corps de la notification globale
  String _buildGlobalNotificationBody({
    required bool nameChanged,
    required bool iconChanged,
    required bool colorChanged,
    required String oldCategoryName,
    required String newCategoryName,
    required int numberOfProducts,
  }) {
    List<String> changes = [];

    if (nameChanged) {
      changes.add('nom modifié');
    }
    if (iconChanged) {
      changes.add('icône modifiée');
    }
    if (colorChanged) {
      changes.add('couleur modifiée');
    }

    String mainCategoryName = nameChanged ? newCategoryName : oldCategoryName;
    String changeSummary =
        changes.isNotEmpty ? changes.join(', ') : 'propriétés modifiées';

    return 'La catégorie "$mainCategoryName" a été modifiée ($changeSummary) et affecte $numberOfProducts produits';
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
            AppColors.vert,
            AppColors.vert.withOpacity(0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.vert.withOpacity(0.3),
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
                  _isModifying ? Icons.hourglass_empty : Icons.edit,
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
                      _isModifying ? 'MODIFICATION...' : 'MODIFIER CATÉGORIE',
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
                          : 'Modification de ${widget.categorie.nomCategorie}',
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
  } // ===== BOUTONS D'ACTION =====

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
                        fontWeight: FontWeight.w500),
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
                        offset: const Offset(0, 4))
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
                        Text('ANNULER',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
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
                            AppColors.vert,
                            AppColors.vert.withOpacity(0.8)
                          ],
                        ),
                  color: _isModifying ? Colors.grey.shade400 : null,
                  boxShadow: _isModifying
                      ? null
                      : [
                          BoxShadow(
                              color: AppColors.vert.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4))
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
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white))),
                          const SizedBox(width: 12),
                        ] else ...[
                          const Icon(Icons.update,
                              color: Colors.white, size: 24),
                          const SizedBox(width: 12),
                        ],
                        Text(_isModifying ? 'MODIFICATION...' : 'MODIFIER',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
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

  Widget _buildSection(
      {required String title,
      required IconData icon,
      required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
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
                  topLeft: Radius.circular(12), topRight: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: AppColors.vert.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, color: AppColors.vert, size: 20),
                ),
                const SizedBox(width: 12),
                Text(title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87)),
              ],
            ),
          ),
          Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children)),
        ],
      ),
    );
  }

  Widget _buildSelectionCouleur() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Couleur de la catégorie (optionnel)',
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _couleursDisponibles.map((couleurData) {
            final bool isSelected = _couleurSelectionnee == couleurData['hex'];
            return GestureDetector(
              onTap: () => setState(() => _couleurSelectionnee =
                  isSelected ? null : couleurData['hex']),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: couleurData['couleur'],
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: isSelected ? Colors.black87 : Colors.grey.shade300,
                      width: isSelected ? 3 : 2),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                              color: couleurData['couleur'].withOpacity(0.4),
                              blurRadius: 8,
                              spreadRadius: 2)
                        ]
                      : null,
                ),
                child: isSelected
                    ? const Icon(Icons.check, color: Colors.white, size: 24)
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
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
          width: MediaQuery.of(context).size.width * 0.5,
          child: Transform.translate(
            offset: Offset(
                MediaQuery.of(context).size.width * 0.5 * _animation.value, 0),
            child: Material(
              elevation: 16,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.grey.shade50, Colors.white]),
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
                                    hint: 'Nom de la catégorie',
                                    prefixIcon: Icons.category,
                                    onTap: () {}),
                                const SizedBox(height: 20),
                                ModelChampsAvecSuffixe(
                                    controller: _descriptionController,
                                    hint: 'Description (optionnel)',
                                    prefixIcon: Icons.description,
                                    onTap: () {},
                                    maxLines: 3),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildSection(
                              title: 'Apparence et style',
                              icon: Icons.palette,
                              children: [
                                ModelSelectionIcone(
                                    selectedIcon: _selectedIcon,
                                    onIconSelected: (icone) =>
                                        setState(() => _selectedIcon = icone),
                                    availableIcons:
                                        _iconesData.getAllIconsData()),
                                const SizedBox(height: 24),
                                _buildSelectionCouleur(),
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
