import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';

class WidgetEntreeEnStockEntrepriseYedie extends StatefulWidget {
  final String numeroEntree;
  final String nomEntreprise;
  final DateTime dateEntree;
  final List<EntreeProduitYedie> produits;
  final String? fournisseur;
  final String? numeroFacture;
  final String? commentaire;
  final String saisiePar;
  final Color primaryColor;
  final Color backgroundColor;
  final double? width;  // 🆕 Maintenant optionnel
  final double? height; // 🆕 Maintenant optionnel
  final double borderRadius;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final EdgeInsetsGeometry padding;
  final bool showGlow;
  final bool isActif;
  final bool hasBeenAdjusted;

  WidgetEntreeEnStockEntrepriseYedie({
    Key? key,
    required this.numeroEntree,
    required this.nomEntreprise,
    required this.dateEntree,
    required this.produits,
    this.fournisseur,
    this.numeroFacture,
    this.commentaire,
    required this.saisiePar,
    Color? primaryColor,
    this.backgroundColor = Colors.white,
    this.width,  // 🆕 Plus de valeur par défaut
    this.height, // 🆕 Plus de valeur par défaut
    this.borderRadius = 12.0, // 🔧 Réduit pour mobile
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.padding = const EdgeInsets.all(12.0), // 🔧 Réduit pour mobile
    this.showGlow = false,
    this.isActif = true,
    this.hasBeenAdjusted = false,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<WidgetEntreeEnStockEntrepriseYedie> createState() =>
      _WidgetEntreeEnStockEntrepriseYedieState();
}

class _WidgetEntreeEnStockEntrepriseYedieState
    extends State<WidgetEntreeEnStockEntrepriseYedie>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _shadowAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _shadowAnimation = Tween<double>(begin: 4.0, end: 12.0).animate(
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

  // 🆕 DÉTECTION DU TYPE D'ÉCRAN
  DeviceType _getDeviceType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return DeviceType.mobile;
    if (width < 1024) return DeviceType.tablet;
    return DeviceType.desktop;
  }

  // 🆕 DIMENSIONS ADAPTATIVES
  double _getCardWidth(BuildContext context) {
    if (widget.width != null) return widget.width!;
    
    final screenWidth = MediaQuery.of(context).size.width;
    final deviceType = _getDeviceType(context);
    
    switch (deviceType) {
      case DeviceType.mobile:
        return screenWidth - 32; // Marges de 16px de chaque côté
      case DeviceType.tablet:
        return (screenWidth - 48) / 2; // 2 colonnes avec marges
      case DeviceType.desktop:
        return 320; // Taille fixe pour desktop
    }
  }

  double _getCardHeight(BuildContext context) {
    if (widget.height != null) return widget.height!;
    
    final deviceType = _getDeviceType(context);
    
    switch (deviceType) {
      case DeviceType.mobile:
        return 160; // Plus compact sur mobile
      case DeviceType.tablet:
        return 200; // Taille intermédiaire
      case DeviceType.desktop:
        return 240; // Taille complète
    }
  }

  // 🆕 TAILLES DE POLICE ADAPTATIVES
  double _getTitleFontSize(BuildContext context) {
    final deviceType = _getDeviceType(context);
    switch (deviceType) {
      case DeviceType.mobile: return 12;
      case DeviceType.tablet: return 13;
      case DeviceType.desktop: return 14;
    }
  }

  double _getSubtitleFontSize(BuildContext context) {
    final deviceType = _getDeviceType(context);
    switch (deviceType) {
      case DeviceType.mobile: return 10;
      case DeviceType.tablet: return 11;
      case DeviceType.desktop: return 12;
    }
  }

  double _getStatFontSize(BuildContext context) {
    final deviceType = _getDeviceType(context);
    switch (deviceType) {
      case DeviceType.mobile: return 12;
      case DeviceType.tablet: return 14;
      case DeviceType.desktop: return 15;
    }
  }

  String get _totalQuantite {
    num total = widget.produits.fold(0, (sum, produit) => sum + produit.quantite);
    return total.toStringAsFixed(0);
  }

  String get _nombreProduits {
    return widget.produits.length.toString();
  }

  String get _dateFormatee {
    return '${widget.dateEntree.day.toString().padLeft(2, '0')}/'
        '${widget.dateEntree.month.toString().padLeft(2, '0')}/'
        '${widget.dateEntree.year}';
  }

  Color get _statutColor {
    return widget.isActif ? Colors.green : Colors.grey;
  }

  String get _statutLabel {
    return widget.isActif ? 'ACTIVE' : 'INACTIVE';
  }

  Color get _borderColor {
    if (widget.hasBeenAdjusted) {
      return Colors.purple.withOpacity(0.4);
    } else if (_isHovered) {
      return widget.primaryColor.withOpacity(0.3);
    } else {
      return Colors.grey.withOpacity(0.1);
    }
  }

  double get _borderWidth {
    return widget.hasBeenAdjusted ? 2.0 : 1.0;
  }

  @override
  Widget build(BuildContext context) {
    final cardWidth = _getCardWidth(context);
    final cardHeight = _getCardHeight(context);
    final deviceType = _getDeviceType(context);
    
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
                width: cardWidth,
                height: cardHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  color: widget.backgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: _shadowAnimation.value,
                      spreadRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                    if (_isHovered || widget.showGlow)
                      BoxShadow(
                        color: widget.hasBeenAdjusted
                            ? Colors.purple.withOpacity(0.15)
                            : widget.primaryColor.withOpacity(0.15),
                        blurRadius: 16,
                        spreadRadius: 1,
                        offset: const Offset(0, 4),
                      ),
                  ],
                  border: Border.all(
                    color: _borderColor,
                    width: _borderWidth,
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

                      // 🆕 CONTENU ADAPTATIF
                      Padding(
                        padding: widget.padding,
                        child: deviceType == DeviceType.mobile
                            ? _buildMobileLayout(context)
                            : _buildTabletDesktopLayout(context),
                      ),

                      // 🆕 BADGES ET INDICATEURS ADAPTATIFS
                      if (widget.hasBeenAdjusted) 
                        _buildAdjustmentBadge(context),
                      
                      if (widget.fournisseur != null && widget.fournisseur!.isNotEmpty)
                        _buildSupplierIndicator(context),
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

  // 🆕 LAYOUT MOBILE COMPACT
  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header compact
        SizedBox(
          height: 20,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatusBadges(context),
              if (widget.showMenu) _buildCompactMenu(context),
            ],
          ),
        ),
        
        const SizedBox(height: 8),
        
        // Numéro d'entrée
        Row(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 12,
              color: widget.primaryColor,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                widget.numeroEntree,
                style: TextStyle(
                  color: widget.primaryColor,
                  fontSize: _getTitleFontSize(context),
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 4),
        
        // Entreprise
        Text(
          widget.nomEntreprise,
          style: TextStyle(
            fontSize: _getSubtitleFontSize(context),
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        
        const SizedBox(height: 8),
        
        // Stats en ligne
        Row(
          children: [
            Expanded(
              child: _buildMobileStat(
                context,
                Icons.inventory_2_outlined,
                _nombreProduits,
                'Produits',
                Colors.blue,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _buildMobileStat(
                context,
                Icons.add_shopping_cart,
                _totalQuantite,
                'Items',
                widget.primaryColor,
              ),
            ),
          ],
        ),
        
        const Spacer(),
        
        // Footer
        _buildMobileFooter(context),
      ],
    );
  }

  // 🆕 LAYOUT TABLET/DESKTOP
  Widget _buildTabletDesktopLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        SizedBox(
          height: 24,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatusBadges(context),
              if (widget.showMenu) _buildMenu(context),
            ],
          ),
        ),
        
        const SizedBox(height: 10),
        
        // Info principale
        _buildMainInfo(context),
        
        const SizedBox(height: 10),
        
        // Statistiques
        _buildStats(context),
        
        const SizedBox(height: 8),
        
        // Footer
        _buildFooter(context),
      ],
    );
  }

  Widget _buildStatusBadges(BuildContext context) {
    final deviceType = _getDeviceType(context);
    final fontSize = deviceType == DeviceType.mobile ? 7.0 : 8.0;
    
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: _statutColor,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            _statutLabel,
            style: TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        if (widget.hasBeenAdjusted && deviceType != DeviceType.mobile) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'AJUSTÉ',
              style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMainInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: widget.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 14,
                color: widget.primaryColor,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                widget.numeroEntree,
                style: TextStyle(
                  color: widget.primaryColor,
                  fontSize: _getTitleFontSize(context),
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          widget.nomEntreprise,
          style: TextStyle(
            fontSize: _getSubtitleFontSize(context),
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildStats(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context,
            Icons.inventory_2_outlined,
            _nombreProduits,
            'Produits',
            Colors.blue,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _buildStatCard(
            context,
            Icons.add_shopping_cart,
            _totalQuantite,
            'Items',
            widget.primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: _getStatFontSize(context),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStat(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 7,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 10,
              color: Colors.grey[500],
            ),
            const SizedBox(width: 3),
            Text(
              _dateFormatee,
              style: TextStyle(
                fontSize: 9,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        if (widget.saisiePar.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              widget.saisiePar,
              style: const TextStyle(
                color: Colors.green,
                fontSize: 8,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMobileFooter(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 8,
              color: Colors.grey[500],
            ),
            const SizedBox(width: 2),
            Text(
              _dateFormatee,
              style: TextStyle(
                fontSize: 8,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        if (widget.saisiePar.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              widget.saisiePar,
              style: const TextStyle(
                color: Colors.green,
                fontSize: 7,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAdjustmentBadge(BuildContext context) {
    final deviceType = _getDeviceType(context);
    final size = deviceType == DeviceType.mobile ? 8.0 : 10.0;
    final fontSize = deviceType == DeviceType.mobile ? 6.0 : 8.0;
    
    return Positioned(
      top: deviceType == DeviceType.mobile ? 4 : 6,
      right: deviceType == DeviceType.mobile ? 4 : 6,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: deviceType == DeviceType.mobile ? 4 : 6,
          vertical: deviceType == DeviceType.mobile ? 2 : 3,
        ),
        decoration: BoxDecoration(
          color: AppColors.orange,
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: AppColors.orange.withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_fix_high,
              color: Colors.white,
              size: size,
            ),
            if (deviceType != DeviceType.mobile) ...[
              const SizedBox(width: 3),
              Text(
                'AJUSTÉ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSupplierIndicator(BuildContext context) {
    final deviceType = _getDeviceType(context);
    
    return Positioned(
      bottom: deviceType == DeviceType.mobile ? 4 : 6,
      left: deviceType == DeviceType.mobile ? 4 : 6,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: _getCardWidth(context) * 0.6,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: deviceType == DeviceType.mobile ? 3 : 4,
          vertical: deviceType == DeviceType.mobile ? 1 : 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: AppColors.orange.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_outline,
              size: deviceType == DeviceType.mobile ? 6 : 8,
              color: AppColors.orange,
            ),
            const SizedBox(width: 2),
            Flexible(
              child: Text(
                widget.fournisseur!,
                style: TextStyle(
                  color: AppColors.orange,
                  fontSize: deviceType == DeviceType.mobile ? 6 : 7,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactMenu(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Options',
      icon: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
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
          value: 'details',
          child: Row(
            children: [
              Icon(Icons.visibility_outlined, size: 14, color: Colors.blue),
              const SizedBox(width: 6),
              const Text('Détails', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'ajustement',
          child: Row(
            children: [
              Icon(
                widget.hasBeenAdjusted ? Icons.auto_fix_high : Icons.edit_outlined,
                size: 14,
                color: widget.hasBeenAdjusted ? AppColors.orange : Colors.green,
              ),
              const SizedBox(width: 6),
              const Text('Ajuster', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'cancel',
          child: Row(
            children: [
              const Icon(Icons.cancel_outlined, size: 14, color: Colors.red),
              const SizedBox(width: 6),
              const Text('Annuler', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenu(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Options de l\'entrée',
      icon: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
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
      onSelected: (String action) {
        if (widget.onMenuTap != null) {
          widget.onMenuTap!(action);
        }
      },
      itemBuilder: (BuildContext context) => [
        PopupMenuItem(
          value: 'details',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.visibility_outlined, size: 16, color: Colors.blue),
              ),
              const SizedBox(width: 8),
              const Text('Voir détails', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'ajustement',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: widget.hasBeenAdjusted
                      ? AppColors.orange.withOpacity(0.1)
                      : Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  widget.hasBeenAdjusted ? Icons.auto_fix_high : Icons.edit_outlined,
                  size: 16,
                  color: widget.hasBeenAdjusted ? AppColors.orange : Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              const Text('Ajuster', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'cancel',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.cancel_outlined, size: 18, color: Colors.red),
              ),
              const SizedBox(width: 8),
              const Text('Annuler', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}

// 🆕 ENUM POUR LES TYPES D'ÉCRAN
enum DeviceType { mobile, tablet, desktop }