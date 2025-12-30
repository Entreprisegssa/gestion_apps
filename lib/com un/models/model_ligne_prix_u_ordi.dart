import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

/// Composant pour l'en-tête du tableau des prix des produits
class ModelHeaderTableauPrix extends StatelessWidget {
  /// Callback lorsqu'on clique sur "Prix d'achat" pour trier
  final VoidCallback? onSortByPrixAchat;
  
  /// Callback lorsqu'on clique sur "Prix de vente" pour trier
  final VoidCallback? onSortByPrixVente;
  
  /// Callback lorsqu'on clique sur "Marge" pour trier
  final VoidCallback? onSortByMarge;
  
  /// Callback lorsqu'on clique sur "% Marge" pour trier
  final VoidCallback? onSortByPourcentageMarge;
  
  /// Colonne de tri actuelle
  final String sortBy;
  
  /// Si le tri est ascendant
  final bool sortAscending;

  const ModelHeaderTableauPrix({
    Key? key,
    this.onSortByPrixAchat,
    this.onSortByPrixVente,
    this.onSortByMarge,
    this.onSortByPourcentageMarge,
    required this.sortBy,
    required this.sortAscending,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            flex: 3,
            child: Text(
              'Produit',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: onSortByPrixAchat,
              child: Row(
                children: [
                  const Text(
                    'Prix d\'achat',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.gris,
                    ),
                  ),
                  if (sortBy == 'Prix d\'achat')
                    Icon(
                      sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: AppColors.vert,
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: onSortByPrixVente,
              child: Row(
                children: [
                  const Text(
                    'Prix de vente',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.gris,
                    ),
                  ),
                  if (sortBy == 'Prix de vente')
                    Icon(
                      sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: AppColors.vert,
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: onSortByMarge,
              child: Row(
                children: [
                  const Text(
                    'Marge',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.gris,
                    ),
                  ),
                  if (sortBy == 'Marge')
                    Icon(
                      sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: AppColors.vert,
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: onSortByPourcentageMarge,
              child: Row(
                children: [
                  const Text(
                    '% Marge',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.gris,
                    ),
                  ),
                  if (sortBy == '% Marge')
                    Icon(
                      sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 14,
                      color: AppColors.vert,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 80), // Espace pour les actions
        ],
      ),
    );
  }
}

/// Composant pour le pied de page du tableau des prix
class ModelFooterTableauPrix extends StatelessWidget {
  /// Nombre de produits affichés
  final int nombreProduits;
  
  /// Callback pour l'exportation des données
  final VoidCallback? onExport;

  const ModelFooterTableauPrix({
    Key? key,
    required this.nombreProduits,
    this.onExport,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Text(
            '$nombreProduits produit${nombreProduits > 1 ? 's' : ''} affiché${nombreProduits > 1 ? 's' : ''}',
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
          ),
          const Spacer(),
          if (onExport != null)
            TextButton.icon(
              icon: const Icon(Icons.file_download_outlined),
              label: const Text('Exporter'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.vert,
              ),
              onPressed: onExport,
            ),
        ],
      ),
    );
  }
}

/// État vide du tableau des produits
class ModelEtatVideProduits extends StatelessWidget {
  /// Message principal à afficher
  final String message;
  
  /// Message secondaire (suggestion)
  final String? suggestion;
  
  /// Icône à afficher
  final IconData icon;

  const ModelEtatVideProduits({
    Key? key,
    this.message = 'Aucun produit trouvé',
    this.suggestion = 'Essayez de modifier vos filtres ou d\'ajouter des prix à vos produits',
    this.icon = Icons.price_change_outlined,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          if (suggestion != null) ...[
            const SizedBox(height: 8),
            Text(
              suggestion!,
              style: TextStyle(
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}