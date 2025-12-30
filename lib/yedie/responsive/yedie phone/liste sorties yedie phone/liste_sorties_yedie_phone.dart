import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_sorties_entreprise_yedie_phone.dart';
import 'package:intl/intl.dart';

class ListeSortiesYediePhone extends StatelessWidget {
  final bool isLoading;
  final TextEditingController searchController;
  final List<SortieStockYedie> localSorties;
  final String selectedFilter;
  final String searchQuery;
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final VoidCallback onRefresh;
  final List<SortieStockYedie> Function() getFilteredSorties;
  final Function(SortieStockYedie) onSortieTap;
  final Function(String, SortieStockYedie) onMenuAction;
  final Map<String, String> entrepriseLogos;

  const ListeSortiesYediePhone({
    super.key,
    required this.isLoading,
    required this.searchController,
    required this.localSorties,
    required this.selectedFilter,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.getFilteredSorties,
    required this.onSortieTap,
    required this.onMenuAction,
    this.entrepriseLogos = const {},
  });

  // Obtenir les options de filtre simplifiées pour mobile
  List<String> _getFilterOptions() {
    final Set<String> filtres = {'Toutes'};

    // Filtres de base pour mobile
    filtres.addAll([
      'Valides',
      'Annulées',
      'Récentes',
    ]);

    // Ajouter les entreprises principales seulement
    final Set<String> entreprises = {};
    for (final sortie in localSorties) {
      if (sortie.nomEntreprise.isNotEmpty) {
        entreprises.add(sortie.nomEntreprise);
      }
    }

    // Limiter à 5 entreprises max pour éviter un menu trop long sur mobile
    final entreprisesList = entreprises.toList()..sort();
    if (entreprisesList.length > 5) {
      filtres.addAll(entreprisesList.take(5));
    } else {
      filtres.addAll(entreprisesList);
    }

    return filtres.toList();
  }

  // Calculer les statistiques essentielles pour mobile
  Map<String, dynamic> _getStatistiques() {
    int sortiesValides = 0;
    int sortiesAnnulees = 0;
    num quantiteTotaleRetiree = 0;
    int nombreEntreprisesDistinctes = 0;

    final Set<String> entreprisesUniques = {};

    for (final sortie in localSorties) {
      if (sortie.isValide) {
        sortiesValides++;
      } else {
        sortiesAnnulees++;
      }

      quantiteTotaleRetiree += sortie.quantiteTotale;

      if (sortie.nomEntreprise.isNotEmpty) {
        entreprisesUniques.add(sortie.nomEntreprise);
      }
    }

    nombreEntreprisesDistinctes = entreprisesUniques.length;

    return {
      'totalSorties': localSorties.length,
      'sortiesValides': sortiesValides,
      'sortiesAnnulees': sortiesAnnulees,
      'quantiteTotaleRetiree': quantiteTotaleRetiree,
      'nombreEntreprisesDistinctes': nombreEntreprisesDistinctes,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return WidgetChargementYedie.elegante(
        message: 'Chargement des sorties...',
        couleurPrimaire: AppColors.orange,
        couleurFond: Colors.white,
      );
    }

    final filteredSorties = getFilteredSorties();
    final filterOptions = _getFilterOptions();
    final statistiques = _getStatistiques();

    return Column(
      children: [
        // En-tête mobile compact avec statistiques essentielles
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            border: Border(
              bottom: BorderSide(color: Colors.grey.shade200),
            ),
          ),
          child: Column(
            children: [
              // Statistiques principales en ligne
              Row(
                children: [
                  // Total des sorties
                  Expanded(
                    child: _buildStatChip(
                      icon: Icons.inventory_2_outlined,
                      label: '${statistiques['totalSorties']} sorties',
                      color: AppColors.orange,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Entreprises
                  Expanded(
                    child: _buildStatChip(
                      icon: Icons.business_outlined,
                      label:
                          '${statistiques['nombreEntreprisesDistinctes']} entreprises',
                      color: Colors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Statistiques secondaires
              Row(
                children: [
                  // Sorties valides
                  Expanded(
                    child: _buildStatChip(
                      icon: Icons.check_circle_outline,
                      label: '${statistiques['sortiesValides']} valides',
                      color: Colors.green,
                      isSmall: true,
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Sorties annulées
                  Expanded(
                    child: _buildStatChip(
                      icon: Icons.cancel_outlined,
                      label: '${statistiques['sortiesAnnulees']} annulées',
                      color: Colors.red,
                      isSmall: true,
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Bouton refresh
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.orange.withOpacity(0.3),
                      ),
                    ),
                    child: IconButton(
                      onPressed: onRefresh,
                      icon: Icon(
                        Icons.refresh,
                        color: AppColors.orange,
                        size: 20,
                      ),
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      tooltip: 'Actualiser',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Barre de recherche et filtre mobile
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Champ de recherche
              Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: ModelChampsDeRecherche(
                      controller: searchController,
                      hintText: 'Rechercher par code, entreprise...',
                      onChanged: onSearchChanged,
                    ),
                  ),
                  SizedBox(width: 4),
                  Expanded(
                    flex: 1,
                    child: FiltreSimple(
                      options: filterOptions,
                      selectedOption: selectedFilter,
                      onOptionSelected: onFilterChanged,
                      iconColor: AppColors.orange,
                      selectedColor: AppColors.orange,
                      iconSize: 20.0,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Filtre et compteur de résultats
              Row(
                children: [
                  // Filtre

                  const SizedBox(width: 12),

                  // Compteur de résultats
                  if (filteredSorties.length != localSorties.length)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.blue.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          '${filteredSorties.length} résultat${filteredSorties.length > 1 ? 's' : ''}',
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                  // Bouton pour effacer les filtres
                  if (selectedFilter != 'Toutes' || searchQuery.isNotEmpty)
                    IconButton(
                      onPressed: () {
                        onFilterChanged('Toutes');
                        onSearchChanged('');
                      },
                      icon: const Icon(Icons.clear_all),
                      color: Colors.grey[600],
                      tooltip: 'Effacer filtres',
                    ),
                ],
              ),
            ],
          ),
        ),

        // Liste des sorties
        Expanded(
          child: filteredSorties.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredSorties.length,
                  itemBuilder: (context, index) {
                    final sortie = filteredSorties[index];
                    final logoUrl = entrepriseLogos[sortie.idEntreprise];

                    return WidgetSortiesEntrepriseYediePhone(
                      sortie: sortie,
                      logoUrl: logoUrl,
                      onTap: () => onSortieTap(sortie),
                      onMenuTap: (action) => onMenuAction(action, sortie),
                      isActif: sortie.isValide,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    required Color color,
    bool isSmall = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 6 : 8,
        vertical: isSmall ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: isSmall ? 12 : 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: isSmall ? 10 : 11,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.gris.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                    ? Icons.search_off
                    : Icons.inventory_2_outlined,
                size: 48,
                color: AppColors.gris.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                  ? 'Aucune sortie trouvée'
                  : 'Aucune sortie enregistrée',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.gris.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              searchQuery.isNotEmpty
                  ? 'Essayez avec d\'autres termes'
                  : selectedFilter != 'Toutes'
                      ? 'Aucune sortie pour ce filtre'
                      : 'Aucune sortie de produits disponible',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.gris.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (searchQuery.isNotEmpty || selectedFilter != 'Toutes')
              ElevatedButton.icon(
                onPressed: () {
                  onSearchChanged('');
                  onFilterChanged('Toutes');
                },
                icon: const Icon(Icons.clear_all, size: 16),
                label: const Text('Réinitialiser'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
