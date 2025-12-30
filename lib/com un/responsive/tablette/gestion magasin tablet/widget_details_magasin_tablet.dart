// responsive/tablette/gestion magasin/details_magasin_tablet.dart

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';

import 'package:gestion_apps/variable/couleur.dart';

class MagasinDetailsDialogTablet extends StatelessWidget {
  final Magasin magasin;
  final DonneesMagasins dbMagasins;
  final bool canEdit;
  final VoidCallback? onEdit;

  const MagasinDetailsDialogTablet({
    Key? key,
    required this.magasin,
    required this.dbMagasins,
    this.canEdit = false,
    this.onEdit,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final shouldHaveProducts = dbMagasins.shouldInitializeProducts(magasin.type);
    
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.6, // Plus large pour tablette
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700), // Plus grand
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // En-tête
            _buildHeader(shouldHaveProducts),
            
            // Contenu
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24), // Plus de padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailRow(Icons.location_city, 'Ville', magasin.ville),
                    _buildDetailRow(Icons.people, 'Employés', '${magasin.nombreEmployes ?? 0}'),
                    _buildDetailRow(
                      Icons.check_circle,
                      'Configuration',
                      (magasin.setupComplete ?? false) ? 'Terminée' : 'En cours',
                      valueColor: (magasin.setupComplete ?? false) ? Colors.green : Colors.orange,
                    ),
                    
                    const SizedBox(height: 20),
                    
                    _buildFeatureInfo(shouldHaveProducts),
                  ],
                ),
              ),
            ),
            
            // Actions
            _buildActions(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool shouldHaveProducts) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.all(24), // Plus de padding
      child: Row(
        children: [
          Icon(
            shouldHaveProducts ? Icons.storefront : Icons.warehouse,
            color: Colors.white,
            size: 40, // Plus grand pour tablette
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  magasin.nom,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22, // Plus grand pour tablette
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  magasin.type,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 16, // Plus grand pour tablette
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16), // Plus d'espace
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8), // Plus de padding
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: AppColors.orange), // Plus grand
          ),
          const SizedBox(width: 16),
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: AppColors.gris,
              fontSize: 16, // Plus grand pour tablette
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? Colors.black87,
                fontWeight: FontWeight.w600,
                fontSize: 16, // Plus grand pour tablette
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureInfo(bool shouldHaveProducts) {
    return Container(
      padding: const EdgeInsets.all(16), // Plus de padding
      decoration: BoxDecoration(
        color: AppColors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            shouldHaveProducts ? Icons.point_of_sale : Icons.inventory_2,
            color: AppColors.orange,
            size: 24, // Plus grand
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              shouldHaveProducts 
                  ? 'Établissement avec vente et prix'
                  : 'Établissement de stockage uniquement',
              style: TextStyle(
                color: AppColors.orange,
                fontWeight: FontWeight.w600,
                fontSize: 16, // Plus grand pour tablette
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24), // Plus de padding
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16), // Plus grand
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text(
                'Fermer',
                style: TextStyle(fontSize: 16), // Plus grand
              ),
            ),
          ),
          if (canEdit && onEdit != null) ...[
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onEdit!();
                },
                icon: const Icon(Icons.edit, size: 20),
                label: const Text(
                  'Modifier',
                  style: TextStyle(fontSize: 16), // Plus grand
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}