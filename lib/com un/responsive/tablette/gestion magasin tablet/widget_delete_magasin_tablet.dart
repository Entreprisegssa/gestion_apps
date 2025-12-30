// responsive/tablette/gestion magasin/widget_delete_magasin_tablet.dart

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/variable/couleur.dart';

class DeleteConfirmationDialogTablet extends StatelessWidget {
   final Magasin magasin;
  final DonneesMagasins dbMagasins;
  final VoidCallback onConfirm;

  const DeleteConfirmationDialogTablet({
    Key? key,
    required this.magasin,
    required this.dbMagasins,
    required this.onConfirm,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final etablissementLabel = dbMagasins.getEtablissementLabel(magasin.type);

    return AlertDialog(
      backgroundColor: AppColors.blanc,
      title: Text(
        'Désactiver le $etablissementLabel',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.gris,
          fontSize: 20, // Plus grand pour tablette
        ),
      ),
      content: Container(
        width: MediaQuery.of(context).size.width * 0.7, // Plus large pour tablette
        constraints: const BoxConstraints(maxWidth: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icône d'avertissement
            _buildWarningIcon(),

            const SizedBox(height: 20),

            // Message de confirmation
            Text(
              'Êtes-vous sûr de vouloir désactiver ce $etablissementLabel :',
              style: const TextStyle(
                fontSize: 18, // Plus grand pour tablette
                color: AppColors.gris,
              ),
            ),

            const SizedBox(height: 12),

            // Nom du magasin en évidence
            _buildMagasinNameBox(),

            const SizedBox(height: 20),

            // Informations supplémentaires
            _buildMagasinInfo(),

            const SizedBox(height: 12),

            // Texte d'avertissement
            const Text(
              'Cette action peut être annulée en réactivant l\'établissement.',
              style: TextStyle(
                color: Colors.deepOrange,
                fontStyle: FontStyle.italic,
                fontSize: 15, // Plus grand pour tablette
              ),
            ),

            // Avertissement supplémentaire pour les magasins avec employés
            if (magasin.nombreEmployes != null && magasin.nombreEmployes! > 0)
              _buildEmployeeWarning(etablissementLabel),
          ],
        ),
      ),
      actions: [
        _buildActions(context, etablissementLabel),
      ],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 24.0),
    );
  }

  Widget _buildWarningIcon() {
    return Center(
      child: Container(
        width: 90, // Plus grand pour tablette
        height: 90,
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.block,
          color: Colors.red,
          size: 50, // Plus grand pour tablette
        ),
      ),
    );
  }

  Widget _buildMagasinNameBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16), // Plus de padding pour tablette
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        magasin.nom,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 18, // Plus grand pour tablette
          color: AppColors.gris,
        ),
      ),
    );
  }

  Widget _buildMagasinInfo() {
    return Container(
      padding: const EdgeInsets.all(16), // Plus de padding pour tablette
      decoration: BoxDecoration(
        color: AppColors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.orange.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_city, size: 20, color: AppColors.orange), // Plus grand
              const SizedBox(width: 12),
              Text(
                'Ville : ${magasin.ville}',
                style: const TextStyle(
                  color: AppColors.gris,
                  fontSize: 16, // Plus grand pour tablette
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.store, size: 20, color: AppColors.orange),
              const SizedBox(width: 12),
              Text(
                'Type : ${magasin.type}',
                style: const TextStyle(
                  color: AppColors.gris,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          if (magasin.nombreEmployes != null && magasin.nombreEmployes! > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.people, size: 20, color: AppColors.orange),
                const SizedBox(width: 12),
                Text(
                  'Employés : ${magasin.nombreEmployes}',
                  style: const TextStyle(
                    color: AppColors.gris,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmployeeWarning(String etablissementLabel) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.deepOrange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.deepOrange.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning, color: Colors.deepOrange, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Ce $etablissementLabel contient des employés qui seront désaffectés.',
                style: const TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 15, // Plus grand pour tablette
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, String etablissementLabel) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Bouton Annuler
        Expanded(
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0), // Plus grand
              backgroundColor: Colors.grey[200],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text(
              'ANNULER',
              style: TextStyle(
                color: AppColors.gris,
                fontWeight: FontWeight.bold,
                fontSize: 16, // Plus grand pour tablette
              ),
            ),
          ),
        ),

        const SizedBox(width: 20),

        // Bouton Désactiver
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            icon: const Icon(Icons.block, color: Colors.white, size: 20),
            label: const Text(
              'Désactiver',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16, // Plus grand pour tablette
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ],
    );
  }
}