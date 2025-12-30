import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/com%20deux/model_com2/widget_entree_en_stcok_entreprise_yedie.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';

import 'package:gestion_apps/variable/couleur.dart';


class EntreesListWidgetcom2 extends StatelessWidget {
  final bool isLoading;
  final TextEditingController searchController;
  final List<EntreeStockcom2> localEntrees; // Changé pour EntreeStockcom2
  final String selectedFilter;
  final String searchQuery;
  final Map<String, bool> entreeActiveStatus;
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final VoidCallback onRefresh;
  final List<EntreeStockcom2> Function()
      getFilteredEntrees; // Changé pour EntreeStockcom2
  final Function(EntreeStockcom2) onEntreeTap; // Changé pour EntreeStockcom2
  final Function(String, EntreeStockcom2)
      onMenuAction; // Changé pour EntreeStockcom2
  final int? crossAxisCountDesktop;
  final int? crossAxisCountTablet;
  final int? crossAxisCountMobile;
  final String? magasinId; // NOUVEAU : ID du magasin
  final String? nomMagasin; // NOUVEAU : Nom du magasin

  const EntreesListWidgetcom2({
    super.key,
    required this.isLoading,
    required this.searchController,
    required this.localEntrees,
    required this.selectedFilter,
    required this.searchQuery,
    required this.entreeActiveStatus,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.getFilteredEntrees,
    required this.onEntreeTap,
    required this.onMenuAction,
    this.crossAxisCountDesktop = 2,
    this.crossAxisCountTablet = 2,
    this.crossAxisCountMobile = 1,
    this.magasinId, // NOUVEAU
    this.nomMagasin, // NOUVEAU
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

  // Obtenir les options de filtre adaptées pour EntreeStockcom2 (sans entreprises)
  List<String> _getFilterOptions() {
    final Set<String> filterOptions = {'Toutes'};

    // Ajouter les fournisseurs existants au lieu des entreprises
    for (final entree in localEntrees) {
      if (entree.fournisseur != null && entree.fournisseur!.isNotEmpty) {
        filterOptions.add('Fournisseur: ${entree.fournisseur}');
      }
    }

    // Ajouter les filtres de statut et période
    filterOptions.addAll([
      'Cette semaine',
      'Ce mois',
      'Actives',
      'Annulées',
      'Avec fournisseur',
      'Sans fournisseur',
      'Plus de 5 produits',
      'Plus de 10 items'
    ]);

    return filterOptions.toList()..sort();
  }

  // Calculer les statistiques adaptées pour EntreeStockcom2
  Map<String, dynamic> _getStatistics() {
    final totalEntrees = localEntrees.length;
    final totalProduits = localEntrees.fold<int>(
      0,
      (sum, entree) => sum + entree.nombreProduits,
    );
    final totalQuantite = localEntrees.fold<num>(
      0,
      (sum, entree) => sum + entree.quantiteTotale,
    );
    final fournisseursUniques = localEntrees
        .where((e) => e.fournisseur != null && e.fournisseur!.isNotEmpty)
        .map((e) => e.fournisseur!)
        .toSet()
        .length;
    final entreesActives = localEntrees
        .where((e) => entreeActiveStatus[e.codeEntree] ?? true)
        .length;

    return {
      'totalEntrees': totalEntrees,
      'totalProduits': totalProduits,
      'totalQuantite': totalQuantite,
      'fournisseursUniques': fournisseursUniques,
      'entreesActives': entreesActives,
      'entreesAnnulees': totalEntrees - entreesActives,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return WidgetChargementYedie.elegante(
        message: 'Chargement des entrées en stock...',
        couleurPrimaire: AppColors.orange,
        couleurFond: Colors.white,
      );
    }

    final filteredEntrees = getFilteredEntrees();
    final crossAxisCount = _getCrossAxisCount(context);
    final filterOptions = _getFilterOptions();
    final stats = _getStatistics();

    return Column(
      children: [
        // En-tête avec titre et statistiques du magasin
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 5, 5, 2),
          child: Row(
            children: [
              // NOUVEAU : Badge avec le nom du magasin
              if (nomMagasin != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.orange.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.store,
                        size: 16,
                        color: AppColors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        nomMagasin!,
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
              ],
              const Spacer(),
              // Badge avec le nombre total d'entrées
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
                      Icons.receipt_long_outlined,
                      size: 16,
                      color: AppColors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${stats['totalEntrees']} entrée${stats['totalEntrees'] > 1 ? 's' : ''}',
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

              // Badge avec le nombre de fournisseurs (remplace entreprises)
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
                      Icons.local_shipping_outlined,
                      size: 16,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${stats['fournisseursUniques']} fournisseur${stats['fournisseursUniques'] > 1 ? 's' : ''}',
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

        // ===== LIGNE RECHERCHE + FILTRE INTÉGRÉS =====
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Row(
            children: [
              // Champ de recherche étendu
              Expanded(
                child: ModelChampsDeRecherche(
                  controller: searchController,
                  hintText: 'Rechercher par code, fournisseur, facture...',
                  onChanged: onSearchChanged,
                ),
              ),

              const SizedBox(width: 12),

              // Filtre par fournisseur et statut (remplace entreprise)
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

        // Indicateur de colonnes et statistiques
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
              // Indicateur des entrées actives/annulées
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
                    '${stats['entreesActives']} actives',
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
                    '${stats['entreesAnnulees']} annulées',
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
        ), // Liste des entrées avec compteur dynamique
        Expanded(
          child: Column(
            children: [
              // 🎯 COMPTEUR DE RÉSULTATS FILTRÉ
              if (filteredEntrees.length != localEntrees.length)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
                          '${filteredEntrees.length} résultat(s) trouvé(s)',
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (filteredEntrees.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${filteredEntrees.fold<num>(0, (sum, e) => sum + e.quantiteTotale).toStringAsFixed(0)} items au total',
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

              // Grille des entrées adaptée pour EntreeStockcom2
              Expanded(
                child: filteredEntrees.isEmpty
                    ? _buildEmptyState()
                    : GridView.builder(
                        padding: const EdgeInsets.all(10),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio:
                              _getChildAspectRatio(crossAxisCount),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filteredEntrees.length,
                        itemBuilder: (context, index) {
                          final entree = filteredEntrees[index];
                          final isActive =
                              entreeActiveStatus[entree.codeEntree] ?? true;

                          // Convertir EntreeStockcom2 vers le format attendu par le widget
                          final produitsConverted = entree.produits
                              .map((p) => EntreeProduitcom2(
                                    idEntree: entree.idEntree,
                                    idProduit: p['idProduit'] ?? '',
                                    nomProduit: p['nomProduit'] ?? '',
                                    idMagasin: entree.idMagasin, // NOUVEAU
                                    nomMagasin: entree.nomMagasin, // NOUVEAU
                                    quantite: p['quantite'] ?? 0,
                                    unite: p['unite'] ?? 'Pièce',
                                    dateEntree: entree.dateEntree,
                                  ))
                              .toList();

                          return WidgetEntreeEnStockMagasincom2(
                            numeroEntree: entree
                                .codeEntree, // Utilise le code au lieu du numéro
                            nomMagasin: entree.nomMagasin, // NOUVEAU
                            dateEntree: entree.dateEntree.toDate(),
                            produits: produitsConverted,
                            fournisseur: entree.fournisseur,
                            numeroFacture: entree.numeroFacture,
                            commentaire: entree.commentaire,
                            saisiePar: entree.saisiePar ?? 'Inconnu',
                            primaryColor: AppColors.orange,
                            isActif: isActive,
                            width: crossAxisCount == 1 ? double.infinity : 320,
                            height: crossAxisCount == 1 ? 140 : 200,
                            hasBeenAdjusted: _checkIfEntreeHasBeenAdjusted(
                                entree), // 🆕 NOUVEAU
                            onTap: () => onEntreeTap(entree),
                            onMenuTap: (action) => onMenuAction(action, entree),
                            showGlow: true,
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

  double _getChildAspectRatio(int crossAxisCount) {
    switch (crossAxisCount) {
      case 1: // Mobile
        return 2.3; // Format horizontal pour mobile
      case 2: // Small tablet
        return 1.6;
      case 3: // Desktop
        return 1.6;
      default:
        return 1.6;
    }
  }

// 🆕 MÉTHODE pour vérifier si une entrée a été ajustée
  bool _checkIfEntreeHasBeenAdjusted(EntreeStockcom2 entree) {
    // Utiliser le champ hasAdjustments de la classe EntreeStockcom2
    return entree.hasAdjustments ?? false;
  }

  // État vide (aucune entrée trouvée)
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.gris.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                  ? Icons.search_off
                  : Icons.receipt_long_outlined,
              size: 64,
              color: AppColors.gris.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            searchQuery.isNotEmpty || selectedFilter != 'Toutes'
                ? 'Aucune entrée trouvée'
                : 'Aucune entrée en stock',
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
                    ? 'Aucune entrée ne correspond au filtre "$selectedFilter"'
                    : nomMagasin != null
                        ? 'Créez votre première entrée en stock pour $nomMagasin'
                        : 'Créez votre première entrée en stock pour commencer',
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