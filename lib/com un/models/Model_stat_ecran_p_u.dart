import 'package:flutter/material.dart';

/// Un composant simple et réutilisable pour afficher une statistique
/// avec une icône, un titre et une valeur
class ModelStatEcranPU extends StatelessWidget {
  /// Titre de la statistique
  final String title;

  /// Valeur de la statistique (texte)
  final String value;

  /// Icône à afficher
  final IconData icon;

  /// Couleur de l'icône et de l'arrière-plan
  final Color color;

  /// Unité à afficher après la valeur (optionnel)
  final String? unit;

  /// Sous-titre ou description (optionnel)
  final String? subtitle;

  /// Largeur du composant (optionnel)
  final double? width;

  /// Hauteur du composant (optionnel)
  final double? height;

  /// Callback lorsqu'on clique sur la carte (optionnel)
  final VoidCallback? onTap;

  /// Si true, utilise un design plus compact
  final bool compact;

  const ModelStatEcranPU({
    Key? key,
    required this.title,
    required this.value,
    required this.icon,
    this.color = Colors.green,
    this.unit,
    this.subtitle,
    this.width,
    this.height,
    this.onTap,
    this.compact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: width,
        height: height,
        padding: EdgeInsets.all(compact ? 12 : 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icône dans un cercle coloré
            Container(
              padding: EdgeInsets.all(compact ? 8 : 10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: color,
                size: compact ? 16 : 20,
              ),
            ),
            SizedBox(width: compact ? 10 : 16),

            // Texte : titre et valeur
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: compact ? 12 : 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: compact ? 18 : 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      if (unit != null)
                        Text(
                          ' $unit',
                          style: TextStyle(
                            fontSize: compact ? 14 : 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade700,
                          ),
                        ),
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: compact ? 10 : 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
