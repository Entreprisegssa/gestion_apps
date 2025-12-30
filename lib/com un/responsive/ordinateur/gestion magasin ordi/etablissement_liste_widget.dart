// widgets/etablissements_list_widget.dart

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/com%20un/models/model_magasin.dart';
import 'package:gestion_apps/variable/couleur.dart';

class EtablissementsListWidget extends StatelessWidget {
  final TextEditingController searchController;
  final String selectedFilter;
  final String searchQuery;
  final List<Magasin> magasins;
  final int totalMagasins;
  final bool isLoading;
  final DonneesMagasins dbMagasins;

  // Callbacks
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final Function(Magasin, String) onMenuTap;
  final Function(Magasin) onTap;
  final List<Magasin> Function() getFilteredMagasins;

  const EtablissementsListWidget({
    Key? key,
    required this.searchController,
    required this.selectedFilter,
    required this.searchQuery,
    required this.magasins,
    required this.totalMagasins,
    required this.isLoading,
    required this.dbMagasins,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onMenuTap,
    required this.onTap,
    required this.getFilteredMagasins,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.orange),
            const SizedBox(height: 16),
            Text(
              'Chargement des établissements...',
              style: TextStyle(fontSize: 16, color: AppColors.gris),
            ),
          ],
        ),
      );
    }

    final filteredMagasins = getFilteredMagasins();

    return Column(
      children: [
        // En-tête avec titre et indicateur de types
        _buildHeader(),

        // Ligne recherche + filtre intégrés
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              // Champ de recherche étendu
              Expanded(
                child: ModelChampsDeRecherche(
                  controller: searchController,
                  hintText: 'Rechercher un établissement...',
                  onChanged: onSearchChanged,
                ),
              ),

              const SizedBox(width: 12),

              // Filtre simple - SEULEMENT 3 TYPES DE MAGASINS
              FiltreSimple(
                options: const [
                  'Tous',
                  'Magasin Principal',
                  'Magasin Central',
                  'Sous magasin',
                ],
                selectedOption: selectedFilter,
                onOptionSelected: onFilterChanged,
                iconColor: AppColors.orange,
                selectedColor: AppColors.orange,
                iconSize: 22.0,
              ),
            ],
          ),
        ),

        // Indicateur compact pour magasins uniquement
        _buildCategoryIndicator(),

        // Liste des établissements avec compteur dynamique
        Expanded(
          child: Column(
            children: [
              // Compteur de résultats filtré
              if (filteredMagasins.length != magasins.length)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${filteredMagasins.length} résultat(s) trouvé(s)',
                          style: TextStyle(
                            color: AppColors.orange,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (selectedFilter != 'Tous')
                        TextButton.icon(
                          onPressed: () => onFilterChanged('Tous'),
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

              // Grille des établissements
              Expanded(child: _buildMagasinsList(filteredMagasins)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        // En-tête principal
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            children: [
              // Titre avec icône
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.business,
                      color: AppColors.orange,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'MAGASINS DE VENTE',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.gris,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Badge avec le nombre total
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.store, size: 14, color: AppColors.vert),
                    const SizedBox(width: 4),
                    Text(
                      '$totalMagasins Magasins',
                      style: const TextStyle(
                        color: AppColors.vert,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Sous-titre explicatif des 3 types
        Padding(
          padding: const EdgeInsets.fromLTRB(
            30,
            0,
            16,
            8,
          ), // Décalé sous l'icône
          child: Row(
            children: [
              Text(
                '3 types de magasins de vente',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.gris.withOpacity(0.6),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.green[50],
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.green[200]!, width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.point_of_sale, size: 10, color: Colors.green[600]),
            const SizedBox(width: 3),
            Text(
              'Magasins de vente',
              style: TextStyle(
                fontSize: 9,
                color: Colors.green[700],
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              ' (points de vente)',
              style: TextStyle(
                fontSize: 8,
                color: Colors.green[600],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMagasinsList(List<Magasin> filteredMagasins) {
    if (filteredMagasins.isEmpty) {
      return _buildEmptyState();
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.5,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
      ),
      itemCount: filteredMagasins.length,
      itemBuilder: (context, index) {
        final magasin = filteredMagasins[index];

        return ModelMagasin(
          nom: magasin.nom,
          onMenuTap: (action) => onMenuTap(magasin, action),
          onTap: () => onTap(magasin),
          tooltip: 'Options Magasin',
          type: magasin.type,
          nombreEmployes: magasin.nombreEmployes ?? 0,
          ville: magasin.ville,
          isActive: true,
          isSelected: false,
          showProductsBadge: true, // Tous les magasins ont des produits
          categoryColor: Colors.green, // Tous verts (magasins de vente)
          categoryIcon: Icons.point_of_sale, // Tous même icône
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              searchQuery.isNotEmpty || selectedFilter != 'Tous'
                  ? Icons.search_off
                  : Icons.store_outlined,
              size: 64,
              color: AppColors.orange.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            searchQuery.isNotEmpty || selectedFilter != 'Tous'
                ? 'Aucun résultat trouvé'
                : 'Aucun magasin trouvé',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            searchQuery.isNotEmpty
                ? 'Essayez avec d\'autres termes de recherche'
                : selectedFilter != 'Tous'
                ? 'Aucun magasin ne correspond au filtre "$selectedFilter"'
                : 'Ajoutez des magasins pour les voir ici',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),

          // Bouton pour effacer le filtre si nécessaire
          if (selectedFilter != 'Tous') ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => onFilterChanged('Tous'),
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Effacer le filtre'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[200],
                foregroundColor: Colors.grey[700],
                elevation: 0,
              ),
            ),
          ],

          // Informations supplémentaires sur les types
          if (searchQuery.isEmpty && selectedFilter == 'Tous') ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.symmetric(horizontal: 32),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Types de magasins disponibles',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Liste des 3 types
                  _buildTypeRow(
                    icon: Icons.point_of_sale,
                    color: Colors.green,
                    title: '3 types de magasins',
                    subtitle: 'Principal • Central • Sous magasin',
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypeRow({
    required IconData icon,
    required MaterialColor color,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: color[100], shape: BoxShape.circle),
          child: Icon(icon, color: color[600], size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: color[700],
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10,
                  color: color[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
