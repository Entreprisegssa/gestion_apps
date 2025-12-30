import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

typedef OnAjustementCallback = void Function(Map<String, dynamic> produit);

class ModelListeProduitAjustement extends StatelessWidget {
  final List<Map<String, dynamic>> produits;
  final String? bonNumero;
  final String? fournisseur;
  final String? dateCreation;
  final OnAjustementCallback onAjusterTap;
  final bool isLoading;
  final int crossAxisCount; // Nombre de produits par ligne

  const ModelListeProduitAjustement({
    Key? key,
    required this.produits,
    required this.onAjusterTap,
    this.bonNumero,
    this.fournisseur,
    this.dateCreation,
    this.isLoading = false,
    this.crossAxisCount = 2, // 2 produits par ligne par défaut
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête avec informations du bon
        if (bonNumero != null) _buildBonHeader(),

        // Titre de la section
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Produits à ajuster',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.noir,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${produits.length} produit${produits.length > 1 ? 's' : ''}',
                  style: TextStyle(
                    color: AppColors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Liste des produits
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : produits.isEmpty
                  ? _buildEmptyState()
                  : _buildProductList(),
        ),
      ],
    );
  }

  // En-tête avec les informations du bon
  Widget _buildBonHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.vert.withOpacity(0.1),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(15),
          bottomRight: Radius.circular(15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long,
                color: AppColors.vert,
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                'Bon N° $bonNumero',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.noir,
                ),
              ),
              const Spacer(),
              if (dateCreation != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300)),
                  child: Text(
                    dateCreation!,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (fournisseur != null)
            Row(
              children: [
                Icon(
                  Icons.store,
                  size: 16,
                  color: Colors.grey.shade700,
                ),
                const SizedBox(width: 5),
                Text(
                  'Fournisseur: $fournisseur',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // État vide (aucun produit)
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 60,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun produit disponible',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sélectionnez un bon pour voir ses produits',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  // Liste des produits avec cartes
  Widget _buildProductList() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount, // Utiliser la valeur du paramètre
        childAspectRatio: 1.5,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: produits.length,
      itemBuilder: (context, index) {
        final produit = produits[index];

        return _buildProductCard(produit);
      },
    );
  }

  // Carte de produit
  Widget _buildProductCard(Map<String, dynamic> produit) {
    // Valeurs sécurisées en cas de null
    final nom = produit['nom'] ?? 'Produit sans nom';
    final quantite = produit['qte'] ?? 0;
    final unite = produit['unite'] ?? '';
    final prixAchat = produit['prixAchat'];

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      elevation: 3,
      shadowColor: Colors.black.withOpacity(0.1),
      child: InkWell(
        onTap: () => onAjusterTap(produit),
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nom du produit avec badge de quantité
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      nom,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.vert.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$quantite $unite',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.vert,
                      ),
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // Prix et bouton d'ajustement
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Prix
                  if (prixAchat != null)
                    Text(
                      '$prixAchat FCFA',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                  // Bouton d'ajustement
                  ElevatedButton.icon(
                    onPressed: () => onAjusterTap(produit),
                    icon: const Icon(
                      Icons.edit,
                      size: 16,
                    ),
                    label: const Text('Ajuster'),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: AppColors.orange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
