import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelFournisseur extends StatelessWidget {
  final String nom;
  final String pays;
  final String numero;
  final String? logoUrl;
  final bool estActif;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final double height;
  final double borderRadius;
  final bool isNetworkImage; // Nouvel attribut pour indiquer si le logo provient du réseau

  const ModelFournisseur({
    Key? key,
    required this.nom,
    required this.pays,
    required this.numero,
    this.logoUrl,
    this.estActif = true,
    this.onTap,
    this.onMenuTap,
    this.height = 100.0,
    this.borderRadius = 8.0,
    this.isNetworkImage = true, // Par défaut, on considère que l'image provient du réseau
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = MediaQuery.of(context).size.width < 600;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.blanc,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            // Logo avec badge d'état
            Stack(
              children: [
                // Logo optimisé du fournisseur
                _buildOptimizedLogo(isSmallScreen),
                
                // Badge d'état actif/inactif
                Positioned(
                  top: 4,
                  right: 4,
                  child: Tooltip(
                    message: estActif ? 'Fournisseur actif' : 'Fournisseur inactif',
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: estActif ? Colors.green : Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.blanc,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Informations du fournisseur
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Nom du fournisseur
                    Tooltip(
                      message: nom,
                      child: Text(
                        nom,
                        style: TextStyle(
                          fontSize: isSmallScreen ? 14 : 16,
                          fontWeight: FontWeight.w500,
                          color: estActif ? Colors.black87 : Colors.black54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Pays avec tooltip
                    _buildInfoRow(
                      context,
                      Icons.location_on_outlined,
                      pays,
                      'Localisation: $pays',
                      isSmallScreen,
                    ),

                    const SizedBox(height: 2),

                    // Numéro avec tooltip
                    _buildInfoRow(
                      context,
                      Icons.phone_outlined,
                      numero,
                      'Contact: $numero',
                      isSmallScreen,
                    ),
                  ],
                ),
              ),
            ),

            // Menu contextuel
            if (onMenuTap != null) _buildMenuContextuel(context, isSmallScreen),
          ],
        ),
      ),
    );
  }

  // Widget pour afficher le logo optimisé
  Widget _buildOptimizedLogo(bool isSmallScreen) {
    final containerSize = height - 16; // Tenir compte de la marge (8*2)
    
    // Container de base pour le logo
    return Container(
      width: height,
      height: height,
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: _buildLogoContent(containerSize, isSmallScreen),
    );
  }

  // Contenu du logo avec gestion de l'image
  Widget _buildLogoContent(double size, bool isSmallScreen) {
    // Si pas de logo, afficher l'icône par défaut
    if (logoUrl == null || logoUrl!.isEmpty) {
      return Center(
        child: Icon(
          Icons.business,
          size: isSmallScreen ? 24 : 30,
          color: Colors.grey.shade400,
        ),
      );
    }

    // Si c'est une image locale
    if (!isNetworkImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          logoUrl!,
          fit: BoxFit.contain,
          width: size,
          height: size,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.broken_image,
            size: isSmallScreen ? 24 : 30,
            color: Colors.grey.shade400,
          ),
        ),
      );
    }
    
    // Pour les images réseau, utiliser CachedNetworkImage
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CachedNetworkImage(
        imageUrl: logoUrl!,
        fit: BoxFit.contain,
        width: size,
        height: size,
        
        // Placeholder pendant le chargement
        placeholder: (context, url) => Center(
          child: SizedBox(
            width: isSmallScreen ? 20 : 24,
            height: isSmallScreen ? 20 : 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.grey.shade400),
            ),
          ),
        ),
        
        // Widget d'erreur
        errorWidget: (context, url, error) => Icon(
          Icons.broken_image,
          size: isSmallScreen ? 24 : 30,
          color: Colors.grey.shade400,
        ),
        
        // Optimisations
        fadeInDuration: const Duration(milliseconds: 150),
        fadeOutDuration: const Duration(milliseconds: 150),
        memCacheWidth: isSmallScreen ? 150 : 200,
        memCacheHeight: isSmallScreen ? 150 : 200,
      ),
    );
  }

  // Widget d'informations (pays ou numéro)
  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String text,
    String tooltip,
    bool isSmallScreen,
  ) {
    return Tooltip(
      message: tooltip,
      child: Row(
        children: [
          Icon(
            icon,
            size: isSmallScreen ? 12 : 14,
            color: estActif ? Colors.grey.shade600 : Colors.grey.shade400,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: isSmallScreen ? 12 : 13,
                color: estActif ? Colors.grey.shade600 : Colors.grey.shade400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // Menu contextuel amélioré
  Widget _buildMenuContextuel(BuildContext context, bool isSmallScreen) {
    return PopupMenuButton<String>(
      tooltip: 'Options du fournisseur',
      icon: Tooltip(
        message: 'Actions',
        child: Container(
          padding: isSmallScreen ? const EdgeInsets.all(6) : const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.grey.shade100,
          ),
          child: Icon(
            Icons.more_vert,
            size: isSmallScreen ? 18 : 20,
            color: estActif ? Colors.grey.shade600 : Colors.grey.shade400,
          ),
        ),
      ),
      offset: const Offset(0, 40),
      onSelected: onMenuTap,
      itemBuilder: (BuildContext context) => [
        _buildMenuItem(
          'modifier',
          'Modifier',
          Icons.edit,
          Colors.blue,
          isSmallScreen,
        ),
        
        _buildMenuItem(
          'changer_statut',
          estActif ? 'Désactiver' : 'Activer',
          estActif ? Icons.toggle_off : Icons.toggle_on,
          estActif ? Colors.orange : Colors.green,
          isSmallScreen,
        ),
        
        _buildMenuItem(
          'supprimer',
          'Supprimer',
          Icons.delete,
          Colors.red,
          isSmallScreen,
        ),
      ],
    );
  }
  
  // Élément du menu
  PopupMenuItem<String> _buildMenuItem(
    String value,
    String label,
    IconData icon,
    Color color,
    bool isSmallScreen,
  ) {
    return PopupMenuItem(
      value: value,
      height: isSmallScreen ? 40 : 46,
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 8 : 12,
        vertical: isSmallScreen ? 4 : 6,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: color,
            size: isSmallScreen ? 18 : 20,
          ),
          SizedBox(width: isSmallScreen ? 6 : 8),
          Text(
            label,
            style: TextStyle(
              fontSize: isSmallScreen ? 13 : 14,
            ),
          ),
        ],
      ),
    );
  }
}