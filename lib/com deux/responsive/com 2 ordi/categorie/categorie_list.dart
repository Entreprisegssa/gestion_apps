

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/com%20un/models/selection_icone_widget.dart';
import 'package:gestion_apps/variable/couleur.dart';



class CategoriesListWidgetcom2 extends StatelessWidget {
  final bool isLoading;
  final TextEditingController searchController;
  final List<CategorieProduitcom2> localCategories;
  final String selectedFilter;
  final String searchQuery;
  final Map<String, bool> categoryActiveStatus;
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final VoidCallback onRefresh;
  final List<CategorieProduitcom2> Function() getFilteredCategories;
  final Function(CategorieProduitcom2) onCategoryTap;
  final Function(String, CategorieProduitcom2) onMenuAction;
  final IconesProduitsForestiersPulverisation iconesData;
  final int? crossAxisCountDesktop;
  final int? crossAxisCountTablet;
  final int? crossAxisCountMobile;

  const CategoriesListWidgetcom2({
    super.key,
    required this.isLoading,
    required this.searchController,
    required this.localCategories,
    required this.selectedFilter,
    required this.searchQuery,
    required this.categoryActiveStatus,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.getFilteredCategories,
    required this.onCategoryTap,
    required this.onMenuAction,
    required this.iconesData,
    this.crossAxisCountDesktop = 4,
    this.crossAxisCountTablet = 3,
    this.crossAxisCountMobile = 1,
  });

  // Déterminer le nombre de colonnes selon la plateforme
  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    if (screenWidth > 1024) {
      return crossAxisCountDesktop!; // Desktop
    } else if (screenWidth > 768) {
      return crossAxisCountTablet!; // Tablet
    } else {
      return crossAxisCountMobile!; // Mobile
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const WidgetChargementYedie.elegante(
        message: 'Chargement des catégories...',
        couleurPrimaire: AppColors.vert,
        couleurFond: Colors.white,
      );
    }

    final filteredCategories = getFilteredCategories();
    final crossAxisCount = _getCrossAxisCount(context);

    return Column(
      children: [
        // En-tête avec titre
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
          child: Row(
            children: [
              // const Text(
              //   'CATÉGORIES com2',
              //   style: TextStyle(
              //     fontSize: 18,
              //     fontWeight: FontWeight.bold,
              //     color: AppColors.gris,
              //   ),
              // ),
              const Spacer(),
              // Badge avec le nombre total de catégories
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${localCategories.length} catégorie${localCategories.length > 1 ? 's' : ''}',
                  style: const TextStyle(
                    color: AppColors.vert,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Bouton pour rafraîchir manuellement
              IconButton(
                icon: const Icon(Icons.refresh, color: AppColors.vert),
                tooltip: 'Rafraîchir la liste',
                onPressed: onRefresh,
              ),
            ],
          ),
        ),

        // ===== LIGNE RECHERCHE + FILTRE INTÉGRÉS =====
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              // Champ de recherche étendu
              Expanded(
                child: ModelChampsDeRecherche(
                  controller: searchController,
                  hintText: 'Rechercher une catégorie...',
                  onChanged: onSearchChanged,
                ),
              ),

              const SizedBox(width: 12),

              // Filtre par type de catégorie
              FiltreSimple(
                options: [
                  'Toutes',
                  'Chimiques',
                  'Pulvérisation',
                  'Protection',
                  'Plantation',
                  'Stockage',
                  'Mesure',
                  'Commercial',
                  'Bruts',
                  'Maintenance',
                  'Actives',
                  'Inactives',
                ],
                selectedOption: selectedFilter,
                onOptionSelected: onFilterChanged,
                iconColor: AppColors.vert,
                selectedColor: AppColors.vert,
                iconSize: 22.0,
              ),
            ],
          ),
        ),

        // Indicateur de colonnes adaptatif
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Icon(
                Icons.grid_view,
                size: 16,
                color: Colors.grey.shade600,
              ),
              const SizedBox(width: 4),
              Text(
                '$crossAxisCount colonne${crossAxisCount > 1 ? 's' : ''}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              // Indicateur de plateforme
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  MediaQuery.of(context).size.width > 1024
                      ? 'Desktop'
                      : MediaQuery.of(context).size.width > 768
                          ? 'Tablet'
                          : 'Mobile',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Liste des catégories avec compteur dynamique
        Expanded(
          child: Column(
            children: [
              // 🎯 COMPTEUR DE RÉSULTATS FILTRÉ
              if (filteredCategories.length != localCategories.length)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${filteredCategories.length} résultat(s) trouvé(s)',
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (selectedFilter != 'Toutes')
                        TextButton.icon(
                          onPressed: () => onFilterChanged('Toutes'),
                          icon: const Icon(Icons.clear, size: 16),
                          label: const Text('Effacer filtre'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.grey[600],
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),

              // Grille des catégories
              Expanded(
                child: filteredCategories.isEmpty
                    ? _buildEmptyState()
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: 1.3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filteredCategories.length,
                        itemBuilder: (context, index) {
                          final category = filteredCategories[index];
                          final isActive =
                              categoryActiveStatus[category.idCategorie] ??
                                  true;

                          // Obtenir l'icône de la catégorie
                          IconData categoryIcon = Icons.category;
                          if (category.iconName != null) {
                            categoryIcon =
                                iconesData.getIconByName(category.iconName!) ??
                                    Icons.category;
                          } else if (category.icon != null) {
                            categoryIcon = category.icon!;
                          }

                          // Déterminer la couleur
                          Color primaryColor = AppColors.vert;
                          if (category.couleurHex != null) {
                            try {
                              primaryColor = Color(int.parse(category
                                  .couleurHex!
                                  .replaceFirst('#', '0xFF')));
                            } catch (e) {
                              primaryColor = AppColors.vert;
                            }
                          }

                          return AffichageCategorieYedie(
                            titre: category.nomCategorie,
                            sousTitre: category.description,
                            icone: categoryIcon,
                            couleurPrimaire: primaryColor,
                            onTap: () => onCategoryTap(category),
                            onMenuTap: (action) =>
                                onMenuAction(action, category),
                            isActif: isActive,
                            nombreElements: category.nombreProduits,
                            badge: !isActive ? 'INACTIF' : null,
                            couleurBadge: Colors.red.shade600,
                            showMenu: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // État vide (aucune catégorie trouvée)
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.gris.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                  ? Icons.search_off
                  : Icons.category_outlined,
              size: 64,
              color: AppColors.gris.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                ? 'Aucun résultat trouvé'
                : 'Aucune catégorie disponible',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.gris.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            searchQuery.isNotEmpty
                ? 'Essayez avec d\'autres termes de recherche'
                : selectedFilter != 'Toutes'
                    ? 'Aucune catégorie ne correspond au filtre "$selectedFilter"'
                    : 'Créez votre première catégorie pour commencer',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.gris.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
          if (selectedFilter != 'Toutes') ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => onFilterChanged('Toutes'),
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Effacer le filtre'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.vert,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
