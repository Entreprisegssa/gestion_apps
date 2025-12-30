import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_sorties_entreprise_yedie.dart';
import 'package:intl/intl.dart';

class SortiesListWidgetYedie extends StatelessWidget {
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
  final Map<String, String> entrepriseLogos; // Cache des logos d'entreprises

  const SortiesListWidgetYedie({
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

  // Déterminer le nombre de colonnes selon la plateforme
  int _getCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    if (screenWidth > 1024) {
      return 1; // Desktop - 1 colonne
    } else if (screenWidth > 768) {
      return 2; // Tablet - 2 colonnes
    } else {
      return 1; // Mobile - 1 colonne
    }
  }

  // Obtenir les options de filtre dynamiques
  List<String> _getFilterOptions() {
    final Set<String> filtres = {'Toutes'};

    // Ajouter les filtres de statut
    filtres.addAll([
      'Valides',
      'Annulées',
      'Aujourd\'hui',
      'Cette semaine',
      'Ce mois',
    ]);

    // Ajouter les entreprises clientes
    final Set<String> entreprises = {};
    for (final sortie in localSorties) {
      if (sortie.nomEntreprise.isNotEmpty) {
        entreprises.add(sortie.nomEntreprise);
      }
    }
    filtres.addAll(entreprises);

    // Ajouter les filtres par quantité
    filtres.addAll([
      'Grosses sorties (>100)',
      'Moyennes sorties (10-100)',
      'Petites sorties (<10)',
    ]);

    return filtres.toList()..sort();
  }

  // Calculer les statistiques globales
  Map<String, dynamic> _getStatistiques() {
    int sortiesValides = 0;
    int sortiesAnnulees = 0;
    int sortiesAujourdhui = 0;
    int sortiesCetteSemaine = 0;
    int retraitsAujourdhui = 0;
    num quantiteTotaleRetiree = 0;
    int nombreEntreprisesDistinctes = 0;

    final maintenant = DateTime.now();
    final debutJour =
        DateTime(maintenant.year, maintenant.month, maintenant.day);
    final debutSemaine =
        maintenant.subtract(Duration(days: maintenant.weekday - 1));
    final Set<String> entreprisesUniques = {};

    for (final sortie in localSorties) {
      // Compter les statuts
      if (sortie.isValide) {
        sortiesValides++;
      } else {
        sortiesAnnulees++;
      }

      // Compter par période
      final dateSortie = sortie.dateSortie.toDate();
      if (dateSortie.isAfter(debutJour)) {
        sortiesAujourdhui++;
        retraitsAujourdhui += sortie.nombreProduits;
      }
      if (dateSortie.isAfter(debutSemaine)) {
        sortiesCetteSemaine++;
      }

      // Totaux des retraits
      quantiteTotaleRetiree += sortie.quantiteTotale;

      // Entreprises uniques
      if (sortie.nomEntreprise.isNotEmpty) {
        entreprisesUniques.add(sortie.nomEntreprise);
      }
    }

    nombreEntreprisesDistinctes = entreprisesUniques.length;

    return {
      'totalSorties': localSorties.length,
      'sortiesValides': sortiesValides,
      'sortiesAnnulees': sortiesAnnulees,
      'sortiesAujourdhui': sortiesAujourdhui,
      'sortiesCetteSemaine': sortiesCetteSemaine,
      'retraitsAujourdhui': retraitsAujourdhui,
      'quantiteTotaleRetiree': quantiteTotaleRetiree,
      'nombreEntreprisesDistinctes': nombreEntreprisesDistinctes,
    };
  }

  // Calculer le ratio d'aspect des cartes
  double _getChildAspectRatio(int crossAxisCount) {
    switch (crossAxisCount) {
      case 1: // Mobile et Desktop
        return 3.0; // Plus large que haut pour une seule colonne
      case 2: // Tablet
        return 2.0; // Ratio adapté pour 2 colonnes
      default:
        return 2.5;
    }
  }

  // Obtenir la couleur selon le statut et l'urgence
  Color _getStatutColor(SortieStockYedie sortie) {
    if (!sortie.isValide) return Colors.red;

    // Couleur selon la taille de la sortie
    if (sortie.quantiteTotale > 100) {
      return Colors.purple; // Grosse sortie
    } else if (sortie.quantiteTotale > 10) {
      return Colors.blue; // Sortie moyenne
    } else {
      return Colors.green; // Petite sortie
    }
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
    final crossAxisCount = _getCrossAxisCount(context);
    final filterOptions = _getFilterOptions();
    final statistiques = _getStatistiques();

    return Column(
      children: [
        // En-tête avec titre et statistiques
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 1),
          child: Row(
            children: [
              const Spacer(),
              // Badge avec le nombre total de retraits
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: AppColors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${statistiques['totalSorties']} retrait${statistiques['totalSorties'] > 1 ? 's' : ''}',
                      style: TextStyle(
                        color: AppColors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),
              // Badge avec les entreprises clientes
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.business_outlined,
                      size: 16,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${statistiques['nombreEntreprisesDistinctes']} Entreprise${statistiques['nombreEntreprisesDistinctes'] > 1 ? 's' : ''}',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),
              // Badge avec produits retirés
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.move_to_inbox_outlined,
                      size: 16,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${NumberFormat("#,##0", "fr_FR").format(statistiques['quantiteTotaleRetiree'])} produits retirés',
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Bouton pour rafraîchir manuellement
              IconButton(
                icon: Icon(Icons.refresh, color: AppColors.orange),
                tooltip: 'Rafraîchir la liste',
                onPressed: onRefresh,
              ),
            ],
          ),
        ),

        // Ligne recherche + filtre intégrés
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              // Champ de recherche étendu
              Expanded(
                child: ModelChampsDeRecherche(
                  controller: searchController,
                  hintText:
                      'Rechercher par code, entreprise cliente, destinataire...',
                  onChanged: onSearchChanged,
                ),
              ),

              const SizedBox(width: 12),

              // Filtre par statut, période et critères
              FiltreSimple(
                options: filterOptions,
                selectedOption: selectedFilter,
                onOptionSelected: onFilterChanged,
                iconColor: AppColors.orange,
                selectedColor: AppColors.orange,
                iconSize: 22.0,
              ),
            ],
          ),
        ),

        // Indicateur de colonnes adaptatif et statistiques détaillées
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
              const SizedBox(width: 16),
              // Indicateur des sorties valides/annulées
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${statistiques['sortiesValides']} validés',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${statistiques['sortiesAnnulees']} annulés',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${statistiques['retraitsAujourdhui']} types retirés aujourd\'hui',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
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

        // Liste des sorties avec compteur dynamique
        Expanded(
          child: Column(
            children: [
              // Compteur de résultats filtré
              if (filteredSorties.length != localSorties.length)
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
                          '${filteredSorties.length} résultat(s) trouvé(s)',
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (filteredSorties.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${NumberFormat("#,##0", "fr_FR").format(filteredSorties.fold<num>(0, (sum, s) => sum + s.quantiteTotale))} produits retirés',
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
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

              // Grille des sorties
              Expanded(
                child: filteredSorties.isEmpty
                    ? _buildEmptyState()
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio:
                              _getChildAspectRatio(crossAxisCount),
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: filteredSorties.length,
                        itemBuilder: (context, index) {
                          final sortie = filteredSorties[index];
                          final logoUrl = entrepriseLogos[sortie.idEntreprise];

                          return WidgetSortiesEntrepriseYedie(
                            sortie: sortie,
                            logoUrl: logoUrl,
                            primaryColor: _getStatutColor(sortie),
                            onTap: () => onSortieTap(sortie),
                            onMenuTap: (action) => onMenuAction(action, sortie),
                            isActif: sortie.isValide,
                            showGlow: false,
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

  // État vide (aucune sortie trouvée)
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
                  : Icons.inventory_2_outlined,
              size: 64,
              color: AppColors.gris.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                ? 'Aucun retrait trouvé'
                : 'Aucun retrait enregistré',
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
                    ? 'Aucun retrait ne correspond au filtre "$selectedFilter"'
                    : 'Effectuez le premier retrait de produits pour une entreprise cliente',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.gris.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (searchQuery.isNotEmpty) ...[
            ElevatedButton.icon(
              onPressed: () => onSearchChanged(''),
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Effacer la recherche'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
          if (selectedFilter != 'Toutes') ...[
            ElevatedButton.icon(
              onPressed: () => onFilterChanged('Toutes'),
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Effacer le filtre'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orange,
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
