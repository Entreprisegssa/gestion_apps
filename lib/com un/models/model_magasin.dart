import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelMagasin extends StatelessWidget {
  final String nom;
  final String type;
  final int nombreEmployes;
  final String ville;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool isSelected;
  final String tooltip;
  final bool isActive;
  
  // === NOUVEAUX PARAMÈTRES OPTIONNELS ===
  final bool? showProductsBadge;
  final Color? categoryColor;
  final IconData? categoryIcon;

  const ModelMagasin({
    Key? key,
    required this.nom,
    required this.type,
    required this.nombreEmployes,
    required this.ville,
    this.onTap,
    this.onMenuTap,
    this.isSelected = false,
    this.tooltip = 'Options',
    this.isActive = true,
    // Nouveaux paramètres optionnels pour la personnalisation
    this.showProductsBadge,
    this.categoryColor,
    this.categoryIcon,
  }) : super(key: key);

  // === CONFIGURATION DES 5 TYPES D'ÉTABLISSEMENTS ===
  Map<String, dynamic> getTypeConfig() {
    switch (type.toLowerCase()) {
      // ===== MAGASINS AVEC VENTE (initialisent les produits) =====
      case 'magasin principal':
        return {
          'color': const Color(0xFF1B5E20), // Vert foncé professionnel
          'icon': Icons.business,
          'gradient': [const Color(0xFF2E7D32), const Color(0xFF1B5E20)],
          'badge': 'SIÈGE',
          'badgeColor': const Color(0xFF0D4714),
          'description': 'Siège • Gestion complète • Toutes opérations',
          'category': 'magasin',
          'hasProducts': true,
          'priority': 1, // Priorité la plus élevée
        };
      
      case 'magasin central':
        return {
          'color': const Color(0xFF2E7D32), // Vert moyen
          'icon': Icons.storefront,
          'gradient': [const Color(0xFF4CAF50), const Color(0xFF2E7D32)],
          'badge': 'HUB',
          'badgeColor': const Color(0xFF1B5E20),
          'description': 'Hub régional • Distribution • Vente détail',
          'category': 'magasin',
          'hasProducts': true,
          'priority': 2,
        };
      
      case 'sous magasin':
        return {
          'color': const Color(0xFF4CAF50), // Vert clair
          'icon': Icons.store,
          'gradient': [const Color(0xFF66BB6A), const Color(0xFF4CAF50)],
          'badge': 'POINT VENTE',
          'badgeColor': const Color(0xFF2E7D32),
          'description': 'Point de vente local • Vente directe',
          'category': 'magasin',
          'hasProducts': true,
          'priority': 3,
        };
      
      // ===== ENTREPÔTS DE STOCKAGE (n'initialisent PAS les produits) =====
      case 'entrepôt de stockage':
        return {
          'color': const Color(0xFF37474F), // Gris bleu foncé
          'icon': Icons.warehouse,
          'gradient': [const Color(0xFF546E7A), const Color(0xFF37474F)],
          'badge': 'LOCATION',
          'badgeColor': const Color(0xFF263238),
          'description': 'Stockage • Location d\'espace • Entreposage',
          'category': 'entrepot',
          'hasProducts': false,
          'priority': 4,
        };
      
      case 'entrepôt d\'export':
        return {
          'color': const Color(0xFF1565C0), // Bleu professionnel
          'icon': Icons.local_shipping,
          'gradient': [const Color(0xFF1976D2), const Color(0xFF1565C0)],
          'badge': 'EXPORT',
          'badgeColor': const Color(0xFF0D47A1),
          'description': 'Stockage interne • Export international',
          'category': 'entrepot',
          'hasProducts': false,
          'priority': 5,
        };
      
      default:
        return {
          'color': Colors.grey.shade600,
          'icon': Icons.help_outline,
          'gradient': [Colors.grey.shade500, Colors.grey.shade600],
          'badge': 'INCONNU',
          'badgeColor': Colors.grey.shade700,
          'description': 'Type d\'établissement non reconnu',
          'category': 'autre',
          'hasProducts': false,
          'priority': 99,
        };
    }
  }

  // Méthode pour vérifier si ce type nécessite l'initialisation des produits
  bool shouldInitializeProducts() {
    final config = getTypeConfig();
    return config['hasProducts'] == true;
  }

  // Méthode pour obtenir la couleur de catégorie (utilise le paramètre ou la config)
  Color getEffectiveCategoryColor() {
    if (categoryColor != null) return categoryColor!;
    final config = getTypeConfig();
    return _getCategoryColorFromConfig(config['category']);
  }

  // Méthode pour obtenir l'icône de catégorie (utilise le paramètre ou la config)
  IconData getEffectiveCategoryIcon() {
    if (categoryIcon != null) return categoryIcon!;
    final config = getTypeConfig();
    return _getCategoryIconFromConfig(config['category']);
  }

  // Méthode pour déterminer si on doit afficher le badge produits
  bool shouldShowProductsBadge() {
    if (showProductsBadge != null) return showProductsBadge!;
    return shouldInitializeProducts();
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;
    
    final double iconSize = isSmallScreen ? 18.0 : 22.0;
    final double fontSize = isSmallScreen ? 11.0 : 12.0;
    final double headingFontSize = isSmallScreen ? 13.0 : 15.0;
    final double padding = isSmallScreen ? 8.0 : 12.0;
    final double borderRadius = isSmallScreen ? 12.0 : 16.0;
    
    final typeConfig = getTypeConfig();
    final Color primaryColor = isActive ? typeConfig['color'] : Colors.grey.shade500;
    final List<Color> gradientColors = isActive 
        ? typeConfig['gradient'].cast<Color>()
        : [Colors.grey.shade400, Colors.grey.shade500];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: 140,
          maxHeight: 200,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: isSelected 
                ? Colors.blue.shade600 
                : primaryColor.withOpacity(0.2),
            width: isSelected ? 2.5 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // En-tête avec gradient et badge
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradientColors,
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(borderRadius),
                  topRight: Radius.circular(borderRadius),
                ),
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: EdgeInsets.symmetric(
                vertical: padding * 0.6,
                horizontal: padding,
              ),
              child: Row(
                children: [
                  // Icône du type
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      typeConfig['icon'],
                      color: Colors.white,
                      size: iconSize * 0.8,
                    ),
                  ),
                  const SizedBox(width: 6),
                  
                  // Type et badge
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          type,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: headingFontSize,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              // Badge principal
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: typeConfig['badgeColor'],
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  typeConfig['badge'],
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: fontSize * 0.75,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              
                              // Badge "Avec produits" si applicable
                              if (shouldShowProductsBadge()) ...[
                                const SizedBox(width: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(2),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.3),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.inventory,
                                        color: Colors.white,
                                        size: fontSize * 0.65,
                                      ),
                                      const SizedBox(width: 1),
                                      Text(
                                        'PRODUITS',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: fontSize * 0.6,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Menu contextuel
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    tooltip: tooltip,
                    icon: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Icon(
                        Icons.more_vert,
                        color: Colors.white,
                        size: iconSize * 0.7,
                      ),
                    ),
                    onSelected: onMenuTap,
                    itemBuilder: (context) => [
                      _buildMenuItem('edit', 'Modifier', Icons.edit, AppColors.vert),
                      _buildMenuItem(
                        isActive ? 'block' : 'activate',
                        isActive ? 'Désactiver' : 'Activer',
                        isActive ? Icons.block : Icons.check_circle,
                        isActive ? Colors.orange : Colors.green,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Contenu principal
            Expanded(
              child: ClipRect(
                child: Padding(
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Nom du magasin/entrepôt
                      Text(
                        nom,
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: headingFontSize + 1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      
                      const SizedBox(height: 6),
                      
                      // Étiquette descriptive
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: primaryColor.withOpacity(0.3),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          typeConfig['description'],
                          style: TextStyle(
                            fontSize: fontSize * 0.85,
                            color: primaryColor,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                      
                      // Informations
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Ville
                              _buildInfoRow(
                                Icons.location_on_outlined,
                                ville,
                                primaryColor,
                                iconSize,
                                fontSize,
                              ),
                              
                              const SizedBox(height: 4),
                              
                              // Employés
                              _buildInfoRow(
                                Icons.people_outline,
                                'Employés ($nombreEmployes)',
                                primaryColor,
                                iconSize,
                                fontSize,
                              ),
                              
                              // Badge de catégorie
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: getEffectiveCategoryColor().withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: getEffectiveCategoryColor().withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      getEffectiveCategoryIcon(),
                                      size: 12,
                                      color: getEffectiveCategoryColor(),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      _getCategoryLabel(typeConfig['category']),
                                      style: TextStyle(
                                        color: getEffectiveCategoryColor(),
                                        fontSize: fontSize * 0.85,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    
                                    // Indicateur initialisation produits
                                    if (shouldInitializeProducts()) ...[
                                      const SizedBox(width: 4),
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: Colors.green,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              
                              // Badge de statut inactif
                              if (!isActive) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: Colors.red.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.pause_circle_outline,
                                        size: 12,
                                        color: Colors.red,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        "Désactivé",
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: fontSize * 0.85,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String text,
    Color color,
    double iconSize,
    double fontSize,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Icon(
            icon,
            color: color,
            size: iconSize * 0.65,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              color: isActive ? Colors.black87 : Colors.grey,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  PopupMenuItem<String> _buildMenuItem(
    String value,
    String text,
    IconData icon,
    Color color,
  ) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              icon,
              color: color,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: value == 'delete' ? Colors.red : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // === MÉTHODES UTILITAIRES POUR LES CATÉGORIES ===
  
  Color _getCategoryColorFromConfig(String category) {
    switch (category) {
      case 'magasin':
        return Colors.green.shade600;
      case 'entrepot':
        return Colors.blue.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  IconData _getCategoryIconFromConfig(String category) {
    switch (category) {
      case 'magasin':
        return Icons.point_of_sale;
      case 'entrepot':
        return Icons.inventory_2;
      default:
        return Icons.help_outline;
    }
  }

  String _getCategoryLabel(String category) {
    switch (category) {
      case 'magasin':
        return 'Vente';
      case 'entrepot':
        return 'Stockage';
      default:
        return 'Standard';
    }
  }

  // === MÉTHODES UTILITAIRES PUBLIQUES ===
  
  /// Obtenir la priorité de l'établissement (pour le tri)
  int getPriority() {
    final config = getTypeConfig();
    return config['priority'] ?? 99;
  }

  /// Vérifier si l'établissement est un magasin (avec vente)
  bool isMagasin() {
    final config = getTypeConfig();
    return config['category'] == 'magasin';
  }

  /// Vérifier si l'établissement est un entrepôt (stockage)
  bool isEntrepot() {
    final config = getTypeConfig();
    return config['category'] == 'entrepot';
  }

  /// Obtenir le nom de la catégorie
  String getCategoryName() {
    final config = getTypeConfig();
    return config['category'] ?? 'autre';
  }
}