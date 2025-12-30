import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelProduitEcranProduit extends StatelessWidget {
  final String title;
  final String? imageUrl;
  final Widget? customImage;
  final Color overlayColor;
  final double overlayOpacity;
  final Color textColor;
  final double height;
  final double width;
  final double borderRadius;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final String tooltip;
  final bool isActif;

  const ModelProduitEcranProduit({
    Key? key,
    required this.title,
    this.imageUrl,
    this.customImage,
    this.overlayColor = Colors.white,
    this.overlayOpacity = 0.85,
    this.textColor = const Color(0xFFFF6600),
    this.height = 110,
    this.width = double.infinity,
    this.borderRadius = 8.0,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.tooltip = 'Options',
    this.isActif = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 4,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Column(
            children: [
              // Section image avec overlay - prend 70% de la hauteur
              Expanded(
                flex: 7,
                child: Stack(
                  children: [
                    // Image de fond
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      child: _buildImage(),
                    ),

                    // Overlay
                    Container(
                      width: double.infinity,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            overlayColor.withOpacity(overlayOpacity - 0.2),
                            overlayColor.withOpacity(overlayOpacity),
                          ],
                        ),
                      ),
                    ),

                    // Badge inactif
                    if (!isActif)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.shade800.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Inactif",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                    // Menu
                    if (showMenu)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: _buildMenu(context),
                      ),
                  ],
                ),
              ),

              // Section texte - prend 30% de la hauteur
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      title.toUpperCase(),
                      style: TextStyle(
                        color: textColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        height: 1.1,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (customImage != null) {
      return customImage!;
    }

    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Colors.grey.shade200,
          child: const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.grey.shade200,
          child: Icon(
            Icons.image_not_supported_outlined,
            size: 24,
            color: Colors.grey.shade400,
          ),
        ),
      );
    }

    return Container(
      color: Colors.grey.shade200,
      child: Icon(
        Icons.inventory_2_outlined,
        size: 24,
        color: Colors.grey.shade400,
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return Container(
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
      child: PopupMenuButton<String>(
        tooltip: tooltip,
        icon: const Icon(
          Icons.more_vert,
          size: 16,
          color: AppColors.vert,
        ),
        offset: const Offset(0, 24),
        onSelected: (String value) {
          if (onMenuTap != null) {
            onMenuTap!(value);
          }
        },
        itemBuilder: (BuildContext context) => [
          PopupMenuItem(
            value: 'edit',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.vert,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Modifier',
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: 'toggle_status',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isActif
                        ? Colors.red.withOpacity(0.1)
                        : Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(
                    isActif
                        ? Icons.do_not_disturb_alt
                        : Icons.check_circle_outline,
                    color: isActif ? Colors.red : Colors.green,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  isActif ? 'Désactiver' : 'Activer',
                  style: TextStyle(
                    color: isActif ? Colors.red : Colors.green,
                    fontSize: 13,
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
