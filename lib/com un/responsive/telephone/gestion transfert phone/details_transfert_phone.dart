import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class DetailsTransfertPhone extends StatelessWidget {
  final ModelProduitTransfertMagasin transfert;

  const DetailsTransfertPhone({
    Key? key,
    required this.transfert,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Formater la date et l'heure
    final date = transfert.dateTransfert.toDate();
    // Utiliser le format spécifié dans la maquette
    final dateFormattee = DateFormat('dd MMM yyyy').format(date);
    final heureFormattee = DateFormat('HH:mm').format(date);

    // Calculer les totaux une seule fois au début
    final calculatedTotals = _calculateTotals(transfert.produits);
    final totalPrixAchat = calculatedTotals['totalAchat'] ?? 0.0;
    final totalPrixVente = calculatedTotals['totalVente'] ?? 0.0;
    final marge = calculatedTotals['marge'] ?? 0.0;
    final pourcentageMarge = calculatedTotals['pourcentageMarge'] ?? '0';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails du transfert'),
        backgroundColor: AppColors.vert,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        // Ajout d'un badge "DRAFT" comme dans la maquette
        flexibleSpace: Align(
          alignment: Alignment.topRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            margin: const EdgeInsets.only(top: 10, right: 10),
            decoration: BoxDecoration(
              color: Colors.red.shade700,
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'DRAFT',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Section Informations générales
                _buildSummaryCard(
                  title: 'Informations générales',
                  children: [
                    _buildInfoRow(
                      icon: Icons.store,
                      label: 'Magasin source',
                      value: transfert.nomMagasin,
                    ),
                    const Divider(height: 24),
                    _buildInfoRow(
                      icon: Icons.calendar_today,
                      label: 'Date',
                      value: dateFormattee,
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      icon: Icons.access_time,
                      label: 'Heure',
                      value: heureFormattee,
                    ),
                    const Divider(height: 24),
                    _buildInfoRow(
                      icon: Icons.shopping_bag,
                      label: 'Nombre d\'articles',
                      value: transfert.produits.length.toString(),
                      valueColor: AppColors.vert,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Section Résumé financier
                _buildSummaryCard(
                  title: 'Résumé financier',
                  children: [
                    _buildInfoRow(
                      icon: Icons.shopping_cart,
                      label: 'Total prix d\'achat',
                      value: '${totalPrixAchat.toStringAsFixed(0)} CFA',
                    ),
                    const Divider(height: 24),
                    _buildInfoRow(
                      icon: Icons.point_of_sale,
                      label: 'Total prix de vente',
                      value: '${totalPrixVente.toStringAsFixed(0)} CFA',
                      valueColor: AppColors.vert,
                    ),
                    const Divider(height: 24),
                    _buildInfoRow(
                      icon: Icons.trending_up,
                      label: 'Marge potentielle',
                      value: '${marge.toStringAsFixed(0)} CFA',
                      valueColor: AppColors.orange,
                      badge: '$pourcentageMarge%',
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Section Liste des produits
                _buildProductsList(
                  produits: transfert.produits,
                  nombreProduits: transfert.produits.length,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Fonction optimisée pour calculer tous les totaux en une seule passe
  Map<String, dynamic> _calculateTotals(List<ModelProduitTransfert> produits) {
    double totalAchat = 0;
    double totalVente = 0;

    for (var produit in produits) {
      // CORRECTION: Utiliser double.tryParse au lieu de int.tryParse
      // pour gérer correctement les quantités avec décimales (comme "90.0")
      final quantiteStr = produit.qte
          .replaceAll(',', '.'); // Gérer la virgule comme séparateur décimal
      double quantite = 0;

      try {
        quantite = double.parse(quantiteStr);
      } catch (e) {
        // Si la conversion échoue, essayer un autre format ou utiliser 0
        try {
          quantite = double.tryParse(quantiteStr) ?? 0;
        } catch (e) {
          print('Erreur de conversion de quantité: $quantiteStr');
          quantite = 0;
        }
      }

      // Valider que les prix sont des nombres valides
      double prixAchat = 0;
      double prixVente = 0;

      try {
        prixAchat = produit.prixAchat.toDouble();
        if (prixAchat.isNaN || prixAchat.isInfinite) prixAchat = 0;
      } catch (e) {
        print('Erreur avec prixAchat: ${produit.prixAchat}');
        prixAchat = 0;
      }

      try {
        prixVente = produit.prixVente.toDouble();
        if (prixVente.isNaN || prixVente.isInfinite) prixVente = 0;
      } catch (e) {
        print('Erreur avec prixVente: ${produit.prixVente}');
        prixVente = 0;
      }

      // Déboguer les valeurs
      print(
          'Produit: ${produit.nomProduit}, Qté: $quantite, PrixAchat: $prixAchat, Total: ${prixAchat * quantite}');

      // Calculer les totaux
      totalAchat += prixAchat * quantite;
      totalVente += prixVente * quantite;
    }

    // Déboguer les totaux
    print('Total prix achat: $totalAchat');
    print('Total prix vente: $totalVente');

    // Calculer la marge et le pourcentage de marge
    final marge = totalVente - totalAchat;

    // Éviter la division par zéro pour le pourcentage
    String pourcentageMarge = '0';
    if (totalAchat > 0) {
      pourcentageMarge = (marge / totalAchat * 100).toStringAsFixed(0);
    }

    return {
      'totalAchat': totalAchat,
      'totalVente': totalVente,
      'marge': marge,
      'pourcentageMarge': pourcentageMarge,
    };
  }

  // Widget pour construire une carte récapitulative
  Widget _buildSummaryCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour construire une ligne d'information
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color valueColor = Colors.black87,
    String? badge,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 20,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        if (badge != null)
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              badge,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.orange,
              ),
            ),
          ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  // Widget pour construire la liste des produits
  Widget _buildProductsList({
    required List<ModelProduitTransfert> produits,
    required int nombreProduits,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Articles transférés',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$nombreProduits produits',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (produits.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  'Aucun produit dans ce transfert',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: produits.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final produit = produits[index];

                // CORRECTION: Utiliser double.tryParse pour la quantité
                final quantiteStr = produit.qte.replaceAll(
                    ',', '.'); // Gérer la virgule comme séparateur décimal
                double quantite = 0;

                try {
                  quantite = double.parse(quantiteStr);
                } catch (e) {
                  try {
                    quantite = double.tryParse(quantiteStr) ?? 0;
                  } catch (e) {
                    print('Erreur de conversion de quantité: $quantiteStr');
                    quantite = 0;
                  }
                }

                // S'assurer que le prix est un nombre valide
                double prixAchat = 0;
                try {
                  prixAchat = produit.prixAchat.toDouble();
                  if (prixAchat.isNaN || prixAchat.isInfinite) prixAchat = 0;
                } catch (e) {
                  print('Erreur avec prixAchat: ${produit.prixAchat}');
                  prixAchat = 0;
                }

                // Calculer le total pour ce produit
                final totalProduit = prixAchat * quantite;

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Bullet point circulaire
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Informations du produit
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              produit.nomProduit,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'Qté: ${produit.qte}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${prixAchat.toStringAsFixed(0)} CFA/u',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Prix total
                      Text(
                        '${totalProduit.toStringAsFixed(0)} CFA',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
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
