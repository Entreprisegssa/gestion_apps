import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selection_icone.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';

class AjouterCategorieYedieOrdi extends StatefulWidget {
  final Function? onCategorySaved;
  final CategorieProduitYedie? categorieAModifier; // Pour la modification

  const AjouterCategorieYedieOrdi({
    super.key,
    this.onCategorySaved,
    this.categorieAModifier,
  });

  @override
  State<AjouterCategorieYedieOrdi> createState() =>
      _AjouterCategorieYedieOrdiState();
}

class _AjouterCategorieYedieOrdiState extends State<AjouterCategorieYedieOrdi> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // ===== VARIABLES D'ÉTAT =====
  IconData _selectedIcon = Icons.category;
  String? _couleurSelectionnee;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
  bool _estModeModification = false;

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
    _initialiserFormulaire();
  }

  void _initialiserFormulaire() {
    if (widget.categorieAModifier != null) {
      _estModeModification = true;
      _nomController.text = widget.categorieAModifier!.nomCategorie;
      _descriptionController.text =
          widget.categorieAModifier!.description ?? '';
      _selectedIcon = widget.categorieAModifier!.icon ?? Icons.category;
      _couleurSelectionnee = widget.categorieAModifier!.couleurHex;
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ===== VALIDATION =====
  bool _validateForm() {
    if (_nomController.text.trim().isEmpty) {
      _showErrorMessage('Veuillez entrer un nom de catégorie');
      return false;
    }
    return true;
  }

  // ===== CRÉATION/MODIFICATION =====
  Future<void> _saveCategorie() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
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
        'isActif': true,
        'dateCreation': Timestamp.now(),
        'nombreProduits': 0,
      };

      _updateProgress(
          _estModeModification ? 'Modification...' : 'Création...', 0.6);

      if (_estModeModification) {
        // Modifier la catégorie existante
        await _firebaseHelper.updateDocument(
          collectionPath: 'categories_yedie',
          documentId: widget.categorieAModifier!.idCategorie,
          data: categorieData,
          merge: true,
        );
      } else {
        // Créer une nouvelle catégorie
        await _firebaseHelper.addDocument(
          collectionPath: 'categories_yedie',
          data: categorieData,
        );
      }

      _updateProgress('Finalisation...', 1.0);

      // Réinitialiser le formulaire si création
      if (!_estModeModification) {
        _resetForm();
      }

      // Callback
      if (widget.onCategorySaved != null) {
        widget.onCategorySaved!();
      }

      _showSuccessMessage(_estModeModification
          ? 'Catégorie modifiée avec succès'
          : 'Catégorie créée avec succès');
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
    setState(() {
      _selectedIcon = Icons.category;
      _couleurSelectionnee = null;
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
            AppColors.vert,
            AppColors.vert.withOpacity(0.8),
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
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
                  _isCreating
                      ? Icons.hourglass_empty
                      : _estModeModification
                          ? Icons.edit
                          : Icons.add_circle,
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
                              ? 'MODIFIER CATÉGORIE'
                              : 'CRÉER CATÉGORIE YEDIE'),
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
                          : 'Gestion des catégories de produits Yedie',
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
        // Message d'aide si en cours de création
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

        // Bouton principal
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
                      AppColors.vert,
                      AppColors.vert.withOpacity(0.8),
                    ],
                  ),
            color: _isCreating ? Colors.grey.shade400 : null,
            boxShadow: _isCreating
                ? null
                : [
                    BoxShadow(
                      color: AppColors.vert.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _isCreating ? null : _saveCategorie,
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
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ] else ...[
                      Icon(
                        _estModeModification ? Icons.update : Icons.add_circle,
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
                              ? 'MODIFIER CATÉGORIE'
                              : 'CRÉER CATÉGORIE'),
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
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 20),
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

  Widget _buildSelectionCouleur() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Couleur de la catégorie (optionnel)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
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
                width: 50,
                height: 50,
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
                      : null,
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 24,
                      )
                    : null,
              ),
            );
          }).toList(),
        ),
        if (_couleurSelectionnee != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _couleursDisponibles.firstWhere(
                        (c) => c['hex'] == _couleurSelectionnee)['couleur'],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Couleur sélectionnée: ${_couleursDisponibles.firstWhere((c) => c['hex'] == _couleurSelectionnee)['nom']}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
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
          // ===== HEADER FIXE EN HAUT =====
          _buildFixedHeader(),

          // ===== ZONE SCROLLABLE AVEC TOUT LE CONTENU =====
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section informations générales
                  _buildSection(
                    title: 'Informations générales',
                    icon: Icons.info_outline,
                    children: [
                      // Nom de la catégorie
                      ModelChampsAvecSuffixe(
                        controller: _nomController,
                        hint: 'Nom de la catégorie (ex: Électronique, Alimentation...)',
                        prefixIcon: Icons.category,
                        onTap: () {},
                      ),

                      const SizedBox(height: 20),

                      // Description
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

                  // Section apparence
                  _buildSection(
                    title: 'Apparence et style',
                    icon: Icons.palette,
                    children: [
                      // Sélection d'icône
                      ModelSelectionIcone(
                        selectedIcon: _selectedIcon,
                        onIconSelected: (icone) {
                          setState(() {
                            _selectedIcon = icone;
                          });
                        },
                        availableIcons: _iconesData.getAllIconsData(),
                      ),

                      const SizedBox(height: 24),

                      // Sélection de couleur
                      _buildSelectionCouleur(),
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