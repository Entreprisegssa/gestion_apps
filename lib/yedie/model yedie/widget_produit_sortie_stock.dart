import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';

import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';

/// Widget pour afficher un produit en stock dans l'interface de sortie
class WidgetProduitStockSortie extends StatelessWidget {
  final StockProduitYedie produit;
  final VoidCallback onTap;
  final Color? primaryColor;
  final bool showMarque;
  final bool showCategorie;
  final bool showEmplacement;

  // Instance pour accéder aux icônes
  static final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  const WidgetProduitStockSortie({
    Key? key,
    required this.produit,
    required this.onTap,
    this.primaryColor = const Color(0xFF2E7D32),
    this.showMarque = true,
    this.showCategorie = true,
    this.showEmplacement = false,
  }) : super(key: key);

  /// Obtient l'icône depuis le système de catégories existant
  IconData _getCategoryIcon(String? categorieNom) {
    if (categorieNom == null) return Icons.inventory_2_outlined;

    try {
      // Vérifier que la liste n'est pas vide
      if (_iconesData.icones.isEmpty) {
        return Icons.inventory_2_outlined;
      }

      // Chercher l'icône correspondante dans le système existant
      final iconeModel = _iconesData.icones.firstWhere(
        (icone) {
          final iconModel = icone as IconModel;
          return iconModel.nom
                  .toLowerCase()
                  .contains(categorieNom.toLowerCase()) ||
              categorieNom.toLowerCase().contains(iconModel.nom.toLowerCase());
        },
        orElse: () => _iconesData.icones.first,
      );

      return (iconeModel as IconModel).icone;
    } catch (e) {
      return Icons.inventory_2_outlined;
    }
  }

  /// Obtient la couleur basée sur la catégorie depuis le système existant
  Color _getCategoryColor(String? categorieNom) {
    if (categorieNom == null) return Colors.grey;

    try {
      // Vérifier que la liste n'est pas vide
      if (_iconesData.icones.isEmpty) {
        return Colors.grey;
      }

      // Chercher l'icône correspondante dans le système existant
      final iconeModel = _iconesData.icones.firstWhere(
        (icone) {
          final iconModel = icone as IconModel;
          return iconModel.nom
                  .toLowerCase()
                  .contains(categorieNom.toLowerCase()) ||
              categorieNom.toLowerCase().contains(iconModel.nom.toLowerCase());
        },
        orElse: () => _iconesData.icones.first,
      );

      // Générer une couleur basée sur la catégorie
      return _getColorFromCategory((iconeModel as IconModel).categorie);
    } catch (e) {
      return Colors.grey;
    }
  }

  /// Génère une couleur basée sur le nom de la catégorie
  Color _getColorFromCategory(String categorie) {
    switch (categorie.toLowerCase()) {
      case 'électronique':
      case 'electronique':
        return Colors.blue;
      case 'vêtement':
      case 'vetement':
      case 'textile':
        return Colors.purple;
      case 'alimentaire':
      case 'nourriture':
      case 'food':
        return Colors.orange;
      case 'cosmétique':
      case 'cosmetique':
      case 'beauté':
      case 'beaute':
        return Colors.pink;
      case 'maison':
      case 'domestique':
        return Colors.brown;
      case 'sport':
        return Colors.red;
      case 'livre':
      case 'education':
        return Colors.indigo;
      case 'automobile':
      case 'auto':
        return Colors.grey;
      case 'santé':
      case 'sante':
      case 'médical':
      case 'medical':
        return Colors.green;
      case 'jardinage':
      case 'plante':
        return Colors.lightGreen;
      default:
        // Générer une couleur basée sur le hash du nom
        return _generateColorFromString(categorie);
    }
  }

  /// Génère une couleur cohérente basée sur un string
  Color _generateColorFromString(String text) {
    final hash = text.hashCode;
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
      Colors.brown,
      Colors.cyan,
      Colors.amber,
      Colors.lime,
    ];
    return colors[hash.abs() % colors.length];
  }

  /// Détermine si le stock est faible
  bool _isLowStock() {
    return produit.quantiteEnStock <= 5; // Seuil configurable
  }

  /// Détermine si le stock est en rupture
  bool _isOutOfStock() {
    return produit.quantiteEnStock <= 0;
  }

  /// Obtient la couleur du stock selon la quantité
  Color _getStockColor() {
    if (_isOutOfStock()) return Colors.red;
    if (_isLowStock()) return Colors.orange;
    return Colors.green;
  }

  /// Obtient le texte du statut de stock
  String _getStockStatus() {
    if (_isOutOfStock()) return 'Rupture';
    if (_isLowStock()) return 'Stock faible';
    return 'En stock';
  }

  @override
  Widget build(BuildContext context) {
    final categoryIcon = _getCategoryIcon(produit.categorieNom);
    final categoryColor = _getCategoryColor(produit.categorieNom);
    final stockColor = _getStockColor();
    final stockStatus = _getStockStatus();

    return InkWell(
      onTap: _isOutOfStock() ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: _isOutOfStock() ? Colors.grey.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
          border: Border.all(
            color:
                _isOutOfStock() ? Colors.grey.shade300 : Colors.grey.shade200,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Image ou icône du produit
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: categoryColor.withOpacity(0.2),
                  ),
                ),
                child: produit.aUneImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.network(
                          produit.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              categoryIcon,
                              size: 24,
                              color: categoryColor,
                            );
                          },
                        ),
                      )
                    : Icon(
                        categoryIcon,
                        size: 24,
                        color: categoryColor,
                      ),
              ),

              const SizedBox(width: 12),

              // Informations du produit
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom du produit avec marque
                    Text(
                      produit.nomCompletProduit,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: _isOutOfStock()
                            ? Colors.grey.shade600
                            : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 4),

                    // Informations secondaires
                    Row(
                      children: [
                        // Catégorie (si demandée)
                        if (showCategorie && produit.categorieNom != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: categoryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              produit.categorieNom!,
                              style: TextStyle(
                                fontSize: 10,
                                color: categoryColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),

                        if (showCategorie && produit.categorieNom != null)
                          const SizedBox(width: 8),

                        // Emplacement (si demandé)
                        if (showEmplacement && produit.emplacement != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 10,
                                  color: Colors.blue.shade600,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  produit.emplacementFormatte,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.blue.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    // Stock et statut
                    Row(
                      children: [
                        // Quantité en stock
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: stockColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: stockColor.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.inventory_outlined,
                                size: 12,
                                color: stockColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                produit.stockFormatte,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: stockColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Statut du stock
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: stockColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            stockStatus,
                            style: TextStyle(
                              fontSize: 10,
                              color: stockColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Bouton d'action ou indicateur
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _isOutOfStock()
                      ? Colors.grey.withOpacity(0.1)
                      : (primaryColor ?? Colors.green).withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isOutOfStock()
                        ? Colors.grey.withOpacity(0.3)
                        : (primaryColor ?? Colors.green).withOpacity(0.3),
                  ),
                ),
                child: _isOutOfStock()
                    ? Icon(
                        Icons.block,
                        size: 18,
                        color: Colors.grey.shade600,
                      )
                    : IconButton(
                        icon: const Icon(
                          Icons.add_shopping_cart_outlined,
                          size: 18,
                        ),
                        color: primaryColor ?? Colors.green,
                        padding: EdgeInsets.zero,
                        onPressed: onTap,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
