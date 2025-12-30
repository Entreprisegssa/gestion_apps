import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/variable/couleur.dart';

import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';

class ChampsSelectionCategorieYedie extends StatefulWidget {
  final String hint;
  final String? label;
  final CategorieProduitYedie? selectedCategorie;
  final Function(CategorieProduitYedie?)? onCategorieSelected;
  final List<CategorieProduitYedie> categories;
  final bool enabled;
  final bool readOnly;
  final FormFieldValidator<CategorieProduitYedie>? validator;
  final EdgeInsetsGeometry contentPadding;
  final Color fillColor;
  final BorderRadius borderRadius;
  final double borderWidth;
  final Color borderColor;
  final Color? focusedBorderColor;
  final IconData prefixIcon;
  final Color? prefixIconColor;
  final double? prefixIconSize;
  final VoidCallback? onAddPressed;
  final bool showAddButton;
  final String addButtonTooltip;

  const ChampsSelectionCategorieYedie({
    Key? key,
    this.hint = 'Sélectionner une catégorie',
    this.label,
    this.selectedCategorie,
    this.onCategorieSelected,
    required this.categories,
    this.enabled = true,
    this.readOnly = false,
    this.validator,
    this.contentPadding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    this.fillColor = Colors.white,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.borderWidth = 1.0,
    this.borderColor = const Color(0xFFEEEEEE),
    this.focusedBorderColor,
    this.prefixIcon = Icons.category_outlined,
    this.prefixIconColor,
    this.prefixIconSize = 20,
    this.onAddPressed,
    this.showAddButton = true,
    this.addButtonTooltip = 'Ajouter une nouvelle catégorie',
  }) : super(key: key);

  @override
  State<ChampsSelectionCategorieYedie> createState() =>
      _ChampsSelectionCategorieYedieState();
}

class _ChampsSelectionCategorieYedieState
    extends State<ChampsSelectionCategorieYedie> {
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  // Méthode pour obtenir la couleur - à adapter selon votre structure
  Color? _getCouleurFromCategorie(String? iconName) {
    if (iconName == null) return null;

    // Mapping temporaire - remplacez par votre logique
    final Map<String, Color> couleurMap = {
      // Ajoutez ici vos mappings icône -> couleur selon vos catégories
      'agriculture': Colors.green,
      'electronique': Colors.blue,
      'textile': Colors.purple,
      'alimentaire': Colors.orange,
      'medicament': Colors.red,
      'cosmétique': Colors.pink,
      'default': AppColors.orange,
    };

    return couleurMap[iconName] ?? AppColors.orange;
  }

  @override
  Widget build(BuildContext context) {
    final defaultIconColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white70
        : Colors.black54;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              widget.label!,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
        FormField<CategorieProduitYedie>(
          initialValue: widget.selectedCategorie,
          validator: widget.validator,
          builder: (FormFieldState<CategorieProduitYedie> field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: widget.enabled && !widget.readOnly
                      ? () => _showCategorieSelector(context)
                      : null,
                  child: Container(
                    padding: widget.contentPadding,
                    decoration: BoxDecoration(
                      color: widget.fillColor,
                      borderRadius: widget.borderRadius,
                      border: Border.all(
                        color: field.hasError
                            ? Colors.red
                            : (widget.focusedBorderColor ?? widget.borderColor),
                        width: widget.borderWidth,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Icône préfixe
                        Icon(
                          widget.prefixIcon,
                          color: widget.prefixIconColor ?? defaultIconColor,
                          size: widget.prefixIconSize,
                        ),
                        const SizedBox(width: 12),

                        // Contenu principal
                        Expanded(
                          child: widget.selectedCategorie != null
                              ? _buildSelectedCategorieDisplay()
                              : Text(
                                  widget.hint,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.black38,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                        ),

                        // Icônes suffixes
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.showAddButton &&
                                widget.onAddPressed != null)
                              Tooltip(
                                message: widget.addButtonTooltip,
                                child: Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: widget.onAddPressed,
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color:
                                              AppColors.orange.withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.add,
                                          color: AppColors.orange,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: defaultIconColor,
                              size: 24,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (field.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                    child: Text(
                      field.errorText!,
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSelectedCategorieDisplay() {
    final categorie = widget.selectedCategorie!;
    IconData? iconData;
    Color? categorieColor;

    // Récupérer l'icône et la couleur
    if (categorie.iconName != null) {
      final iconModel = _iconesData.icones.firstWhere(
        (icon) => (icon as IconModel).nom == categorie.iconName,
        orElse: () => _iconesData.icones.first,
      );
      iconData = iconModel.icone;
      // TODO: Remplacer 'couleur' par la bonne propriété de votre IconModel
      // categorieColor = iconModel.couleur; // À corriger selon votre structure
      categorieColor = _getCouleurFromCategorie(categorie.iconName);
    }

    // Couleur par défaut si pas de couleur associée
    final effectiveColor = categorieColor ?? AppColors.orange;

    return Row(
      children: [
        if (iconData != null) ...[
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: effectiveColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              iconData,
              color: effectiveColor,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                categorie.nomCategorie,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (categorie.description != null &&
                  categorie.description!.isNotEmpty)
                Text(
                  categorie.description!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _showCategorieSelector(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return CategorieSelectionDialog(
          categories: widget.categories,
          selectedCategorie: widget.selectedCategorie,
          onCategorieSelected: (categorie) {
            if (widget.onCategorieSelected != null) {
              widget.onCategorieSelected!(categorie);
            }
            Navigator.of(context).pop();
          },
          onAddPressed: widget.onAddPressed,
          showAddButton: widget.showAddButton,
        );
      },
    );
  }
}

class CategorieSelectionDialog extends StatefulWidget {
  final List<CategorieProduitYedie> categories;
  final CategorieProduitYedie? selectedCategorie;
  final Function(CategorieProduitYedie) onCategorieSelected;
  final VoidCallback? onAddPressed;
  final bool showAddButton;

  const CategorieSelectionDialog({
    Key? key,
    required this.categories,
    this.selectedCategorie,
    required this.onCategorieSelected,
    this.onAddPressed,
    this.showAddButton = true,
  }) : super(key: key);

  @override
  State<CategorieSelectionDialog> createState() =>
      _CategorieSelectionDialogState();
}

class _CategorieSelectionDialogState extends State<CategorieSelectionDialog>
    with SingleTickerProviderStateMixin {
  late TextEditingController _searchController;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  List<CategorieProduitYedie> _filteredCategories = [];
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  // Méthode pour obtenir la couleur - à adapter selon votre structure
  Color? _getCouleurFromCategorie(String? iconName) {
    if (iconName == null) return null;

    // Mapping temporaire - remplacez par votre logique
    final Map<String, Color> couleurMap = {
      // Ajoutez ici vos mappings icône -> couleur selon vos catégories
      'agriculture': Colors.green,
      'electronique': Colors.blue,
      'textile': Colors.purple,
      'alimentaire': Colors.orange,
      'medicament': Colors.red,
      'cosmétique': Colors.pink,
      'default': AppColors.orange,
    };

    return couleurMap[iconName] ?? AppColors.orange;
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _filteredCategories = widget.categories.where((c) => c.isActif).toList();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.0,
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

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _filterCategories(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredCategories =
            widget.categories.where((c) => c.isActif).toList();
      } else {
        _filteredCategories = widget.categories
            .where((c) =>
                c.isActif &&
                (c.nomCategorie.toLowerCase().contains(query.toLowerCase()) ||
                    (c.description
                            ?.toLowerCase()
                            .contains(query.toLowerCase()) ??
                        false)))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Container(
            width: 500,
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  spreadRadius: 5,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                // Header
                Container(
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
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.category_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Sélectionner une catégorie',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${_filteredCategories.length} catégorie${_filteredCategories.length > 1 ? 's' : ''} disponible${_filteredCategories.length > 1 ? 's' : ''}',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.showAddButton && widget.onAddPressed != null)
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(25),
                              onTap: () {
                                Navigator.of(context).pop();
                                widget.onAddPressed!();
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(25),
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Champ de recherche
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _filterCategories,
                      decoration: InputDecoration(
                        hintText: 'Rechercher une catégorie...',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: AppColors.orange,
                          size: 20,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    _searchController.clear();
                                    _filterCategories('');
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    child: Icon(
                                      Icons.clear,
                                      color: Colors.grey[400],
                                      size: 16,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                ),

                // Liste des catégories
                Expanded(
                  child: _filteredCategories.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _filteredCategories.length,
                          itemBuilder: (context, index) {
                            final categorie = _filteredCategories[index];
                            final isSelected =
                                widget.selectedCategorie?.idCategorie ==
                                    categorie.idCategorie;

                            return _buildCategorieItem(categorie, isSelected);
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategorieItem(CategorieProduitYedie categorie, bool isSelected) {
    IconData? iconData;
    Color? categorieColor;

    // Récupérer l'icône et la couleur associée
    if (categorie.iconName != null) {
      final iconModel = _iconesData.icones.firstWhere(
        (icon) => (icon as IconModel).nom == categorie.iconName,
        orElse: () => _iconesData.icones.first,
      );
      iconData = iconModel.icone;
      // TODO: Remplacer par la bonne propriété de votre IconModel
      categorieColor = _getCouleurFromCategorie(categorie.iconName);
    }

    // Couleur effective de la catégorie (couleur associée ou orange par défaut)
    final effectiveColor = categorieColor ?? AppColors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => widget.onCategorieSelected(categorie),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected
                  ? effectiveColor.withOpacity(0.1)
                  : Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? effectiveColor : Colors.grey[200]!,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                // Icône de la catégorie avec sa couleur associée
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? effectiveColor
                        : effectiveColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: effectiveColor.withOpacity(0.3),
                              blurRadius: 8,
                              spreadRadius: 1,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    iconData ?? Icons.category,
                    color: isSelected ? Colors.white : effectiveColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),

                // Informations de la catégorie
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categorie.nomCategorie,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? effectiveColor : Colors.black87,
                        ),
                      ),
                      if (categorie.description != null &&
                          categorie.description!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          categorie.description!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),

                // Nombre de produits avec couleur de catégorie
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? effectiveColor.withOpacity(0.1)
                        : effectiveColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: effectiveColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '${categorie.nombreProduits}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: effectiveColor,
                    ),
                  ),
                ),

                // Indicateur de sélection avec couleur de catégorie
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: effectiveColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: effectiveColor.withOpacity(0.4),
                          blurRadius: 6,
                          spreadRadius: 1,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off,
              size: 48,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune catégorie trouvée',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Essayez de modifier votre recherche',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}
