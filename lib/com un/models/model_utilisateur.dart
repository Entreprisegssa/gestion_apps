import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ModelUtilisateur extends StatefulWidget {
  final String nom;
  final String? photoUrl;
  final Widget? customPhoto;
  final bool estEnLigne;
  final bool estInterne;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final double borderRadius;
  final double height;
  final String tooltip;
  final Widget? indicateurStatut;
  final bool estActif;
  final bool isNetworkImage;
  final String? ville;
  final String? telephone;

  const ModelUtilisateur({
    Key? key,
    required this.nom,
    this.photoUrl,
    this.customPhoto,
    this.estEnLigne = true,
    this.estInterne = false,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.borderRadius = 16.0,
    this.height = 120.0,
    this.tooltip = 'Options',
    this.indicateurStatut,
    this.estActif = true,
    this.isNetworkImage = true,
    this.ville,
    this.telephone,
  }) : super(key: key);

  @override
  State<ModelUtilisateur> createState() => _ModelUtilisateurState();
}

class _ModelUtilisateurState extends State<ModelUtilisateur>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  // Couleurs principales pour l'interface
  static const Color primaryColor = Color(0xFF4CAF50);
  static const Color lightColor = Color(0xFFE8F5E8);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.98,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _controller.reverse();
    if (widget.onTap != null) {
      widget.onTap!();
    }
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GestureDetector(
            onTapDown: _onTapDown,
            onTapUp: _onTapUp,
            onTapCancel: _onTapCancel,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Déterminer le type d'appareil
                final width = constraints.maxWidth;
                final isMobile = width < 600;
                final isTablet = width >= 600 && width < 1024;
                final isDesktop = width >= 1024;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    boxShadow: [
                      BoxShadow(
                        color: _isPressed
                            ? primaryColor.withOpacity(0.3)
                            : Colors.black.withOpacity(0.05),
                        blurRadius: _isPressed ? 20 : 12,
                        offset: Offset(0, _isPressed ? 8 : 4),
                        spreadRadius: _isPressed ? 1 : -1,
                      ),
                    ],
                    border: Border.all(
                      color: _isPressed
                          ? primaryColor.withOpacity(0.4)
                          : Colors.grey.withOpacity(0.08),
                      width: _isPressed ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Section gauche - Avatar (responsive)
                      _buildLeftSection(isMobile, isTablet, isDesktop),

                      // Section droite - Informations (responsive)
                      Expanded(
                        child: _buildRightSection(isMobile, isTablet, isDesktop),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // Section gauche avec avatar (responsive)
  Widget _buildLeftSection(bool isMobile, bool isTablet, bool isDesktop) {
    // Tailles adaptatives
    double avatarContainerWidth;
    double avatarSize;
    double dotSize;
    double dotSpacing;

    if (isMobile) {
      avatarContainerWidth = widget.height * 0.7; // Plus compact sur mobile
      avatarSize = widget.height * 0.4;
      dotSize = 6;
      dotSpacing = 6;
    } else if (isTablet) {
      avatarContainerWidth = widget.height * 0.75;
      avatarSize = widget.height * 0.45;
      dotSize = 7;
      dotSpacing = 7;
    } else {
      avatarContainerWidth = widget.height * 0.8;
      avatarSize = widget.height * 0.5;
      dotSize = 8;
      dotSpacing = 8;
    }

    return Container(
      width: avatarContainerWidth,
      height: widget.height,
      decoration: BoxDecoration(
        color: lightColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(widget.borderRadius),
          bottomLeft: Radius.circular(widget.borderRadius),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Avatar principal
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: primaryColor.withOpacity(0.2),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(child: _buildProfileImage(avatarSize)),
          ),

          SizedBox(height: isMobile ? 8 : 12),

          // Indicateurs de statut
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStatusDot(
                widget.estEnLigne ? Colors.green : Colors.orange,
                widget.estEnLigne ? 'En ligne' : 'Hors ligne',
                dotSize,
              ),
              SizedBox(width: dotSpacing),
              _buildStatusDot(
                widget.estInterne ? Colors.blue : Colors.purple,
                widget.estInterne ? 'Interne' : 'Externe',
                dotSize,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Dot de statut (responsive)
  Widget _buildStatusDot(Color color, String tooltip, double size) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 4,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }

  // Section droite avec informations (responsive)
  Widget _buildRightSection(bool isMobile, bool isTablet, bool isDesktop) {
    // Paddings adaptatifs
    double horizontalPadding = isMobile ? 12 : (isTablet ? 14 : 16);
    double verticalPadding = isMobile ? 10 : (isTablet ? 12 : 14);

    // Tailles de police adaptatives
    double nomFontSize = isMobile ? 14 : (isTablet ? 15 : 16);
    double badgeFontSize = isMobile ? 9 : 10;
    double chipFontSize = isMobile ? 9 : 10;
    double contactFontSize = isMobile ? 10 : 11;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Ligne du haut - Nom et menu
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.nom.toUpperCase(),
                      style: TextStyle(
                        color: Colors.grey[800],
                        fontWeight: FontWeight.bold,
                        fontSize: nomFontSize,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: isMobile ? 3 : 4),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 6 : 8,
                        vertical: isMobile ? 2 : 3,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: primaryColor.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_outline,
                            color: primaryColor,
                            size: isMobile ? 10 : 12,
                          ),
                          SizedBox(width: isMobile ? 3 : 4),
                          Text(
                            'UTILISATEUR',
                            style: TextStyle(
                              color: primaryColor,
                              fontSize: badgeFontSize,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.showMenu)
                _buildActionMenu(isMobile)
              else
                _buildStatusIndicator(isMobile),
            ],
          ),

          SizedBox(height: isMobile ? 6 : 8),

          // Ligne du milieu - Statuts (responsive wrap)
          if (isMobile)
            // Sur mobile: affichage vertical compact
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCompactChip(
                  icon: widget.estEnLigne ? Icons.wifi : Icons.wifi_off,
                  label: widget.estEnLigne ? 'En ligne' : 'Hors ligne',
                  color: widget.estEnLigne ? Colors.green : Colors.orange,
                  fontSize: chipFontSize,
                  isMobile: isMobile,
                ),
                const SizedBox(height: 4),
                _buildCompactChip(
                  icon: widget.estInterne ? Icons.business : Icons.public,
                  label: widget.estInterne ? 'Interne' : 'Externe',
                  color: widget.estInterne ? Colors.blue : Colors.purple,
                  fontSize: chipFontSize,
                  isMobile: isMobile,
                ),
              ],
            )
          else
            // Sur tablet et desktop: affichage horizontal
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildCompactChip(
                  icon: widget.estEnLigne ? Icons.wifi : Icons.wifi_off,
                  label: widget.estEnLigne ? 'En ligne' : 'Hors ligne',
                  color: widget.estEnLigne ? Colors.green : Colors.orange,
                  fontSize: chipFontSize,
                  isMobile: isMobile,
                ),
                _buildCompactChip(
                  icon: widget.estInterne ? Icons.business : Icons.public,
                  label: widget.estInterne ? 'Interne' : 'Externe',
                  color: widget.estInterne ? Colors.blue : Colors.purple,
                  fontSize: chipFontSize,
                  isMobile: isMobile,
                ),
              ],
            ),

          SizedBox(height: isMobile ? 6 : 8),

          // Ligne du bas - Contacts et statut compte
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.ville != null || widget.telephone != null)
                _buildContactInfo(contactFontSize, isMobile),

              if (widget.indicateurStatut != null) ...[
                SizedBox(height: isMobile ? 6 : 8),
                widget.indicateurStatut!,
              ],

              if (!widget.estActif) ...[
                SizedBox(height: isMobile ? 6 : 8),
                _buildInactiveAccountBanner(isMobile),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // Chip compact (responsive)
  Widget _buildCompactChip({
    required IconData icon,
    required String label,
    required Color color,
    required double fontSize,
    required bool isMobile,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 6 : 8,
        vertical: isMobile ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: isMobile ? 10 : 12),
          SizedBox(width: isMobile ? 3 : 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: fontSize,
            ),
          ),
        ],
      ),
    );
  }

  // Informations de contact (responsive)
  Widget _buildContactInfo(double fontSize, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.ville != null)
          _buildContactRow(
            icon: Icons.location_on_outlined,
            text: widget.ville!,
            fontSize: fontSize,
            isMobile: isMobile,
          ),
        if (widget.telephone != null) ...[
          if (widget.ville != null) SizedBox(height: isMobile ? 3 : 4),
          _buildContactRow(
            icon: Icons.phone_outlined,
            text: widget.telephone!,
            fontSize: fontSize,
            isMobile: isMobile,
          ),
        ],
      ],
    );
  }

  Widget _buildContactRow({
    required IconData icon,
    required String text,
    required double fontSize,
    required bool isMobile,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey[600], size: isMobile ? 10 : 12),
        SizedBox(width: isMobile ? 3 : 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: fontSize,
              fontWeight: FontWeight.w400,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // Bannière compte inactif (responsive)
  Widget _buildInactiveAccountBanner(bool isMobile) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 6 : 8,
        vertical: isMobile ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.block, color: Colors.red[600], size: isMobile ? 10 : 12),
          SizedBox(width: isMobile ? 3 : 4),
          Text(
            'COMPTE BLOQUÉ',
            style: TextStyle(
              color: Colors.red[600],
              fontWeight: FontWeight.bold,
              fontSize: isMobile ? 9 : 10,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  // Menu d'actions (responsive)
  Widget _buildActionMenu(bool isMobile) {
    return PopupMenuButton<String>(
      tooltip: widget.tooltip,
      icon: Container(
        width: isMobile ? 28 : 32,
        height: isMobile ? 28 : 32,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.more_vert,
          color: Colors.grey[600],
          size: isMobile ? 16 : 18,
        ),
      ),
      onSelected: (value) {
        if (widget.onMenuTap != null) {
          widget.onMenuTap!(value);
        }
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => [
        _buildPopupMenuItem(
          'edit',
          'Modifier',
          Icons.edit_outlined,
          primaryColor,
          isMobile,
        ),
        const PopupMenuDivider(),
        if (widget.estActif)
          _buildPopupMenuItem(
            'block',
            'Bloquer',
            Icons.block_outlined,
            Colors.orange[700]!,
            isMobile,
          )
        else
          _buildPopupMenuItem(
            'activate',
            'Activer',
            Icons.check_circle_outline,
            Colors.green,
            isMobile,
          ),
        const PopupMenuDivider(),
        _buildPopupMenuItem(
          'delete',
          'Supprimer',
          Icons.delete_outline,
          Colors.red,
          isMobile,
        ),
      ],
    );
  }

  PopupMenuItem<String> _buildPopupMenuItem(
    String value,
    String text,
    IconData icon,
    Color color,
    bool isMobile,
  ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: isMobile ? 16 : 18),
          SizedBox(width: isMobile ? 10 : 12),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w500,
              fontSize: isMobile ? 13 : 14,
            ),
          ),
        ],
      ),
    );
  }

  // Indicateur de statut simple (responsive)
  Widget _buildStatusIndicator(bool isMobile) {
    return Container(
      width: isMobile ? 10 : 12,
      height: isMobile ? 10 : 12,
      decoration: BoxDecoration(
        color: widget.estActif
            ? (widget.estEnLigne ? Colors.green : Colors.orange)
            : Colors.red,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: (widget.estActif
                    ? (widget.estEnLigne ? Colors.green : Colors.orange)
                    : Colors.red)
                .withOpacity(0.3),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }

  // Widget pour l'image de profil (responsive)
  Widget _buildProfileImage(double size) {
    // Priorité au customPhoto s'il est fourni
    if (widget.customPhoto != null) {
      return widget.customPhoto!;
    }

    if (widget.photoUrl == null || widget.photoUrl!.isEmpty) {
      return Container(
        color: Colors.white,
        child: Icon(
          Icons.person,
          color: primaryColor,
          size: size * 0.55,
        ),
      );
    }

    if (widget.isNetworkImage) {
      return CachedNetworkImage(
        imageUrl: widget.photoUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Colors.white,
          child: Center(
            child: SizedBox(
              width: size * 0.3,
              height: size * 0.3,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.white,
          child: Icon(
            Icons.person,
            color: primaryColor,
            size: size * 0.55,
          ),
        ),
      );
    } else {
      return Image.asset(
        widget.photoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.white,
          child: Icon(
            Icons.person,
            color: primaryColor,
            size: size * 0.55,
          ),
        ),
      );
    }
  }
}