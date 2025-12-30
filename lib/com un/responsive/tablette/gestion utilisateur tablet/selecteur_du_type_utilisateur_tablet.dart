// widgets/user_type_selector_tablet.dart
import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class UserTypeSelectorTablet extends StatelessWidget {
  final String selectedType;
  final Function(String) onTypeSelected;

  const UserTypeSelectorTablet({
    super.key,
    required this.selectedType,
    required this.onTypeSelected,
  });

  // Méthode pour afficher le BottomSheet
  static void showUserTypeSelector({
    required BuildContext context,
    required String selectedType,
    required Function(String) onTypeSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white, // ✅ DIRECTEMENT BLANC
      isScrollControlled: false,
      isDismissible: true,
      enableDrag: true,
      useSafeArea: false,
      // ✅ SUPPRESSION DES CONTRAINTES POUR LAISSER FLUTTER GÉRER
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (context) => UserTypeSelectorTablet(
        selectedType: selectedType,
        onTypeSelected: onTypeSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min, // ✅ HAUTEUR MINIMALE
      children: [
        // Handle du BottomSheet
        Container(
          margin: const EdgeInsets.only(top: 12),
          width: 50,
          height: 5,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(3),
          ),
        ),

        // Contenu avec padding
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Titre avec design amélioré
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.orange.withOpacity(0.1),
                      AppColors.vert.withOpacity(0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.people_alt_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'SÉLECTIONNER LE TYPE D\'UTILISATEUR',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choisissez le type d\'utilisateur à créer selon ses responsabilités',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey.shade600,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ✅ TYPES EN PLEINE LARGEUR
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Commodities 1
                    Expanded(
                      child: _buildTypeCardTablet(
                        type: 'Commodities 1',
                        subtitle: 'Gestion basique',
                        description:
                            'Accès aux fonctions essentielles de gestion des commodités',
                        icon: Icons.store_outlined,
                        color: Colors.green,
                        isSelected: selectedType == 'Commodities 1',
                        onTap: () => onTypeSelected('Commodities 1'),
                      ),
                    ),

                    const SizedBox(width: 16),

                    // Commodities 2
                    Expanded(
                      child: _buildTypeCardTablet(
                        type: 'Commodities 2',
                        subtitle: 'Gestion avancée',
                        description:
                            'Accès étendu aux outils de gestion et communication',
                        icon: Icons.storefront_outlined,
                        color: AppColors.orange,
                        isSelected: selectedType == 'Commodities 2',
                        onTap: () => onTypeSelected('Commodities 2'),
                      ),
                    ),

                    const SizedBox(width: 16),

                    // Yédié
                    Expanded(
                      child: _buildTypeCardTablet(
                        type: 'Yédié',
                        subtitle: 'Gestion complète',
                        description:
                            'Accès complet avec permissions administratives',
                        icon: Icons.business_center_outlined,
                        color: Colors.green,
                        isSelected: selectedType == 'Yédié',
                        onTap: () => onTypeSelected('Yédié'),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Informations détaillées sur le type sélectionné
              if (selectedType.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _getSelectedColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _getSelectedColor().withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _getSelectedColor(),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.info_outline,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Type sélectionné : $selectedType',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _getSelectedColor(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _getTypeDescription(),
                        style: TextStyle(
                          fontSize: 14,
                          color: _getSelectedColor().withOpacity(0.8),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Bouton de fermeture
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text(
                    'Fermer',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade100,
                    foregroundColor: Colors.grey.shade700,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTypeCardTablet({
    required String type,
    required String subtitle,
    required String description,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        // ✅ S'ASSURER QUE LA CARTE PREND TOUTE LA LARGEUR DISPONIBLE
        width: double.infinity,
        padding: const EdgeInsets.all(16), // ✅ PADDING RÉDUIT
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.white,
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 3 : 1,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withOpacity(0.3),
                    blurRadius: 12,
                    spreadRadius: 0,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 8,
                    spreadRadius: 0,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Icône avec animation améliorée
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isSelected ? 60 : 50, // ✅ TAILLE RÉDUITE
              height: isSelected ? 60 : 50, // ✅ TAILLE RÉDUITE
              decoration: BoxDecoration(
                color: isSelected ? color : color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16), // ✅ RADIUS RÉDUIT
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: color.withOpacity(0.4),
                          blurRadius: 8,
                          spreadRadius: 0,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : [],
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : color,
                size: isSelected ? 28 : 24, // ✅ TAILLE RÉDUITE
              ),
            ),

            const SizedBox(height: 12), // ✅ ESPACEMENT RÉDUIT

            // Nom du type
            Text(
              type,
              style: TextStyle(
                fontSize: 16, // ✅ TAILLE RÉDUITE
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? color : Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 4), // ✅ ESPACEMENT RÉDUIT

            // Sous-titre
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12, // ✅ TAILLE RÉDUITE
                fontWeight: FontWeight.w500,
                color:
                    isSelected ? color.withOpacity(0.8) : Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 6), // ✅ ESPACEMENT RÉDUIT

            // Description
            Text(
              description,
              style: TextStyle(
                fontSize: 10, // ✅ TAILLE RÉDUITE
                color:
                    isSelected ? color.withOpacity(0.7) : Colors.grey.shade500,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
              maxLines: 2, // ✅ LIMITÉ À 2 LIGNES
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 8), // ✅ ESPACEMENT RÉDUIT

            // Indicateur de sélection amélioré
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isSelected ? 24 : 0, // ✅ TAILLE RÉDUITE
              height: 3, // ✅ TAILLE RÉDUITE
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getSelectedColor() {
    switch (selectedType) {
      case 'Commodities 1':
        return Colors.green;
      case 'Commodities 2':
        return AppColors.orange;
      case 'Yédié':
        return Colors.green;
      default:
        return AppColors.orange;
    }
  }

  String _getTypeDescription() {
    switch (selectedType) {
      case 'Commodities 1':
        return 'Utilisateur avec accès basique aux fonctionnalités de gestion des commodités. Idéal pour les opérations quotidiennes et la consultation des données.';
      case 'Commodities 2':
        return 'Utilisateur avec accès étendu incluant les outils de communication et de marketing. Parfait pour la gestion avancée et la coordination.';
      case 'Yédié':
        return 'Utilisateur avec accès complet et permissions administratives. Convient pour la supervision et la gestion complète du système.';
      default:
        return '';
    }
  }
}
