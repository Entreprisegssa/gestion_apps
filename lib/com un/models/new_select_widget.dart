import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class SelectionTypeAvecOptions extends StatelessWidget {
  final String? selectedType;
  final Function(String) onTypeSelected;
  final String hint;
  final String title;
  final String subtitle;
  final String instructionText;
  final IconData headerIcon;
  final List<Map<String, dynamic>> optionsConfig;
  final EdgeInsetsGeometry padding;

  const SelectionTypeAvecOptions({
    Key? key,
    required this.selectedType,
    required this.onTypeSelected,
    required this.optionsConfig,
    this.hint = 'Sélectionner une option',
    this.title = 'Sélection',
    this.subtitle = 'Aucune sélection',
    this.instructionText =
        'Choisissez l\'option qui correspond à vos besoins :',
    this.headerIcon = Icons.category_outlined,
    this.padding = const EdgeInsets.all(8.0),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selectedType != null
              ? AppColors.orange.withOpacity(0.3)
              : Colors.grey[300]!,
          width: selectedType != null ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // En-tête avec titre conditionnel
          if (title.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                border: Border(
                  bottom: BorderSide(color: Colors.grey[200]!, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(headerIcon, color: AppColors.orange, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          selectedType ?? subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            color: selectedType != null
                                ? AppColors.orange
                                : Colors.grey[600],
                            fontWeight: selectedType != null
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down,
                      color: Colors.grey[600], size: 18),
                ],
              ),
            ),

          // Liste des options
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (instructionText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      instructionText,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[700],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),

                // Liste simple sans GridView
                ...optionsConfig
                    .map((config) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _buildSimpleOptionCard(config, screenWidth),
                        ))
                    .toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleOptionCard(
      Map<String, dynamic> config, double screenWidth) {
    final bool isSelected = selectedType == config['type'];
    final Color primaryColor = config['color'] ?? Colors.grey;
    final List<Color> gradientColors =
        config['gradient']?.cast<Color>() ?? [primaryColor, primaryColor];
    final String category = config['category'] ?? 'autre';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onTypeSelected(config['type']),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors:
                        gradientColors.map((c) => c.withOpacity(0.1)).toList(),
                  )
                : null,
            color: isSelected ? null : Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? primaryColor : Colors.grey[300]!,
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              // Icône
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: gradientColors,
                        )
                      : null,
                  color: isSelected ? null : primaryColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  config['icon'] ?? Icons.help_outline,
                  color: isSelected ? Colors.white : primaryColor,
                  size: 20,
                ),
              ),

              const SizedBox(width: 12),

              // Contenu principal
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Titre
                    Text(
                      config['type'] ?? 'Option',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? primaryColor : Colors.black87,
                      ),
                    ),

                    // Description
                    if (config['description'] != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        config['description'],
                        style: TextStyle(
                          fontSize: 10,
                          color: isSelected
                              ? primaryColor.withOpacity(0.8)
                              : Colors.grey[600],
                        ),
                      ),
                    ],

                    const SizedBox(height: 4),

                    // Badges
                    Row(
                      children: [
                        // Badge de catégorie (seulement magasin maintenant)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green[100],
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: Colors.green[300]!,
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.point_of_sale,
                                size: 8,
                                color: Colors.green[600],
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Vente',
                                style: TextStyle(
                                  color: Colors.green[600],
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Badge principal
                        if (config['badge'] != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? primaryColor
                                  : primaryColor.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              config['badge'],
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : primaryColor,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Badge de sélection
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? primaryColor : Colors.grey[400]!,
                    width: 2,
                  ),
                  color: isSelected ? primaryColor : Colors.transparent,
                ),
                child: isSelected
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget spécialisé pour les magasins (3 types uniquement)
class SelectionTypeMagasin extends StatelessWidget {
  final String? selectedType;
  final Function(String) onTypeSelected;
  final String hint;
  final EdgeInsetsGeometry padding;

  const SelectionTypeMagasin({
    Key? key,
    required this.selectedType,
    required this.onTypeSelected,
    this.hint = 'Sélectionner un type de magasin',
    this.padding = const EdgeInsets.all(16.0),
  }) : super(key: key);

  // Configuration des 3 types de magasins uniquement
  List<Map<String, dynamic>> get typesConfig => [
        // Magasin Principal (Siège)
        {
          'type': 'Magasin Principal',
          'description': 'Siège • Gestion complète • Toutes opérations',
          'icon': Icons.business,
          'color': const Color(0xFF1565C0), // Bleu principal
          'gradient': [const Color(0xFF1976D2), const Color(0xFF1565C0)],
          'badge': 'SIÈGE',
          'category': 'magasin',
        },

        // Magasin Central (Hub régional)
        {
          'type': 'Magasin Central',
          'description': 'Hub régional • Distribution • Vente au détail',
          'icon': Icons.storefront,
          'color': const Color(0xFF2E7D32), // Vert
          'gradient': [const Color(0xFF4CAF50), const Color(0xFF2E7D32)],
          'badge': 'CENTRAL',
          'category': 'magasin',
        },

        // Sous magasin (Point de vente local)
        {
          'type': 'Sous magasin',
          'description': 'Point de vente local • Vente directe',
          'icon': Icons.store,
          'color': const Color(0xFFE65100), // Orange
          'gradient': [const Color(0xFFFF9800), const Color(0xFFE65100)],
          'badge': 'LOCAL',
          'category': 'magasin',
        },
      ];

  @override
  Widget build(BuildContext context) {
    return SelectionTypeAvecOptions(
      selectedType: selectedType,
      onTypeSelected: onTypeSelected,
      title: '', // Pas de titre pour éviter la duplication
      subtitle: hint,
      instructionText: 'Choisissez le type de magasin qui correspond à vos besoins :',
      headerIcon: Icons.store_outlined,
      optionsConfig: typesConfig,
      padding: padding,
    );
  }
}