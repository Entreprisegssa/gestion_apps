import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';

import 'package:gestion_apps/variable/couleur.dart';

class ModelProduitSelectionResponsive extends StatefulWidget {
  // Informations du produit
  final String? selectedProduct;
  final List<String> availableProducts;
  final Function(String?) onProductSelected;
  final String unitType; // Unité associée au produit (ex: Kg, L, etc.)

  // Contrôleurs pour quantité
  final TextEditingController qtyController;

  // Fonction pour supprimer l'élément
  final VoidCallback onDelete;

  // Fonction optionnelle pour ajouter un nouveau produit
  final VoidCallback? onAddNewProduct;

  // Callback pour notifier des changements de quantité
  final VoidCallback? onChanged;

  // Options de style et comportement
  final Color primaryColor;
  final Color backgroundColor;
  final Color borderColor;
  final double borderRadius;
  final EdgeInsets margin;
  final EdgeInsets padding;
  final bool showDeleteButton;
  final bool showAddButton;
  final String quantityHint;
  final IconData productIcon;
  final bool enableHapticFeedback;

  ModelProduitSelectionResponsive({
    Key? key,
    required this.selectedProduct,
    required this.availableProducts,
    required this.onProductSelected,
    this.unitType = 'Kg',
    required this.qtyController,
    required this.onDelete,
    this.onAddNewProduct,
    this.onChanged,
    Color? primaryColor,
    this.backgroundColor = Colors.white,
    this.borderColor = Colors.transparent,
    this.borderRadius = 12.0,
    this.margin = const EdgeInsets.only(bottom: 12),
    this.padding = const EdgeInsets.all(12),
    this.showDeleteButton = true,
    this.showAddButton = false,
    this.quantityHint = 'Quantité',
    this.productIcon = Icons.inventory_2_outlined,
    this.enableHapticFeedback = true,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<ModelProduitSelectionResponsive> createState() =>
      _ModelProduitSelectionResponsiveState();
}

class _ModelProduitSelectionResponsiveState
    extends State<ModelProduitSelectionResponsive>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  bool _isHovered = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupControllerListeners();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.02,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _opacityAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  void _setupControllerListeners() {
    // Utiliser un délai pour éviter les appels trop fréquents
    Timer? _debounceTimer;

    widget.qtyController.addListener(() {
      // Annuler le timer précédent
      _debounceTimer?.cancel();

      // Créer un nouveau timer avec un délai
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) {
          _notifyChanges();
        }
      });
    });

    // Écouteur pour l'animation de focus (garder séparé)
    widget.qtyController.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    // Supprimer les écouteurs pour éviter les fuites de mémoire
    widget.qtyController.removeListener(_notifyChanges);
    widget.qtyController.removeListener(_handleFocusChange);
    _animationController.dispose();
    super.dispose();
  }

  void _notifyChanges() {
    // Vérifier que la valeur n'est pas vide ou nulle avant de notifier
    final text = widget.qtyController.text.trim();
    if (text.isNotEmpty && widget.onChanged != null) {
      // Vérifier que c'est un nombre valide
      final value = num.tryParse(text);
      if (value != null && value > 0) {
        widget.onChanged!();
      }
    }
  }

  void _handleFocusChange() {
    // Animation subtile lors des changements
    if (mounted) {
      _animationController.forward().then((_) {
        _animationController.reverse();
      });
    }
  }

  void _onHover(bool hovering) {
    setState(() {
      _isHovered = hovering;
    });

    if (hovering) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }

  // Déterminer le type d'écran
  ScreenType _getScreenType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width >= 1024) {
      return ScreenType.desktop;
    } else if (width >= 768) {
      return ScreenType.tablet;
    } else {
      return ScreenType.mobile;
    }
  }

  // Calculer les dimensions basées sur le type d'écran
  ResponsiveDimensions _getResponsiveDimensions(ScreenType screenType) {
    switch (screenType) {
      case ScreenType.desktop:
        return ResponsiveDimensions(
          productFieldFlex: 5,
          quantityFieldWidth: 100,
          unitFieldWidth: 60,
          spacing: 16,
          itemHeight: 56,
          iconSize: 20,
          fontSize: 14,
          useCompactLayout: false,
        );

      case ScreenType.tablet:
        return ResponsiveDimensions(
          productFieldFlex: 4,
          quantityFieldWidth: 90,
          unitFieldWidth: 50,
          spacing: 12,
          itemHeight: 52,
          iconSize: 18,
          fontSize: 13,
          useCompactLayout: false,
        );

      case ScreenType.mobile:
        return ResponsiveDimensions(
          productFieldFlex: 3,
          quantityFieldWidth: 80,
          unitFieldWidth: 45,
          spacing: 8,
          itemHeight: 48,
          iconSize: 16,
          fontSize: 12,
          useCompactLayout: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenType = _getScreenType(context);
    final dimensions = _getResponsiveDimensions(screenType);

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: MouseRegion(
            onEnter: (_) => _onHover(true),
            onExit: (_) => _onHover(false),
            child: Container(
              width: double.infinity,
              margin: widget.margin,
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: Border.all(
                  color: _isHovered || _isFocused
                      ? widget.primaryColor.withOpacity(0.5)
                      : widget.borderColor.withOpacity(0.2),
                  width: _isHovered || _isFocused ? 2 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: _isHovered ? 8 : 4,
                    spreadRadius: _isHovered ? 1 : 0,
                    offset: Offset(0, _isHovered ? 3 : 2),
                  ),
                  if (_isHovered)
                    BoxShadow(
                      color: widget.primaryColor.withOpacity(0.1),
                      blurRadius: 12,
                      spreadRadius: 1,
                      offset: const Offset(0, 4),
                    ),
                ],
              ),
              child: dimensions.useCompactLayout
                  ? _buildMobileLayout(dimensions)
                  : _buildDesktopTabletLayout(dimensions),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopTabletLayout(ResponsiveDimensions dimensions) {
    return Stack(
      children: [
        Padding(
          padding: widget.padding,
          child: Row(
            children: [
              // Sélection du produit
              Expanded(
                flex: dimensions.productFieldFlex,
                child: _buildProductSelector(dimensions),
              ),

              SizedBox(width: dimensions.spacing),

              // Champ de quantité avec unité
              _buildQuantityField(dimensions),

              SizedBox(width: dimensions.spacing),
            ],
          ),
        ),

        // Bouton de suppression (positionné à droite)
        if (widget.showDeleteButton) _buildDeleteButton(dimensions),
      ],
    );
  }

  Widget _buildMobileLayout(ResponsiveDimensions dimensions) {
    return Stack(
      children: [
        Padding(
          padding: widget.padding,
          child: Column(
            children: [
              // Première ligne : Sélection du produit
              Row(
                children: [
                  Expanded(
                    child: _buildProductSelector(dimensions),
                  ),
                  if (widget.showDeleteButton)
                    SizedBox(width: dimensions.spacing),
                ],
              ),

              SizedBox(height: dimensions.spacing),

              // Deuxième ligne : Quantité et unité
              Row(
                children: [
                  Expanded(
                    child: _buildQuantityField(dimensions),
                  ),
                  const Spacer(),
                ],
              ),
            ],
          ),
        ),

        // Bouton de suppression (mobile)
        if (widget.showDeleteButton) _buildDeleteButtonMobile(dimensions),
      ],
    );
  }

  Widget _buildProductSelector(ResponsiveDimensions dimensions) {
    return Container(
      height: dimensions.itemHeight,
      decoration: BoxDecoration(
        color: widget.selectedProduct != null
            ? widget.primaryColor.withOpacity(0.05)
            : Colors.grey.withOpacity(0.03),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: widget.selectedProduct != null
              ? widget.primaryColor.withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: ChampsSelectionAvecRecherche(
        availableOptions: widget.availableProducts,
        selectedOption: widget.selectedProduct,
        onOptionSelected: (option) {
          widget.onProductSelected(option);
          _notifyChanges();

          if (widget.enableHapticFeedback) {
            _triggerHapticFeedback();
          }
        },
        onAddNewOption: widget.onAddNewProduct,
        hint: 'Sélectionner un produit',
        searchHint: 'Rechercher un produit...',
        dialogTitle: 'Choisir un produit',
        prefixIcon: widget.productIcon,
        prefixIconColor: widget.primaryColor,
        suffixIcon: Icons.add_circle_outline,
        suffixIconColor: widget.primaryColor,
        showSuffixIcon: widget.showAddButton,
        borderRadius: BorderRadius.circular(8),
        fillColor: Colors.transparent,
        borderColor: Colors.transparent,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: dimensions.itemHeight * 0.2,
        ),
      ),
    );
  }

  Widget _buildQuantityField(ResponsiveDimensions dimensions) {
    return Container(
      width: dimensions.quantityFieldWidth + dimensions.unitFieldWidth + 8,
      height: dimensions.itemHeight,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.grey.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Champ quantité
          Container(
            width: dimensions.quantityFieldWidth,
            child: TextField(
              controller: widget.qtyController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              onTap: () {
                setState(() {
                  _isFocused = true;
                });
              },
              onSubmitted: (value) {
                setState(() {
                  _isFocused = false;
                });
                // Déclencher le changement seulement après la soumission
                _notifyChanges();
              },
              onEditingComplete: () {
                setState(() {
                  _isFocused = false;
                });
              },
              // Ajouter cette propriété importante
              onChanged: (value) {
                // Ne pas déclencher _notifyChanges ici directement
                // Laisser le listener avec debounce s'en occuper
              },
              style: TextStyle(
                fontSize: dimensions.fontSize,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              decoration: InputDecoration(
                hintText: widget.quantityHint,
                hintStyle: TextStyle(
                  color: Colors.grey[500],
                  fontSize: dimensions.fontSize * 0.9,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  vertical: dimensions.itemHeight * 0.3,
                  horizontal: 8,
                ),
                prefixIcon: Icon(
                  Icons.input_outlined,
                  size: dimensions.iconSize,
                  color: widget.primaryColor.withOpacity(0.7),
                ),
              ),
            ),
          ),

          // Séparateur vertical
          Container(
            width: 1,
            height: dimensions.itemHeight * 0.6,
            color: Colors.grey.withOpacity(0.3),
          ),

          // Unité
          Container(
            width: dimensions.unitFieldWidth,
            alignment: Alignment.center,
            child: Text(
              widget.unitType,
              style: TextStyle(
                color: widget.primaryColor,
                fontWeight: FontWeight.bold,
                fontSize: dimensions.fontSize + 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _triggerHapticFeedback() {
    // Logique pour le retour haptique
    // HapticFeedback.lightImpact();
  }
  Widget _buildDeleteButton(ResponsiveDimensions dimensions) {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: Colors.red.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () {
              widget.onDelete();
              _notifyChanges();

              if (widget.enableHapticFeedback) {
                _triggerHapticFeedback();
              }
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.close_rounded,
                color: Colors.red,
                size: dimensions.iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteButtonMobile(ResponsiveDimensions dimensions) {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              widget.onDelete();
              _notifyChanges();

              if (widget.enableHapticFeedback) {
                _triggerHapticFeedback();
              }
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              child: Icon(
                Icons.delete_outline_rounded,
                color: Colors.red,
                size: dimensions.iconSize + 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Énumération pour les types d'écran
enum ScreenType { mobile, tablet, desktop }

// Classe pour gérer les dimensions responsives
class ResponsiveDimensions {
  final int productFieldFlex;
  final double quantityFieldWidth;
  final double unitFieldWidth;
  final double spacing;
  final double itemHeight;
  final double iconSize;
  final double fontSize;
  final bool useCompactLayout;

  ResponsiveDimensions({
    required this.productFieldFlex,
    required this.quantityFieldWidth,
    required this.unitFieldWidth,
    required this.spacing,
    required this.itemHeight,
    required this.iconSize,
    required this.fontSize,
    required this.useCompactLayout,
  });
}
