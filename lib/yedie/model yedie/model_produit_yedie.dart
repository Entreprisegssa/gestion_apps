import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelProduitYedie extends StatefulWidget {
  final String nom;
  final String? description;
  final String? imageUrl;
  final Color backgroundColor;
  final Color primaryColor;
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
  final String produitId;
  final bool isActif;
  final int nombreEntreprises;
  final bool showCompanyCount;
  final EdgeInsetsGeometry padding;
  final bool showGlow;
  final Color? glowColor;
  final String? prix;
  final String? unite;
  final String? categorieNom;
  final IconData? categorieIcon;
  final Color? categorieColor;
  final bool showCategorie;

  ModelProduitYedie({
    Key? key,
    required this.nom,
    this.description,
    this.imageUrl,
    this.backgroundColor = Colors.white,
    Color? primaryColor,
    this.textColor = const Color(0xFF2D3748),
    this.gradientStartColor,
    this.gradientEndColor,
    this.width = 180,
    this.height = 240,
    this.borderRadius = 16.0,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.tooltip = 'Options',
    required this.produitId,
    this.isActif = true,
    this.nombreEntreprises = 0,
    this.showCompanyCount = true,
    this.padding = const EdgeInsets.all(16.0),
    this.showGlow = false,
    this.glowColor,
    this.prix,
    this.unite,
    this.categorieNom,
    this.categorieIcon,
    this.categorieColor,
    this.showCategorie = true,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<ModelProduitYedie> createState() => _ModelProduitYedieState();
}

class _ModelProduitYedieState extends State<ModelProduitYedie>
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
    final effectiveGlowColor = widget.glowColor ?? widget.primaryColor;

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
                        // Motifs décoratifs en arrière-plan
                        Positioned(
                          top: -20,
                          right: -20,
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.primaryColor.withOpacity(0.1),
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
                              color: widget.primaryColor.withOpacity(0.05),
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header avec menu et badge de statut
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

                              const SizedBox(height: 8),

                              // Badge catégorie si disponible
                              if (widget.showCategorie &&
                                  widget.categorieNom != null)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: _buildCategorieTag(),
                                ),

                              // Section image du produit
                              Expanded(
                                flex: 3,
                                child: Center(
                                  child: _buildProductImage(),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Section informations du produit
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Nom du produit
                                    Text(
                                      widget.nom,
                                      style: TextStyle(
                                        color: widget.textColor,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.3,
                                        height: 1.2,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),

                                    // Description si disponible
                                    if (widget.description != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        widget.description!,
                                        style: TextStyle(
                                          color:
                                              widget.textColor.withOpacity(0.7),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w400,
                                          height: 1.3,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],

                                    // Prix si disponible
                                    if (widget.prix != null) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: widget.primaryColor
                                              .withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: widget.primaryColor
                                                .withOpacity(0.3),
                                            width: 1,
                                          ),
                                        ),
                                        child: Text(
                                          '${widget.prix}${widget.unite != null ? '/${widget.unite}' : ''}',
                                          style: TextStyle(
                                            color: widget.primaryColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],

                                    const Spacer(),

                                    // Footer avec compteur d'entreprises
                                    if (widget.showCompanyCount)
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: widget.primaryColor
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: widget.primaryColor
                                                    .withOpacity(0.2),
                                                width: 1,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.business_outlined,
                                                  size: 14,
                                                  color: widget.primaryColor,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  '${widget.nombreEntreprises}',
                                                  style: TextStyle(
                                                    color: widget.primaryColor,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  widget.nombreEntreprises <= 1
                                                      ? 'entreprise'
                                                      : 'entreprises',
                                                  style: TextStyle(
                                                    color: widget.primaryColor,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w500,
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

  Widget _buildProductImage() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: widget.primaryColor.withOpacity(0.05),
        border: Border.all(
          color: widget.primaryColor.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: widget.imageUrl != null && widget.imageUrl!.isNotEmpty
            ? Image.network(
                widget.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildPlaceholderImage();
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation<Color>(widget.primaryColor),
                      strokeWidth: 2,
                    ),
                  );
                },
              )
            : _buildPlaceholderImage(),
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.primaryColor.withOpacity(0.1),
            widget.primaryColor.withOpacity(0.05),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: 32,
              color: widget.primaryColor.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Aucune image',
            style: TextStyle(
              color: widget.primaryColor.withOpacity(0.6),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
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
            color: widget.primaryColor,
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
            AppColors.orange,
            'Modifier les informations du produit',
          ),
          _buildMenuDivider(),
          _buildMenuItem(
            'toggle_status',
            widget.isActif ? 'Désactiver' : 'Activer',
            widget.isActif
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            widget.isActif ? Colors.red.shade600 : Colors.green.shade600,
            widget.isActif ? 'Désactiver ce produit' : 'Activer ce produit',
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
    String tooltipText,
  ) {
    return PopupMenuItem(
      value: value,
      child: Tooltip(
        message: tooltipText,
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
      ),
    );
  }

  PopupMenuItem<String> _buildMenuItemWithoutTooltip(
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

  Widget _buildCategorieTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (widget.categorieColor ?? widget.primaryColor).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              (widget.categorieColor ?? widget.primaryColor).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.categorieIcon != null) ...[
            Icon(
              widget.categorieIcon!,
              size: 12,
              color: widget.categorieColor ?? widget.primaryColor,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              widget.categorieNom!,
              style: TextStyle(
                color: widget.categorieColor ?? widget.primaryColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
