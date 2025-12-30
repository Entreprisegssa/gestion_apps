import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class TopProduitsWidget extends StatelessWidget {
  final List<dynamic> topProduits;

  const TopProduitsWidget({
    Key? key,
    required this.topProduits,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatCurrency = 
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top 10 produits vendus',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),
          
          if (topProduits.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'Aucun produit vendu sur la période',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topProduits.take(10).length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final produit = topProduits[index];
                final montantTotal = produit['montant'] ?? 0;
                final quantite = produit['quantite'] ?? 0;
                final nombreVentes = produit['nombreVentes'] ?? 0;
                
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.orange.withOpacity(0.1),
                    child: Text(
                      '${index + 1}',
                      style:  TextStyle(
                        color: AppColors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    produit['nom'] ?? 'Produit inconnu',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    '${produit['categorie'] ?? 'Non catégorisé'} • $quantite unités • $nombreVentes ventes',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${formatCurrency.format(montantTotal)} F',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.orange,
                        ),
                      ),
                      Text(
                        'Prix moy: ${formatCurrency.format(montantTotal / (quantite == 0 ? 1 : quantite))} F',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}