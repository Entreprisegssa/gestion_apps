import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/directs/imprimer_pdf_ventes.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class DetailVentesOrdi extends StatelessWidget {
  final Ventes vente;

  const DetailVentesOrdi({
    Key? key,
    required this.vente,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[50],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête des détails de la vente
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre avec ID de la vente
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Détails de la vente ${vente.idVente}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.orange,
                      ),
                    ),
                    // Bouton d'impression
                    ElevatedButton.icon(
                      onPressed: () => _imprimerVente(context),
                      icon: const Icon(Icons.print, color: Colors.white),
                      label: const Text(
                        'Imprimer',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 20),
                
                // Informations principales
                Row(
                  children: [
                    // Date de la vente
                    Expanded(
                      child: _infoCard(
                        title: 'Date et heure',
                        value: DateFormat('dd/MM/yyyy à HH:mm').format(vente.date),
                        icon: Icons.calendar_today,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Vendeur
                    Expanded(
                      child: _infoCard(
                        title: 'Vendeur',
                        value: vente.nomVendeur,
                        icon: Icons.person,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Magasin
                    Expanded(
                      child: _infoCard(
                        title: 'Magasin',
                        value: vente.idMagasin != null ? 'ID-${vente.idMagasin}' : 'Non spécifié',
                        icon: Icons.store,
                        color: Colors.indigo,
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Montant total
                    Expanded(
                      child: _infoCard(
                        title: 'Montant total',
                        value: '${NumberFormat("#,##0.00", "fr_FR").format(vente.totalVente)} FCFA',
                        icon: Icons.payments,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Corps avec les produits et les détails de paiement
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Liste des produits (2/3 de l'espace)
                  Expanded(
                    flex: 2,
                    child: Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Produits',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.gris,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${vente.produits.length} produit${vente.produits.length > 1 ? 's' : ''}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                          // En-tête du tableau
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              border: Border(
                                bottom: BorderSide(color: Colors.grey[300]!),
                              ),
                            ),
                            child: Row(
                              children: const [
                                Expanded(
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
                                  flex: 1,
                                  child: Text(
                                    'Quantité',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    'Prix unitaire',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    'Total',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                          // Liste des produits
                          Expanded(
                            child: ListView.builder(
                              itemCount: vente.produits.length,
                              itemBuilder: (context, index) {
                                final produit = vente.produits[index];
                                return Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: Colors.grey[200]!),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              produit.nomProduit,
                                              style: const TextStyle(
                                                color: AppColors.gris,
                                              ),
                                            ),
                                            Text(
                                              'Réf: ${produit.idProduit}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        flex: 1,
                                        child: Text(
                                          '${produit.qteProduit.toStringAsFixed(2)} ${produit.unite}',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppColors.gris,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 1,
                                        child: Text(
                                          NumberFormat("#,##0", "fr_FR").format(produit.prixVente),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppColors.gris,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 1,
                                        child: Text(
                                          NumberFormat("#,##0", "fr_FR").format(produit.prixTotalProduit),
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.gris,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(width: 20),
                  
                  // Résumé du paiement (1/3 de l'espace)
                  Expanded(
                    flex: 1,
                    child: Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Résumé du paiement',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.gris,
                              ),
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // Détails du paiement
                            _detailPaiement(
                              label: 'Sous-total',
                              value: NumberFormat("#,##0", "fr_FR").format(vente.totalVente),
                              isBold: false,
                            ),
                            
                            const SizedBox(height: 8),
                            
                            _detailPaiement(
                              label: 'TVA (0%)',
                              value: '0',
                              isBold: false,
                            ),
                            
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12.0),
                              child: Divider(),
                            ),
                            
                            _detailPaiement(
                              label: 'Total',
                              value: NumberFormat("#,##0", "fr_FR").format(vente.totalVente),
                              isBold: true,
                              textSize: 16,
                            ),
                            
                            const SizedBox(height: 8),
                            
                            _detailPaiement(
                              label: 'Montant versé',
                              value: NumberFormat("#,##0", "fr_FR").format(vente.montantVerse),
                              isBold: false,
                            ),
                            
                            const SizedBox(height: 8),
                            
                            _detailPaiement(
                              label: 'Monnaie rendue',
                              value: NumberFormat("#,##0", "fr_FR").format(vente.monnaie),
                              isBold: false,
                            ),
                            
                            const SizedBox(height: 24),
                            
                            // État du paiement
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              decoration: BoxDecoration(
                                color: vente.montantVerse >= vente.totalVente
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: vente.montantVerse >= vente.totalVente
                                      ? Colors.green.withOpacity(0.5)
                                      : Colors.orange.withOpacity(0.5),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    vente.montantVerse >= vente.totalVente
                                        ? Icons.check_circle
                                        : Icons.info,
                                    color: vente.montantVerse >= vente.totalVente
                                        ? Colors.green
                                        : Colors.orange,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      vente.montantVerse >= vente.totalVente
                                          ? 'Paiement complet'
                                          : 'Paiement partiel',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        color: vente.montantVerse >= vente.totalVente
                                            ? Colors.green
                                            : Colors.orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour les cartes d'informations
  Widget _infoCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.gris,
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour les détails de paiement
  Widget _detailPaiement({
    required String label,
    required String value,
    required bool isBold,
    double textSize = 14,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: textSize,
            color: AppColors.gris,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          '$value FCFA',
          style: TextStyle(
            fontSize: textSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: AppColors.gris,
          ),
        ),
      ],
    );
  }

  // Méthode pour imprimer la vente
  void _imprimerVente(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImprimerPdfVentes(
          vente: vente,
          title: 'Impression de la vente ${vente.idVente}',
          logoPath: 'assets/images/ilhami.png',
        ),
      ),
    );
  }
}