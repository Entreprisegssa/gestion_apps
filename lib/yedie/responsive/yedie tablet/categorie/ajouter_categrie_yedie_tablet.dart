import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selection_icone.dart';
import 'package:gestion_apps/variable/couleur.dart';

import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';

class AjouterCategorieYedieTablet extends StatefulWidget {
  final Function? onCategorySaved;
  final CategorieProduitYedie? categorieAModifier;
  final VoidCallback? onScreenOpen; // Callback pour l'ouverture d'écran
  final VoidCallback? onScreenClose; // Callback pour la fermeture d'écran

  const AjouterCategorieYedieTablet({
    super.key,
    this.onCategorySaved,
    this.categorieAModifier,
    this.onScreenOpen,
    this.onScreenClose,
  });

  @override
  State<AjouterCategorieYedieTablet> createState() => _AjouterCategorieYedieTabletState();
}

class _AjouterCategorieYedieTabletState extends State<AjouterCategorieYedieTablet>
    with SingleTickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  
  // Animation pour tablet
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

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
    {'nom': 'Amber', 'couleur': Colors.amber, 'hex': '#FFC107'},
    {'nom': 'Deep Orange', 'couleur': Colors.deepOrange, 'hex': '#FF5722'},
  ];

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
    _initialiserFormulaire();
    
    // Déclencher le callback d'ouverture d'écran
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onScreenOpen != null) {
        widget.onScreenOpen!();
      }
    });
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _animationController.forward();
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
    _animationController.dispose();
    _nomController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ===== FERMETURE AVEC CALLBACK =====
  void _fermerEcran() {
    _animationController.reverse().then((_) {
      if (widget.onScreenClose != null) {
        widget.onScreenClose!();
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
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

  // ===== CRÉATION/MODIFICATION =====
  Future<void> _saveCategorie() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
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
        await _firebaseHelper.updateDocument(
          collectionPath: 'categories_yedie',
          documentId: widget.categorieAModifier!.idCategorie,
          data: categorieData,
          merge: true,
        );
      } else {
        await _firebaseHelper.addDocument(
          collectionPath: 'categories_yedie',
          data: categorieData,
        );
      }

      _updateProgress('Finalisation...', 1.0);

      if (!_estModeModification) {
        _resetForm();
      }

      if (widget.onCategorySaved != null) {
        widget.onCategorySaved!();
      }

      _showSuccessMessage(_estModeModification
          ? 'Catégorie modifiée avec succès'
          : 'Catégorie créée avec succès');

      // Auto-fermeture après succès pour tablet
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerEcran(); // Fermer pour création ET modification
        }
      });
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

  // ===== MESSAGES OPTIMISÉS POUR TABLET =====
  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        ),
      );
    }
  }

  // ===== HEADER ADAPTÉ POUR TABLET =====
  Widget _buildTabletHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.vert,
            AppColors.vert.withOpacity(0.85),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.vert.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icône et titre
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _isCreating
                  ? Icons.hourglass_empty
                  : _estModeModification
                      ? Icons.edit_outlined
                      : Icons.add_circle_outline,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          
          // Titre et description
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isCreating
                      ? (_estModeModification ? 'MODIFICATION...' : 'CRÉATION...')
                      : (_estModeModification ? 'MODIFIER CATÉGORIE' : 'CRÉER CATÉGORIE YEDIE'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isCreating
                      ? _progressMessage
                      : 'Gestion optimisée pour tablette - Interface étendue',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          
          // Bouton fermer
          Container(
            margin: const EdgeInsets.only(left: 16),
            child: IconButton(
              onPressed: _isCreating ? null : _fermerEcran,
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              tooltip: 'Fermer',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== SECTION AVEC DESIGN AMÉLIORÉ =====
  Widget _buildTabletSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.grey.shade50,
                  Colors.grey.shade100,
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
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
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // ===== SÉLECTION COULEUR AMÉLIORÉE =====
  Widget _buildTabletSelectionCouleur() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Couleur de la catégorie (optionnel)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: _couleursDisponibles.map((couleurData) {
            final bool isSelected = _couleurSelectionnee == couleurData['hex'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  _couleurSelectionnee = isSelected ? null : couleurData['hex'];
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: couleurData['couleur'],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.black87 : Colors.grey.shade300,
                    width: isSelected ? 4 : 2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: couleurData['couleur'].withOpacity(0.5),
                            blurRadius: 12,
                            spreadRadius: 3,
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
                        size: 28,
                      )
                    : null,
              ),
            );
          }).toList(),
        ),
        if (_couleurSelectionnee != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200, width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: _couleursDisponibles.firstWhere(
                        (c) => c['hex'] == _couleurSelectionnee)['couleur'],
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Couleur sélectionnée: ${_couleursDisponibles.firstWhere((c) => c['hex'] == _couleurSelectionnee)['nom']}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _couleurSelectionnee = null;
                    });
                  },
                  icon: Icon(
                    Icons.close,
                    size: 20,
                    color: Colors.green.shade700,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.green.shade100,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ===== BOUTONS D'ACTION POUR TABLET =====
  Widget _buildTabletActionButtons() {
    return Row(
      children: [
        // Bouton annuler/fermer
        Expanded(
          flex: 1,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300, width: 2),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _isCreating ? null : _fermerEcran,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.close,
                        color: _isCreating ? Colors.grey : Colors.grey.shade700,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ANNULER',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _isCreating ? Colors.grey : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        
        const SizedBox(width: 16),
        
        // Bouton principal (créer/modifier)
        Expanded(
          flex: 2,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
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
                        color: AppColors.vert.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _isCreating ? null : _saveCategorie,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isCreating) ...[
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ] else ...[
                        Icon(
                          _estModeModification ? Icons.update : Icons.add_circle,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 16),
                      ],
                      Text(
                        _isCreating
                            ? (_estModeModification ? 'MODIFICATION...' : 'CRÉATION...')
                            : (_estModeModification ? 'MODIFIER CATÉGORIE' : 'CRÉER CATÉGORIE'),
                        style: const TextStyle(
                          fontSize: 18,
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
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Scaffold(
              backgroundColor: Colors.grey.shade100,
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey.shade100, Colors.white],
                  ),
                ),
                child: Column(
                  children: [
                    // ===== HEADER FIXE TABLET =====
                    _buildTabletHeader(),

                    // ===== BARRE DE PROGRESSION (si création) =====
                    if (_isCreating)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        color: Colors.white,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _progressValue,
                                backgroundColor: Colors.grey.shade300,
                                valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(_progressValue * 100).toInt()}% - $_progressMessage',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.vert,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // ===== CONTENU SCROLLABLE =====
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Layout en 2 colonnes pour tablet
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Colonne gauche - Informations générales
                                Expanded(
                                  flex: 1,
                                  child: _buildTabletSection(
                                    title: 'Informations générales',
                                    icon: Icons.info_outline,
                                    children: [
                                      ModelChampsAvecSuffixe(
                                        controller: _nomController,
                                        hint: 'Nom de la catégorie (ex: Électronique, Alimentation...)',
                                        prefixIcon: Icons.category,
                                        onTap: () {},
                                      ),
                                      const SizedBox(height: 24),
                                      ModelChampsAvecSuffixe(
                                        controller: _descriptionController,
                                        hint: 'Description détaillée (optionnel)',
                                        prefixIcon: Icons.description,
                                        onTap: () {},
                                        maxLines: 4,
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 24),

                                // Colonne droite - Apparence
                                Expanded(
                                  flex: 1,
                                  child: _buildTabletSection(
                                    title: 'Apparence et style',
                                    icon: Icons.palette,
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
                                      const SizedBox(height: 32),
                                      _buildTabletSelectionCouleur(),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 40),

                            // ===== BOUTONS D'ACTION =====
                            _buildTabletActionButtons(),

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