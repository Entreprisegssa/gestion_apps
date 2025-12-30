import 'package:flutter/material.dart';

// Widget simple avec juste une icône de filtre
class FiltreSimple extends StatelessWidget {
  final List<String> options;
  final String? selectedOption;
  final Function(String) onOptionSelected;
  final Color iconColor;
  final Color selectedColor;
  final Color unselectedColor;
  final Color selectedTextColor;
  final Color unselectedTextColor;
  final String emptyMessage;
  final IconData filterIcon;
  final double iconSize;

  const FiltreSimple({
    Key? key,
    required this.options,
    required this.onOptionSelected,
    this.selectedOption,
    this.iconColor = const Color(0xFFFF6600),
    this.selectedColor = const Color(0xFFFF6600),
    this.unselectedColor = Colors.white,
    this.selectedTextColor = Colors.white,
    this.unselectedTextColor = Colors.black87,
    this.emptyMessage = "Aucune option disponible",
    this.filterIcon = Icons.filter_list,
    this.iconSize = 24.0,
  }) : super(key: key);

  void _showFilterDialog(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Center(
          child: Material(
            type: MaterialType.transparency,
            child: ScaleTransition(
              scale: CurvedAnimation(
                parent: animation,
                curve: Curves.elasticOut,
              ),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeInOut,
                ),
                child: Container(
                  margin: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 6,
                        offset: const Offset(0, 4),
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.7,
                    maxWidth: 400,
                    minWidth: 300,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // En-tête avec style amélioré
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: iconColor.withOpacity(0.05),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: iconColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                filterIcon,
                                color: iconColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Filtres',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const Spacer(),
                            // Badge du nombre d'options
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: iconColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${options.length}',
                                style: TextStyle(
                                  color: iconColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Contenu
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: options.isEmpty
                              ? _buildEmptyState()
                              : SingleChildScrollView(
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 12,
                                    children:
                                        options.asMap().entries.map((entry) {
                                      final index = entry.key;
                                      final option = entry.value;
                                      final isSelected =
                                          option == selectedOption;

                                      // Animation séquentielle pour chaque option
                                      return TweenAnimationBuilder<double>(
                                        duration: Duration(
                                          milliseconds: 200 + (index * 50),
                                        ),
                                        tween: Tween(begin: 0.0, end: 1.0),
                                        curve: Curves.easeOutBack,
                                        builder: (context, value, child) {
                                          // Clamp pour s'assurer que les valeurs restent valides
                                          final clampedValue =
                                              value.clamp(0.0, 1.0);
                                          return Transform.scale(
                                            scale: 0.8 +
                                                (clampedValue *
                                                    0.2), // Scale de 0.8 à 1.0
                                            child: Opacity(
                                              opacity: clampedValue,
                                              child: ModelCategorieProduit(
                                                label: option,
                                                isSelected: isSelected,
                                                selectedColor: selectedColor,
                                                unselectedColor:
                                                    unselectedColor,
                                                selectedTextColor:
                                                    selectedTextColor,
                                                unselectedTextColor:
                                                    unselectedTextColor,
                                                onTap: () {
                                                  onOptionSelected(option);
                                                  Navigator.pop(context);
                                                },
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    }).toList(),
                                  ),
                                ),
                        ),
                      ),

                      // Actions avec style amélioré
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.03),
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(16),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (selectedOption != null &&
                                selectedOption!.isNotEmpty) ...[
                              TextButton.icon(
                                onPressed: () {
                                  onOptionSelected('');
                                  Navigator.pop(context);
                                },
                                icon: const Icon(Icons.clear, size: 16),
                                label: const Text('Réinitialiser'),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.grey[600],
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: iconColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Fermer',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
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
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        Icon(
          Icons.inbox_outlined,
          size: 64,
          color: Colors.grey[400],
        ),
        const SizedBox(height: 16),
        Text(
          emptyMessage,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Aucun filtre n\'est disponible pour le moment.',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[500],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showFilterDialog(context),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selectedOption != null && selectedOption!.isNotEmpty
              ? iconColor.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: selectedOption != null && selectedOption!.isNotEmpty
              ? Border.all(color: iconColor.withOpacity(0.3))
              : null,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              filterIcon,
              color: selectedOption != null && selectedOption!.isNotEmpty
                  ? iconColor
                  : Colors.grey[600],
              size: iconSize,
            ),
            // Badge pour indiquer qu'un filtre est actif
            if (selectedOption != null && selectedOption!.isNotEmpty)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: iconColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: iconColor.withOpacity(0.4),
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
    );
  }
}

// Réutilisation du ModelCategorieProduit existant avec quelques améliorations
class ModelCategorieProduit extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color unselectedColor;
  final Color selectedTextColor;
  final Color unselectedTextColor;
  final double height;
  final double borderRadius;
  final EdgeInsets padding;
  final double fontSize;
  final FontWeight fontWeight;

  const ModelCategorieProduit({
    Key? key,
    required this.label,
    required this.onTap,
    this.isSelected = false,
    this.selectedColor = const Color(0xFFFF6600),
    this.unselectedColor = Colors.white,
    this.selectedTextColor = Colors.white,
    this.unselectedTextColor = Colors.black87,
    this.height = 38,
    this.borderRadius = 8,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.fontSize = 14,
    this.fontWeight = FontWeight.w500,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: isSelected ? selectedColor : unselectedColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: isSelected ? null : Border.all(color: Colors.grey.shade300),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: selectedColor.withOpacity(0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                    spreadRadius: 0,
                  )
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                    spreadRadius: 0,
                  )
                ],
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? selectedTextColor : unselectedTextColor,
              fontSize: fontSize,
              fontWeight: fontWeight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

// Exemple d'utilisation
class ExempleFiltreSimple extends StatefulWidget {
  @override
  _ExempleFiltreSimpleState createState() => _ExempleFiltreSimpleState();
}

class _ExempleFiltreSimpleState extends State<ExempleFiltreSimple> {
  String? _selectedFilter;

  final List<String> _categories = [
    'Électronique',
    'Vêtements',
    'Maison & Jardin',
    'Sports & Loisirs',
    'Automobile',
    'Livres',
    'Beauté & Santé',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exemple Filtre Simple'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: FiltreSimple(
              options: _categories,
              selectedOption: _selectedFilter,
              onOptionSelected: (option) {
                setState(() {
                  _selectedFilter = option.isEmpty ? null : option;
                });
              },
            ),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Filtre sélectionné:',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Text(
              _selectedFilter ?? 'Aucun',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFF6600),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
