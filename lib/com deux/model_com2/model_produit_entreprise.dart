/*import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelStockProduitYedie extends StatefulWidget {
  final String nomProduit;
  final String? imageUrl;
  final num quantite;
  final String unite;
  final String? emplacement;
  final String? marque;
  final String? categorieNom;
  final String statut; // 'en_stock', 'rupture', 'alerte', 'perime'
  final Color backgroundColor;
  final Color primaryColor;
  final Color textColor;
  final double width;
  final double height;
  final double borderRadius;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final EdgeInsetsGeometry padding;
  final bool showGlow;
  final DateTime? datePeremption;
  final bool isActif;

  ModelStockProduitYedie({
    Key? key,
    required this.nomProduit,
    this.imageUrl,
    required this.quantite,
    required this.unite,
    this.emplacement,
    this.marque,
    this.categorieNom,
    this.statut = 'en_stock',
    this.backgroundColor = Colors.white,
    Color? primaryColor,
    this.textColor = const Color(0xFF2D3748),
    this.width = 160,
    this.height = 200,
    this.borderRadius = 16.0,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.padding = const EdgeInsets.all(12.0),
    this.showGlow = false,
    this.datePeremption,
    this.isActif = true,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<ModelStockProduitYedie> createState() => _ModelStockProduitYedieState();
}

class _ModelStockProduitYedieState extends State<ModelStockProduitYedie>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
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

  Color get statutColor {
    switch (widget.statut) {
      case 'rupture':
        return Colors.red;
      case 'alerte':
        return Colors.orange;
      case 'perime':
        return Colors.purple;
      case 'inactif':
        return Colors.grey;
      default:
        return Colors.green;
    }
  }

  String get statutLabel {
    switch (widget.statut) {
      case 'rupture':
        return 'RUPTURE';
      case 'alerte':
        return 'ALERTE';
      case 'perime':
        return 'PÉRIMÉ';
      case 'inactif':
        return 'INACTIF';
      default:
        return 'EN STOCK';
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  color: widget.backgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      spreadRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                    if (_isHovered)
                      BoxShadow(
                        color: widget.primaryColor.withOpacity(0.15),
                        blurRadius: 12,
                        spreadRadius: 1,
                        offset: const Offset(0, 4),
                      ),
                  ],
                  border: Border.all(
                    color: _isHovered 
                        ? widget.primaryColor.withOpacity(0.3)
                        : Colors.grey.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  child: Stack(
                    children: [
                      // Overlay d'inactivité
                      if (!widget.isActif)
                        Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                          ),
                        ),

                      // Contenu principal
                      Padding(
                        padding: widget.padding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header avec badge statut et menu
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Badge de statut
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statutColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    statutLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),

                                // Menu contextuel
                                if (widget.showMenu) _buildMenu(context),
                              ],
                            ),

                            const SizedBox(height: 8),

                            // Section image du produit
                            Expanded(
                              flex: 2,
                              child: Center(
                                child: _buildProductImage(),
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Section informations
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Nom du produit avec marque
                                  Text(
                                    widget.marque != null && widget.marque!.isNotEmpty
                                        ? '${widget.marque} ${widget.nomProduit}'
                                        : widget.nomProduit,
                                    style: TextStyle(
                                      color: widget.textColor,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      height: 1.2,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),

                                  const SizedBox(height: 6),

                                  // Quantité en stock (mise en évidence)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: widget.primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: widget.primaryColor.withOpacity(0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.inventory_outlined,
                                          size: 14,
                                          color: widget.primaryColor,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${widget.quantite}',
                                          style: TextStyle(
                                            color: widget.primaryColor,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          widget.unite,
                                          style: TextStyle(
                                            color: widget.primaryColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const Spacer(),

                                  // Emplacement si disponible
                                  if (widget.emplacement != null) ...[
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 12,
                                          color: widget.textColor.withOpacity(0.6),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            widget.emplacement!,
                                            style: TextStyle(
                                              color: widget.textColor.withOpacity(0.7),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w400,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                  ],

                                  // Catégorie si disponible
                                  if (widget.categorieNom != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        widget.categorieNom!,
                                        style: const TextStyle(
                                          color: Colors.blue,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Indicateur de péremption si proche
                      if (widget.datePeremption != null && _isProchePerimp())
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.orange.withOpacity(0.5),
                                  blurRadius: 4,
                                  spreadRadius: 1,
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
          );
        },
      ),
    );
  }

  Widget _buildProductImage() {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: widget.primaryColor.withOpacity(0.05),
        border: Border.all(
          color: widget.primaryColor.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: widget.imageUrl != null && widget.imageUrl!.isNotEmpty
            ? Image.network(
                widget.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildPlaceholderImage();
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
      child: Icon(
        Icons.inventory_2_outlined,
        size: 24,
        color: widget.primaryColor.withOpacity(0.6),
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Options du produit',
      icon: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.8),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(
          Icons.more_vert_rounded,
          size: 14,
          color: widget.primaryColor,
        ),
      ),
      onSelected: (String action) {
        if (widget.onMenuTap != null) {
          widget.onMenuTap!(action);
        }
      },
      itemBuilder: (BuildContext context) => [
        PopupMenuItem(
          value: 'view',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.visibility_outlined, 
                  size: 16, 
                  color: Colors.blue
                ),
              ),
              const SizedBox(width: 8),
              const Text('Voir détails', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'disable',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.visibility_off_outlined, 
                  size: 16, 
                  color: Colors.orange
                ),
              ),
              const SizedBox(width: 8),
              const Text('Désactiver', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'remove',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.delete_outline, 
                  size: 16, 
                  color: Colors.red
                ),
              ),
              const SizedBox(width: 8),
              const Text('Retirer du stock', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }

  bool _isProchePerimp() {
    if (widget.datePeremption == null) return false;
    final jours = widget.datePeremption!.difference(DateTime.now()).inDays;
    return jours <= 30 && jours > 0;
  }
}*/