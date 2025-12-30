import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class DetailsBonPhone extends StatefulWidget {
  final EntreeEnStock entreeStock;
  final VoidCallback onClose;

  const DetailsBonPhone ({
    Key? key,
    required this.entreeStock,
    required this.onClose,
  }) : super(key: key);

  @override
  State<DetailsBonPhone> createState() => _DetailsBonPhoneState();
}

class _DetailsBonPhoneState extends State<DetailsBonPhone > {
  // Formater la date pour l'affichage
  String _formatDate(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy').format(dateTime);
  }

  // Calculer le total d'un bon
  num _calculateTotal(List<ModelProduitBon> produits) {
    num total = 0;
    for (var produit in produits) {
      total += produit.prixAchat * produit.qte;
    }
    return total;
  }

  // Widget helper pour afficher une ligne d'information
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120, // Réduit pour l'écran téléphone
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.gris),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.blanc,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Poignée de défilement
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          
          // En-tête avec titre
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Bon d\'entrée n° ${widget.entreeStock.numBon}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),

          const Divider(),

          // Contenu avec les détails du bon
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec informations générales
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.vert.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.vert.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.receipt_outlined,
                              color: AppColors.vert,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Informations du bon",
                                style: TextStyle(
                                  color: AppColors.vert,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Informations du bon
                        _buildInfoRow('Fournisseur:', widget.entreeStock.fournisseur),
                        _buildInfoRow('Date de livraison:', _formatDate(widget.entreeStock.dateLivraison.toDate())),
                        _buildInfoRow('Nombre de produits:', '${widget.entreeStock.produits.length}'),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Liste des produits
                  const Text(
                    'Produits du bon:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.gris,
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Liste des produits (adaptée pour mobile)
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.entreeStock.produits.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      color: Colors.grey.shade300,
                    ),
                    itemBuilder: (context, index) {
                      final produit = widget.entreeStock.produits[index];
                      final total = produit.prixAchat * produit.qte;
                      
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Nom du produit
                            Text(
                              produit.nom,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.gris,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // Informations sur deux colonnes
                            Row(
                              children: [
                                // Colonne gauche: Quantité et unité
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Quantité: ${produit.qte} ${produit.unite}',
                                        style: TextStyle(
                                          color: AppColors.gris,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Prix unitaire: ${produit.prixAchat} FCFA',
                                        style: TextStyle(
                                          color: AppColors.gris,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Colonne droite: Prix total
                                Text(
                                  '${total} FCFA',
                                  style: TextStyle(
                                    color: AppColors.gris,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Total du bon
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TOTAL:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.gris,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '${_calculateTotal(widget.entreeStock.produits)} FCFA',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.orange,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bouton de fermeture en bas
          Container(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: widget.onClose,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.vert,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'FERMER',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}