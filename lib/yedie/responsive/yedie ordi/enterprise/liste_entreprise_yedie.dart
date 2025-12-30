import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/model%20yedie/model_entreprise_yedie.dart';

class EntreprisesListWidgetYedie extends StatelessWidget {
  final bool isLoading;
  final TextEditingController searchController;
  final List<Map<String, dynamic>> localEntreprises;
  final String selectedFilter;
  final String searchQuery;
  final Map<String, bool> entrepriseActiveStatus;
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final VoidCallback onRefresh;
  final List<Map<String, dynamic>> Function() getFilteredEntreprises;
  final Function(Map<String, dynamic>) onEntrepriseTap;
  final Function(String, Map<String, dynamic>) onMenuAction;
  final int? crossAxisCountDesktop;
  final int? crossAxisCountTablet;
  final int? crossAxisCountMobile;

  const EntreprisesListWidgetYedie({
    super.key,
    required this.isLoading,
    required this.searchController,
    required this.localEntreprises,
    required this.selectedFilter,
    required this.searchQuery,
    required this.entrepriseActiveStatus,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.getFilteredEntreprises,
    required this.onEntrepriseTap,
    required this.onMenuAction,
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

  // Obtenir les options de filtre dynamiques
  List<String> _getFilterOptions() {
    final Set<String> filtres = {'Toutes'};

    // Ajouter les secteurs d'activité existants
    for (final entreprise in localEntreprises) {
      if (entreprise['secteurActivite'] != null && 
          entreprise['secteurActivite'].toString().isNotEmpty) {
        filtres.add(entreprise['secteurActivite'].toString());
      }
    }

    // Ajouter les filtres de statut
    filtres.addAll([
      'Actives', 
      'Inactives', 
      'Avec logo', 
      'Sans logo',
      'Contrat actif',
      'Contrat expiré',
      'Température contrôlée',
      'Sécurité renforcée',
      'Produits dangereux',
    ]);

    // Ajouter les types d'entreprise
    final Set<String> typesEntreprise = {};
    for (final entreprise in localEntreprises) {
      if (entreprise['typeEntreprise'] != null && 
          entreprise['typeEntreprise'].toString().isNotEmpty) {
        typesEntreprise.add(entreprise['typeEntreprise'].toString());
      }
    }
    filtres.addAll(typesEntreprise);

    // Ajouter les pays
    final Set<String> pays = {};
    for (final entreprise in localEntreprises) {
      if (entreprise['pays'] != null && 
          entreprise['pays'].toString().isNotEmpty) {
        pays.add(entreprise['pays'].toString());
      }
    }
    filtres.addAll(pays);

    return filtres.toList()..sort();
  }

  // Calculer les statistiques globales
  Map<String, int> _getStatistiques() {
    int totalProduits = 0;
    int entreprisesActives = 0;
    int contratsActifs = 0;
    int besoinsSpeciaux = 0;

    for (final entreprise in localEntreprises) {
      // Compter les produits
      final nombreProduits = entreprise['nombreProduits'] ?? 0;
      totalProduits += nombreProduits as int;

      // Compter les entreprises actives
      if (entreprise['isActif'] == true) {
        entreprisesActives++;
      }

      // Vérifier les contrats actifs
      final dateFinContrat = entreprise['dateFinContrat'];
      if (dateFinContrat != null) {
        final dateExpiration = DateTime.fromMillisecondsSinceEpoch(dateFinContrat);
        if (DateTime.now().isBefore(dateExpiration)) {
          contratsActifs++;
        }
      } else if (entreprise['isActif'] == true) {
        contratsActifs++; // Contrat sans date de fin = actif
      }

      // Compter les besoins spéciaux
      if (entreprise['necessiteTemperatureControlee'] == true ||
          entreprise['necessiteSecuriteRenforcee'] == true ||
          entreprise['produitsDangereux'] == true ||
          entreprise['necessiteManutentionSpeciale'] == true) {
        besoinsSpeciaux++;
      }
    }

    return {
      'totalEntreprises': localEntreprises.length,
      'totalProduits': totalProduits,
      'entreprisesActives': entreprisesActives,
      'contratsActifs': contratsActifs,
      'besoinsSpeciaux': besoinsSpeciaux,
    };
  }

  // Vérifier si une entreprise a un contrat actif
  bool _hasContratActif(Map<String, dynamic> entreprise) {
    if (entreprise['isActif'] != true) return false;
    
    final dateFinContrat = entreprise['dateFinContrat'];
    if (dateFinContrat == null) return true; // Pas de date de fin = contrat permanent
    
    final dateExpiration = DateTime.fromMillisecondsSinceEpoch(dateFinContrat);
    return DateTime.now().isBefore(dateExpiration);
  }

  // Obtenir la couleur de statut de l'entreprise
  Color _getStatutColor(Map<String, dynamic> entreprise) {
    if (entreprise['isActif'] != true) return Colors.red;
    
    if (!_hasContratActif(entreprise)) return Colors.orange;
    
    final dateFinContrat = entreprise['dateFinContrat'];
    if (dateFinContrat != null) {
      final dateExpiration = DateTime.fromMillisecondsSinceEpoch(dateFinContrat);
      final joursRestants = dateExpiration.difference(DateTime.now()).inDays;
      if (joursRestants <= 30) return Colors.amber;
    }
    
    return Colors.green;
  }

  // Calculer le ratio d'aspect des cartes
  double _getChildAspectRatio(int crossAxisCount) {
    switch (crossAxisCount) {
      case 1: // Mobile
        return 1.2; // Ratio optimisé pour mobile
      case 2: // Small tablet
        return 1.0;
      case 3: // Tablet
        return 0.9;
      case 4: // Desktop
        return 0.85;
      default:
        return 0.9;
    }
  }

  // Formater l'espace utilisé/alloué
  String _formatEspace(Map<String, dynamic> entreprise) {
    final espaceUtilise = entreprise['espaceUtilise'] ?? 0;
    final espaceAlloue = entreprise['espaceAlloue'];
    
    if (espaceAlloue == null) return '${espaceUtilise}m²';
    
    final pourcentage = espaceAlloue > 0 ? (espaceUtilise / espaceAlloue * 100).round() : 0;
    return '${espaceUtilise}/${espaceAlloue}m² (${pourcentage}%)';
  }@override
  Widget build(BuildContext context) {
    if (isLoading) {
      return WidgetChargementYedie.elegante(
        message: 'Chargement des entreprises...',
        couleurPrimaire: AppColors.orange,
        couleurFond: Colors.white,
      );
    }

    final filteredEntreprises = getFilteredEntreprises();
    final crossAxisCount = _getCrossAxisCount(context);
    final filterOptions = _getFilterOptions();
    final statistiques = _getStatistiques();

    return Column(
      children: [
        // En-tête avec titre et statistiques
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
          child: Row(
            children: [
              const Spacer(),
              // Badge avec le nombre total d'entreprises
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
                      Icons.business_outlined,
                      size: 16,
                      color: AppColors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${statistiques['totalEntreprises']} entreprise${statistiques['totalEntreprises']! > 1 ? 's' : ''}',
                      style: TextStyle(
                        color: AppColors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            
              // Badge avec le nombre total de produits stockés
        
              const SizedBox(width: 8),
              // Badge avec les contrats actifs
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
                      Icons.verified_outlined,
                      size: 16,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${statistiques['contratsActifs']} contrat${statistiques['contratsActifs']! > 1 ? 's' : ''} actif${statistiques['contratsActifs']! > 1 ? 's' : ''}',
                      style: const TextStyle(
                        color: Colors.green,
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

        // ===== LIGNE RECHERCHE + FILTRE INTÉGRÉS =====
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              // Champ de recherche étendu
              Expanded(
                child: ModelChampsDeRecherche(
                  controller: searchController,
                  hintText: 'Rechercher une entreprise, secteur, ville...',
                  onChanged: onSearchChanged,
                ),
              ),

              const SizedBox(width: 12),

              // Filtre par secteur, statut et autres critères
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
              // Indicateur des entreprises actives/inactives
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
                    '${statistiques['entreprisesActives']} actives',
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
                    '${statistiques['totalEntreprises']! - statistiques['entreprisesActives']!} inactives',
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
                    '${statistiques['besoinsSpeciaux']} spéciaux',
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

        // Liste des entreprises avec compteur dynamique
        Expanded(
          child: Column(
            children: [
              // 🎯 COMPTEUR DE RÉSULTATS FILTRÉ
              if (filteredEntreprises.length != localEntreprises.length)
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
                          '${filteredEntreprises.length} résultat(s) trouvé(s)',
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (filteredEntreprises.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${filteredEntreprises.fold<int>(0, (sum, e) => sum + ((e['nombreProduits'] ?? 0) as int))} produits stockés',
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

              // Grille des entreprises
              Expanded(
                child: filteredEntreprises.isEmpty
                    ? _buildEmptyState()
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: _getChildAspectRatio(crossAxisCount),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filteredEntreprises.length,
                        itemBuilder: (context, index) {
                          final entreprise = filteredEntreprises[index];
                          final isActive = entrepriseActiveStatus[entreprise['idEntreprise']] ?? 
                                          entreprise['isActif'] ?? true;

                          return ModelEntrepriseYedie(
                            nom: entreprise['nomEntreprise'] ?? 'Entreprise sans nom',
                            description: entreprise['description'],
                            logoUrl: entreprise['logoUrl'],
                            secteurActivite: entreprise['secteurActivite'],
                            ville: entreprise['ville'],
                            pays: entreprise['pays'],
                            entrepriseId: entreprise['idEntreprise'] ?? '',
                            nombreProduits: entreprise['nombreProduits'] ?? 0,
                            isActif: isActive,
                            typeEntreprise: entreprise['typeEntreprise'],
                            telephone: entreprise['telephone'],
                            email: entreprise['email'],
                            showSecteur: true,
                            showProductCount: true,
                            primaryColor: _getStatutColor(entreprise),
                            onTap: () => onEntrepriseTap(entreprise),
                            onMenuTap: (action) => onMenuAction(action, entreprise),
                            showGlow: true,
                            // Dimensions adaptées selon le nombre de colonnes
                            width: crossAxisCount == 1 ? double.infinity : 180,
                            height: crossAxisCount == 1 ? 140 : 260,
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

  // État vide (aucune entreprise trouvée)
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
                  : Icons.business_outlined,
              size: 64,
              color: AppColors.gris.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                ? 'Aucune entreprise trouvée'
                : 'Aucune entreprise enregistrée',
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
                    ? 'Aucune entreprise ne correspond au filtre "$selectedFilter"'
                    : 'Enregistrez votre première entreprise cliente pour commencer',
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