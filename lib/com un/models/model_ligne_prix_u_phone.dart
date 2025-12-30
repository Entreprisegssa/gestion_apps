import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

/// Composant pour l'en-tête du tableau des prix des produits (version mobile)
class ModelHeaderTableauPrixMobile extends StatelessWidget {
  /// Callback pour le changement de tri
  final Function(String) onSort;
  
  /// Colonne de tri actuelle
  final String sortBy;
  
  /// Si le tri est ascendant
  final bool sortAscending;

  const ModelHeaderTableauPrixMobile({
    Key? key,
    required this.onSort,
    required this.sortBy,
    required this.sortAscending,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tri:',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: AppColors.gris,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildSortOption('Nom', 'Nom'),
              _buildSortOption('Prix d\'achat', 'Prix d\'achat'),
              _buildSortOption('Prix de vente', 'Prix de vente'),
              _buildSortOption('% Marge', '% Marge'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSortOption(String label, String value) {
    final isSelected = sortBy == value;
    
    return InkWell(
      onTap: () => onSort(value),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.vert.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.vert : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.vert : Colors.grey.shade700,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 4),
              Icon(
                sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 12,
                color: AppColors.vert,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Composant pour le pied de page du tableau des prix (version mobile)
class ModelFooterTableauPrixMobile extends StatelessWidget {
  /// Nombre de produits affichés
  final int nombreProduits;
  
  /// Callback pour l'exportation des données
  final VoidCallback? onExport;

  const ModelFooterTableauPrixMobile({
    Key? key,
    required this.nombreProduits,
    this.onExport,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$nombreProduits produit${nombreProduits > 1 ? 's' : ''} affiché${nombreProduits > 1 ? 's' : ''}',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
          if (onExport != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.file_download_outlined, size: 14),
              label: const Text('Exporter', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.vert,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(120, 32),
              ),
              onPressed: onExport,
            ),
          ],
        ],
      ),
    );
  }
}

/// État vide du tableau des produits (version mobile)
class ModelEtatVideProduitsMobile extends StatelessWidget {
  /// Message principal à afficher
  final String message;
  
  /// Message secondaire (suggestion)
  final String? suggestion;
  
  /// Icône à afficher
  final IconData icon;

  const ModelEtatVideProduitsMobile({
    Key? key,
    this.message = 'Aucun produit trouvé',
    this.suggestion = 'Essayez d\'autres filtres',
    this.icon = Icons.price_change_outlined,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48, // Taille réduite pour mobile
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 16, // Taille réduite pour mobile
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            if (suggestion != null) ...[
              const SizedBox(height: 8),
              Text(
                suggestion!,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Carte de produit pour l'affichage mobile
class CarteProduitMobile extends StatelessWidget {
  final String nomProduit;
  final String? reference;
  final String? categorie;
  final Color? categorieColor;
  final double prixAchat;
  final double prixVente;
  final double marge;
  final double pourcentageMarge;
  final Function onHistory;
  final Function formatPrice;
  final Function getMarginPercentColor;
  final Function getWidthFactor;

  const CarteProduitMobile({
    Key? key,
    required this.nomProduit,
    this.reference,
    this.categorie,
    this.categorieColor,
    required this.prixAchat,
    required this.prixVente,
    required this.marge,
    required this.pourcentageMarge,
    required this.onHistory,
    required this.formatPrice,
    required this.getMarginPercentColor,
    required this.getWidthFactor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Color marginColor = getMarginPercentColor(pourcentageMarge);
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec nom et catégorie
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nomProduit,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (reference != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          reference!,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (categorie != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: categorieColor?.withOpacity(0.1) ?? AppColors.vert.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      categorie!,
                      style: TextStyle(
                        fontSize: 10,
                        color: categorieColor ?? AppColors.vert,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Prix
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Prix d\'achat',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        prixAchat > 0 
                            ? '${formatPrice(prixAchat)} F'
                            : '—',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: prixAchat > 0 ? Colors.black87 : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Prix de vente',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        prixVente > 0 
                            ? '${formatPrice(prixVente)} F'
                            : '—',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: prixVente > 0 ? Colors.black87 : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Marge
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      '% Marge',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      pourcentageMarge != 0 
                          ? '${pourcentageMarge.toStringAsFixed(1)}%'
                          : '—',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: marginColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (pourcentageMarge > 0)
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: Colors.grey.shade200,
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: getWidthFactor(pourcentageMarge),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: marginColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.history_outlined, size: 14),
                  label: const Text('Historique', style: TextStyle(fontSize: 11)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.vert,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: const Size(40, 24),
                  ),
                  onPressed: () => onHistory(),
                ),
            
              ],
            ),
          ],
        ),
      ),
    );
  }
}