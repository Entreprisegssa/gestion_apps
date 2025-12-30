import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/model%20yedie/model_produit_yedie.dart';


class ProduitsListWidgetYedie extends StatelessWidget {
  final bool isLoading;
  final TextEditingController searchController;
  final List<ProduitYedie> localProduits;
  final List<CategorieProduitYedie> categories;
  final String selectedFilter;
  final String searchQuery;
  final Map<String, bool> produitActiveStatus;
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final VoidCallback onRefresh;
  final List<ProduitYedie> Function() getFilteredProduits;
  final Function(ProduitYedie) onProduitTap;
  final Function(String, ProduitYedie) onMenuAction;
  final IconesProduitsForestiersPulverisation iconesData;
  final int? crossAxisCountDesktop;
  final int? crossAxisCountTablet;
  final int? crossAxisCountMobile;

  const ProduitsListWidgetYedie({
    super.key,
    required this.isLoading,
    required this.searchController,
    required this.localProduits,
    required this.categories,
    required this.selectedFilter,
    required this.searchQuery,
    required this.produitActiveStatus,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.getFilteredProduits,
    required this.onProduitTap,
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

  // Obtenir les options de filtre dynamiques
  List<String> _getFilterOptions() {
    final Set<String> categoriesNoms = {'Toutes'};

    // Ajouter les catégories existantes
    for (final produit in localProduits) {
      if (produit.categorieNom != null && produit.categorieNom!.isNotEmpty) {
        categoriesNoms.add(produit.categorieNom!);
      }
    }

    // Ajouter les filtres de statut
    categoriesNoms.addAll(['Actifs', 'Inactifs', 'Avec image', 'Sans image']);

    return categoriesNoms.toList()..sort();
  }

  // Obtenir la catégorie d'un produit
  CategorieProduitYedie? _getCategorieForProduit(ProduitYedie produit) {
    if (produit.categorieId == null) return null;

    try {
      return categories.firstWhere(
        (cat) => cat.idCategorie == produit.categorieId,
      );
    } catch (e) {
      return null;
    }
  }

  // Obtenir l'icône de la catégorie
  IconData _getCategorieIcon(ProduitYedie produit) {
    final categorie = _getCategorieForProduit(produit);
    if (categorie?.iconName != null) {
      return iconesData.getIconByName(categorie!.iconName!) ??
          Icons.inventory_2_outlined;
    }
    return Icons.inventory_2_outlined;
  }

  // Obtenir la couleur de la catégorie
  Color _getCategorieColor(ProduitYedie produit) {
    final categorie = _getCategorieForProduit(produit);
    if (categorie?.couleurHex != null) {
      try {
        return Color(
            int.parse(categorie!.couleurHex!.replaceFirst('#', '0xFF')));
      } catch (e) {
        return AppColors.orange;
      }
    }
    return AppColors.orange;
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return WidgetChargementYedie.elegante(
        message: 'Chargement des produits...',
        couleurPrimaire: AppColors.orange,
        couleurFond: Colors.white,
      );
    }

    final filteredProduits = getFilteredProduits();
    final crossAxisCount = _getCrossAxisCount(context);
    final filterOptions = _getFilterOptions();

    return Column(
      children: [
        // En-tête avec titre et statistiques
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
          child: Row(
            children: [
              const Spacer(),
              // Badge avec le nombre total de produits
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
                      '${localProduits.length} produit${localProduits.length > 1 ? 's' : ''}',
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
              // Badge avec le nombre d'entreprises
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
                      Icons.business_outlined,
                      size: 16,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${localProduits.fold<int>(0, (sum, p) => sum + p.nombreEntreprises)} entreprise${localProduits.fold<int>(0, (sum, p) => sum + p.nombreEntreprises) > 1 ? 's' : ''}',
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              // Champ de recherche étendu
              Expanded(
                child: ModelChampsDeRecherche(
                  controller: searchController,
                  hintText: 'Rechercher un produit, marque, modèle...',
                  onChanged: onSearchChanged,
                ),
              ),

              const SizedBox(width: 12),

              // Filtre par catégorie et statut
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
              const SizedBox(width: 16),
              // Indicateur des produits actifs/inactifs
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
                    '${localProduits.where((p) => p.isActif).length} actifs',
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
                    '${localProduits.where((p) => !p.isActif).length} inactifs',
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

        // Liste des produits avec compteur dynamique
        Expanded(
          child: Column(
            children: [
              // 🎯 COMPTEUR DE RÉSULTATS FILTRÉ
              if (filteredProduits.length != localProduits.length)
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
                          '${filteredProduits.length} résultat(s) trouvé(s)',
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (filteredProduits.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${filteredProduits.fold<int>(0, (sum, p) => sum + p.nombreEntreprises)} entreprises concernées',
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

              // Grille des produits
              Expanded(
                child: filteredProduits.isEmpty
                    ? _buildEmptyState()
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          // 🔧 CORRECTION DU RATIO MOBILE
                          childAspectRatio:
                              _getChildAspectRatio(crossAxisCount),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filteredProduits.length,
                        itemBuilder: (context, index) {
                          final produit = filteredProduits[index];
                          final isActive =
                              produitActiveStatus[produit.idProduit] ??
                                  produit.isActif;

                          return ModelProduitYedie(
                            nom: produit.nomProduit,
                            description: produit.description,
                            imageUrl: produit.imageUrl,
                            produitId: produit.idProduit,
                            nombreEntreprises: produit.nombreEntreprises,
                            isActif: isActive,
                            categorieNom: produit.categorieNom,
                            categorieIcon: _getCategorieIcon(produit),
                            categorieColor: _getCategorieColor(produit),
                            showCategorie: true,
                            primaryColor: _getCategorieColor(produit),
                            onTap: () => onProduitTap(produit),
                            onMenuTap: (action) =>
                                onMenuAction(action, produit),
                            showGlow: true,
                            // 🔧 DIMENSIONS FIXES ADAPTÉES
                            width: crossAxisCount == 1 ? double.infinity : 180,
                            height: crossAxisCount == 1
                                ? 120
                                : 260, // ⬅️ RÉDUIRE LA HAUTEUR MOBILE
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
        return 1.1; // ⬅️ RATIO OPTIMISÉ POUR MOBILE
      case 2: // Small tablet
        return 0.9;
      case 3: // Tablet
        return 0.8;
      case 4: // Desktop
        return 0.75;
      default:
        return 0.8;
    }
  }

  // État vide (aucun produit trouvé)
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
                ? 'Aucun produit trouvé'
                : 'Aucun produit disponible',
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
                    ? 'Aucun produit ne correspond au filtre "$selectedFilter"'
                    : 'Créez votre premier produit pour commencer',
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
