import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelEntrepriseCom2 extends StatefulWidget {
  final String nom;
  final String? description;
  final String? logoUrl;
  final String? secteurActivite;
  final String? ville;
  final String? pays;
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
  final String magasinId; // Changé de entrepriseId à magasinId
  final bool isActif;
  final int nombreProduits;
  final bool showProductCount;
  final EdgeInsetsGeometry padding;
  final bool showGlow;
  final Color? glowColor;
  final String? telephone;
  final String? email;
  final String? typeMagasin; // Changé de typeEntreprise à typeMagasin
  final DateTime? dateCreation;
  final bool showSecteur;

  ModelEntrepriseCom2({
    Key? key,
    required this.nom,
    this.description,
    this.logoUrl,
    this.secteurActivite,
    this.ville,
    this.pays,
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
    this.tooltip = 'Options magasin', // Changé
    required this.magasinId, // Changé
    this.isActif = true,
    this.nombreProduits = 0,
    this.showProductCount = true,
    this.padding = const EdgeInsets.all(12.0),
    this.showGlow = false,
    this.glowColor,
    this.telephone,
    this.email,
    this.typeMagasin, // Changé
    this.dateCreation,
    this.showSecteur = true,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<ModelEntrepriseCom2> createState() => _ModelEntrepriseCom2State();
}

class _ModelEntrepriseCom2State extends State<ModelEntrepriseCom2>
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
                          child: IntrinsicHeight(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header avec menu et badge de statut
                                SizedBox(
                                  height: 32,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Badge de statut inactif
                                      if (!widget.isActif)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade600,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            boxShadow: [
                                              BoxShadow(
                                                color:
                                                    Colors.red.withOpacity(0.3),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: const Text(
                                            "INACTIF",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 7,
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
                                ),

                                // Badge secteur d'activité si disponible
                                if (widget.showSecteur &&
                                    widget.secteurActivite != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        top: 4, bottom: 8),
                                    child: _buildSecteurTag(),
                                  ),

                                // Section logo du magasin
                                Expanded(
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 60,
                                      maxHeight: 100,
                                    ),
                                    margin:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    child: _buildMagasinLogo(),
                                  ),
                                ),

                                // Section informations du magasin
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 80,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Nom du magasin
                                      Text(
                                        widget.nom,
                                        style: TextStyle(
                                          color: widget.textColor,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                          height: 1.2,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),

                                      // Localisation si disponible
                                      if (widget.ville != null ||
                                          widget.pays != null) ...[
                                        const SizedBox(height: 3),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.location_on_outlined,
                                              size: 11,
                                              color: widget.textColor
                                                  .withOpacity(0.6),
                                            ),
                                            const SizedBox(width: 3),
                                            Expanded(
                                              child: Text(
                                                '${widget.ville ?? ''}${widget.ville != null && widget.pays != null ? ', ' : ''}${widget.pays ?? ''}',
                                                style: TextStyle(
                                                  color: widget.textColor
                                                      .withOpacity(0.7),
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],

                                      // Type de magasin si disponible
                                      if (widget.typeMagasin != null) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color:
                                                  Colors.blue.withOpacity(0.3),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            widget.typeMagasin!,
                                            style: const TextStyle(
                                              color: Colors.blue,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],

                                      const SizedBox(height: 8),

                                      // Footer avec compteur de produits
                                      if (widget.showProductCount)
                                        Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: widget.primaryColor
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(10),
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
                                                  Icons.inventory_2_outlined,
                                                  size: 12,
                                                  color: widget.primaryColor,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${widget.nombreProduits}',
                                                  style: TextStyle(
                                                    color: widget.primaryColor,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  widget.nombreProduits <= 1
                                                      ? 'produit'
                                                      : 'produits',
                                                  style: TextStyle(
                                                    color: widget.primaryColor,
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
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

  Widget _buildMagasinLogo() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: widget.primaryColor.withOpacity(0.05),
        border: Border.all(
          color: widget.primaryColor.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: widget.logoUrl != null && widget.logoUrl!.isNotEmpty
            ? Image.network(
                widget.logoUrl!,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return _buildPlaceholderLogo();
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
            : _buildPlaceholderLogo(),
      ),
    );
  }

  Widget _buildPlaceholderLogo() {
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: widget.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.store_outlined, // Changé de business à store
              size: 24,
              color: widget.primaryColor.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Aucun logo',
            style: TextStyle(
              color: widget.primaryColor.withOpacity(0.6),
              fontSize: 8,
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
          width: 28,
          height: 28,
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
            size: 16,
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
            'Modifier les informations du magasin',
          ),
          _buildMenuDivider(),
          _buildMenuItem(
            'view_products',
            'Voir les produits',
            Icons.inventory_2_outlined,
            Colors.blue.shade600,
            'Voir tous les produits de ce magasin',
          ),
          _buildMenuDivider(),
          _buildMenuItem(
            'toggle_status',
            widget.isActif ? 'Désactiver' : 'Activer',
            widget.isActif
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            widget.isActif ? Colors.red.shade600 : Colors.green.shade600,
            widget.isActif
                ? 'Désactiver ce magasin'
                : 'Activer ce magasin',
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
                  style: const TextStyle(
                    color: Color(0xFF2D3748),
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

  PopupMenuDivider _buildMenuDivider() {
    return const PopupMenuDivider(height: 1);
  }

  Widget _buildSecteurTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.purple.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.purple.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.category_outlined,
            size: 10,
            color: Colors.purple,
          ),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              widget.secteurActivite!,
              style: const TextStyle(
                color: Colors.purple,
                fontSize: 8,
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