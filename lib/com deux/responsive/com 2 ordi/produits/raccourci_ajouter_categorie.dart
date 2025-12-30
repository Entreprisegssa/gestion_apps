import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';



class RaccourciAjouterCategorie extends StatefulWidget {
  final Function? onCategorySaved;
  final Function(CategorieProduitcom2)? onCategorySelected;

  const RaccourciAjouterCategorie({
    super.key,
    this.onCategorySaved,
    this.onCategorySelected,
  });

  @override
  State<RaccourciAjouterCategorie> createState() => _RaccourciAjouterCategorieState();
}

class _RaccourciAjouterCategorieState extends State<RaccourciAjouterCategorie> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final IconesProduitsForestiersPulverisation _iconesData = IconesProduitsForestiersPulverisation();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // ===== VARIABLES D'ÉTAT =====
  IconData _selectedIcon = Icons.category;
  String? _couleurSelectionnee;
  bool _isCreating = false;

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
  void dispose() {
    _nomController.dispose();
    _descriptionController.dispose();
    _iconSearchController.dispose();
    super.dispose();
  }

  // ===== MÉTHODE STATIQUE POUR AFFICHER LE DIALOG =====
  static Future<void> showAddCategoryDialog(
    BuildContext context, {
    Function? onCategorySaved,
    Function(CategorieProduitcom2)? onCategorySelected,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation1, animation2) {
        return Container();
      },
      transitionBuilder: (context, animation1, animation2, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -1),
            end: const Offset(0, 0),
          ).animate(CurvedAnimation(
            parent: animation1,
            curve: Curves.easeOutBack,
          )),
          child: FadeTransition(
            opacity: animation1,
            child: AlertDialog(
              contentPadding: EdgeInsets.zero,
              backgroundColor: Colors.transparent,
              content: RaccourciAjouterCategorie(
                onCategorySaved: onCategorySaved,
                onCategorySelected: onCategorySelected,
              ),
            ),
          ),
        );
      },
    );
  }

  // ===== VALIDATION =====
  bool _validateForm() {
    if (_nomController.text.trim().isEmpty) {
      _showErrorMessage('Veuillez entrer un nom de catégorie');
      return false;
    }
    return true;
  }

  // ===== CRÉATION DE CATÉGORIE =====
  Future<void> _saveCategorie() async {
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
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

      // Créer la catégorie et récupérer l'ID
      final String categorieId = await _firebaseHelper.addDocument(
        collectionPath: 'categories_com2',
        data: categorieData,
      );

      // Créer l'objet CategorieProduitcom2
      final CategorieProduitcom2 nouvelleCategorie = CategorieProduitcom2(
        idCategorie: categorieId,
        nomCategorie: _nomController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        icon: _selectedIcon,
        couleurHex: _couleurSelectionnee,
        isActif: true,
        dateCreation: Timestamp.now(),
        nombreProduits: 0,
      );

      // Callbacks
      if (widget.onCategorySaved != null) {
        widget.onCategorySaved!();
      }

      if (widget.onCategorySelected != null) {
        widget.onCategorySelected!(nouvelleCategorie);
      }

      _showSuccessMessage('Catégorie créée avec succès');

      // Fermer le dialog après un délai
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de la création: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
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
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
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
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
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

  // ===== SÉLECTION DE COULEURS COMPACTE =====
  Widget _buildSelectionCouleurCompacte() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.palette, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            const Text(
              'Couleur (optionnel)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _couleursDisponibles.take(8).map((couleurData) {
            final bool isSelected = _couleurSelectionnee == couleurData['hex'];
            return GestureDetector(
              onTap: () {
                setState(() {
                  _couleurSelectionnee = isSelected ? null : couleurData['hex'];
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: couleurData['couleur'],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.black87 : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: couleurData['couleur'].withOpacity(0.4),
                            blurRadius: 4,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      )
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ===== VARIABLES POUR GESTION DES ICÔNES =====
  bool _showAllIcons = false;
  String _iconSearchQuery = '';
  final TextEditingController _iconSearchController = TextEditingController();

  // ===== SÉLECTION D'ICÔNES AMÉLIORÉE =====
  Widget _buildSelectionIconeCompacte() {
    final List<IconData> iconesPopulaires = [
      Icons.category,
      Icons.inventory_2,
      Icons.shopping_cart,
      Icons.devices,
      Icons.home,
      Icons.restaurant,
      Icons.local_grocery_store,
      Icons.build,
      Icons.computer,
      Icons.phone_android,
      Icons.directions_car,
      Icons.sports_soccer,
    ];

    // Obtenir toutes les icônes disponibles depuis votre service
    final List<IconData> toutesLesIcones = _iconesData.getAllIconsData();
    
    // Filtrer les icônes si recherche active
    List<IconData> iconesAffichees = _showAllIcons 
        ? (_iconSearchQuery.isEmpty 
            ? toutesLesIcones 
            : toutesLesIcones.where((icon) {
                // Obtenir le nom de l'icône pour la recherche
                String iconName = _iconesData.getIconName(icon).toLowerCase();
                return iconName.contains(_iconSearchQuery.toLowerCase());
              }).toList())
        : iconesPopulaires;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.apps, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 8),
            const Text(
              'Icône',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            // Bouton pour voir toutes les icônes
            GestureDetector(
              onTap: () {
                setState(() {
                  _showAllIcons = !_showAllIcons;
                  if (!_showAllIcons) {
                    _iconSearchQuery = '';
                    _iconSearchController.clear();
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _showAllIcons ? AppColors.vert.withOpacity(0.1) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _showAllIcons ? AppColors.vert : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showAllIcons ? Icons.visibility_off : Icons.visibility,
                      size: 14,
                      color: _showAllIcons ? AppColors.vert : Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _showAllIcons ? 'Populaires' : 'Toutes (${toutesLesIcones.length})',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _showAllIcons ? AppColors.vert : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              // Icône sélectionnée
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(_selectedIcon, color: AppColors.vert, size: 32),
              ),
              
              const SizedBox(height: 12),
              
              // Barre de recherche (si toutes les icônes sont affichées)
              if (_showAllIcons) ...[
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _iconSearchController,
                    onChanged: (value) {
                      setState(() {
                        _iconSearchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Rechercher une icône...',
                      hintStyle: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      prefixIcon: Icon(Icons.search, size: 16, color: Colors.grey[600]),
                      suffixIcon: _iconSearchQuery.isNotEmpty
                          ? GestureDetector(
                              onTap: () {
                                setState(() {
                                  _iconSearchQuery = '';
                                  _iconSearchController.clear();
                                });
                              },
                              child: Icon(Icons.clear, size: 16, color: Colors.grey[600]),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              
              // Grille d'icônes avec limitation de hauteur si toutes les icônes
              Container(
                constraints: BoxConstraints(
                  maxHeight: _showAllIcons ? 200 : double.infinity,
                ),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: (_showAllIcons ? iconesAffichees.take(50) : iconesAffichees).map((icone) {
                      final bool isSelected = _selectedIcon == icone;
                      
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedIcon = icone;
                          });
                        },
                        child: Tooltip(
                          message: _iconesData.getIconName(icone),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.vert.withOpacity(0.2) : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isSelected ? AppColors.vert : Colors.grey.shade300,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Icon(
                              icone,
                              color: isSelected ? AppColors.vert : Colors.grey[600],
                              size: 20,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              
              // Indicateur si plus d'icônes disponibles
              if (_showAllIcons && iconesAffichees.length > 50) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 14, color: Colors.blue.shade600),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${iconesAffichees.length - 50} icônes supplémentaires disponibles. Utilisez la recherche pour affiner.',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              // Message si aucune icône trouvée
              if (_showAllIcons && iconesAffichees.isEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Icon(Icons.search_off, size: 32, color: Colors.grey[400]),
                      const SizedBox(height: 8),
                      Text(
                        'Aucune icône trouvée',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Essayez un autre terme de recherche',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.9,
      constraints: const BoxConstraints(maxWidth: 500),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ===== HEADER =====
          Container(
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
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _isCreating ? Icons.hourglass_empty : Icons.add_circle,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isCreating ? 'CRÉATION...' : 'NOUVELLE CATÉGORIE',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isCreating ? 'Création en cours...' : 'Ajout rapide de catégorie',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_isCreating)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
              ],
            ),
          ),

          // ===== CONTENU =====
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom de la catégorie
                  ModelChampsAvecSuffixe(
                    controller: _nomController,
                    hint: 'Nom de la catégorie *',
                    prefixIcon: Icons.category,
                    onTap: () {},
                  ),

                  const SizedBox(height: 16),

                  // Description courte
                  ModelChampsAvecSuffixe(
                    controller: _descriptionController,
                    hint: 'Description courte (optionnel)',
                    prefixIcon: Icons.description,
                    onTap: () {},
                    maxLines: 2,
                  ),

                  const SizedBox(height: 20),

                  // Sélection d'icône compacte
                  _buildSelectionIconeCompacte(),

                  const SizedBox(height: 20),

                  // Sélection de couleur compacte
                  _buildSelectionCouleurCompacte(),
                ],
              ),
            ),
          ),

          // ===== BOUTONS D'ACTION =====
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                // Bouton Annuler
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _isCreating ? null : () => Navigator.of(context).pop(),
                        child: const Center(
                          child: Text(
                            'ANNULER',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Bouton Créer
                Expanded(
                  flex: 2,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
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
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _isCreating ? null : _saveCategorie,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isCreating) ...[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ] else ...[
                              const Icon(Icons.add_circle, color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              _isCreating ? 'CRÉATION...' : 'CRÉER',
                              style: const TextStyle(
                                fontSize: 14,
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
          ),
        ],
      ),
    );
  }
}