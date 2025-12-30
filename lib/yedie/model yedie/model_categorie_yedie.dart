import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelCategorieYedie extends StatefulWidget {
  final String nom;
  final String? description;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final Color textColor;
  final Color? gradientStartColor;
  final Color? gradientEndColor;
  final double width;
  final double height;
  final double borderRadius;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final String tooltip;
  final String categorieId;
  final bool isActif;
  final int nombreProduits;
  final bool showProductCount;
  final EdgeInsetsGeometry padding;
  final double iconSize;
  final bool showGlow;
  final Color? glowColor;

  const ModelCategorieYedie({
    Key? key,
    required this.nom,
    this.description,
    required this.icon,
    this.backgroundColor = Colors.white,
    this.iconColor = AppColors.vert,
    this.textColor = const Color(0xFF2D3748),
    this.gradientStartColor,
    this.gradientEndColor,
    this.width = 160,
    this.height = 140,
    this.borderRadius = 16.0,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.tooltip = 'Options',
    required this.categorieId,
    this.isActif = true,
    this.nombreProduits = 0,
    this.showProductCount = true,
    this.padding = const EdgeInsets.all(16.0),
    this.iconSize = 40.0,
    this.showGlow = false,
    this.glowColor,
  }) : super(key: key);

  @override
  State<ModelCategorieYedie> createState() => _ModelCategorieYedieState();
}

class _ModelCategorieYedieState extends State<ModelCategorieYedie>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final hasGradient =
        widget.gradientStartColor != null && widget.gradientEndColor != null;
    final effectiveGlowColor = widget.glowColor ?? widget.iconColor;

    return MouseRegion(
      onEnter: (_) => _onHover(true),
      onExit: (_) => _onHover(false),
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: GestureDetector(
              onTap: widget.isActif ? widget.onTap : null,
              child: Container(
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  boxShadow: [
                    // Ombre principale
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      spreadRadius: 0,
                      offset: const Offset(0, 4),
                    ),
                    // Ombre de profondeur
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      spreadRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                    // Glow effect au hover
                    if (widget.showGlow && _isHovered)
                      BoxShadow(
                        color: effectiveGlowColor
                            .withOpacity(0.3 * _glowAnimation.value),
                        blurRadius: 20 * _glowAnimation.value,
                        spreadRadius: 2 * _glowAnimation.value,
                        offset: const Offset(0, 0),
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: hasGradient
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                widget.gradientStartColor!,
                                widget.gradientEndColor!,
                              ],
                            )
                          : null,
                      color: hasGradient ? null : widget.backgroundColor,
                    ),
                    child: Stack(
                      children: [
                        // Motif décoratif en arrière-plan
                        Positioned(
                          top: -20,
                          right: -20,
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.iconColor.withOpacity(0.1),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -15,
                          left: -15,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.iconColor.withOpacity(0.05),
                            ),
                          ),
                        ),

                        // Overlay d'inactivité
                        if (!widget.isActif)
                          Container(
                            width: double.infinity,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.4),
                              borderRadius:
                                  BorderRadius.circular(widget.borderRadius),
                            ),
                          ),

                        // Contenu principal
                        Padding(
                          padding: widget.padding,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header avec menu
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Badge de statut inactif
                                  if (!widget.isActif)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade600,
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.red.withOpacity(0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Text(
                                        "INACTIF",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    )
                                  else
                                    const SizedBox.shrink(),

                                  // Menu contextuel
                                  if (widget.showMenu) _buildMenu(context),
                                ],
                              ),

                              // Section centrale avec icône
                              Expanded(
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // Conteneur d'icône avec animation
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        width: widget.iconSize + 16,
                                        height: widget.iconSize + 16,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: _isHovered
                                              ? widget.iconColor
                                                  .withOpacity(0.15)
                                              : widget.iconColor
                                                  .withOpacity(0.1),
                                          boxShadow: _isHovered
                                              ? [
                                                  BoxShadow(
                                                    color: widget.iconColor
                                                        .withOpacity(0.2),
                                                    blurRadius: 8,
                                                    spreadRadius: 2,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Icon(
                                          widget.icon,
                                          size: widget.iconSize,
                                          color: widget.iconColor,
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // Nom de la catégorie
                                      Text(
                                        widget.nom.toUpperCase(),
                                        style: TextStyle(
                                          color: widget.textColor,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                          height: 1.2,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),

                                      // Description si disponible
                                      if (widget.description != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          widget.description!,
                                          style: TextStyle(
                                            color: widget.textColor
                                                .withOpacity(0.7),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w400,
                                            height: 1.3,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),

                              // Footer avec compteur de produits
                              if (widget.showProductCount)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            widget.iconColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color:
                                              widget.iconColor.withOpacity(0.2),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.inventory_2_outlined,
                                            size: 12,
                                            color: widget.iconColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${widget.nombreProduits}',
                                            style: TextStyle(
                                              color: widget.iconColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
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
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          elevation: 12,
          shadowColor: Colors.black.withOpacity(0.15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      child: PopupMenuButton<String>(
        tooltip: widget.tooltip,
        icon: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                spreadRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            Icons.more_vert_rounded,
            size: 18,
            color: widget.iconColor,
          ),
        ),
        offset: const Offset(0, 40),
        onSelected: (String action) {
          if (widget.onMenuTap != null) {
            widget.onMenuTap!(action);
          }
        },
        itemBuilder: (BuildContext context) => [
          _buildMenuItem(
            'edit',
            'Modifier',
            Icons.edit_outlined,
            AppColors.vert,
          ),
          _buildMenuDivider(),
          _buildMenuItem(
            'toggle_status',
            widget.isActif ? 'Désactiver' : 'Activer',
            widget.isActif
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            widget.isActif ? Colors.orange.shade600 : Colors.green.shade600,
          ),
          _buildMenuDivider(),
          _buildMenuItem(
            'stats',
            'Statistiques',
            Icons.analytics_outlined,
            Colors.blue.shade600,
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildMenuItem(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: color,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: const Color(0xFF2D3748),
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuDivider _buildMenuDivider() {
    return PopupMenuDivider(
      height: 1,
    );
  }
}
