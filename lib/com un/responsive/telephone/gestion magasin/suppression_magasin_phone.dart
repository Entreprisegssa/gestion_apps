// responsive/telephone/gestion magasin/widget_delete_magasin_phone.dart

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/variable/couleur.dart';

class DeleteConfirmationDialogPhone extends StatelessWidget {
  final Magasin magasin;
   final DonneesMagasins dbMagasins;
  final VoidCallback onConfirm;

  const DeleteConfirmationDialogPhone({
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
          fontSize: 18,
        ),
      ),
      content: Container(
        width: MediaQuery.of(context).size.width * 0.8,
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icône d'avertissement
            _buildWarningIcon(),

            const SizedBox(height: 16),

            // Message de confirmation
            Text(
              'Êtes-vous sûr de vouloir désactiver ce $etablissementLabel :',
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.gris,
              ),
            ),

            const SizedBox(height: 8),

            // Nom du magasin en évidence
            _buildMagasinNameBox(),

            const SizedBox(height: 16),

            // Informations supplémentaires
            _buildMagasinInfo(),

            const SizedBox(height: 8),

            // Texte d'avertissement
            const Text(
              'Cette action peut être annulée en réactivant l\'établissement.',
              style: TextStyle(
                color: Colors.deepOrange,
                fontStyle: FontStyle.italic,
                fontSize: 13,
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
    );
  }

  Widget _buildWarningIcon() {
    return Center(
      child: Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.block,
          color: Colors.red,
          size: 40,
        ),
      ),
    );
  }

  Widget _buildMagasinNameBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        magasin.nom,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
          color: AppColors.gris,
        ),
      ),
    );
  }

  Widget _buildMagasinInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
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
              Icon(Icons.location_city, size: 16, color: AppColors.orange),
              const SizedBox(width: 8),
              Text(
                'Ville : ${magasin.ville}',
                style: const TextStyle(
                  color: AppColors.gris,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.store, size: 16, color: AppColors.orange),
              const SizedBox(width: 8),
              Text(
                'Type : ${magasin.type}',
                style: const TextStyle(
                  color: AppColors.gris,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          if (magasin.nombreEmployes != null && magasin.nombreEmployes! > 0) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.people, size: 16, color: AppColors.orange),
                const SizedBox(width: 8),
                Text(
                  'Employés : ${magasin.nombreEmployes}',
                  style: const TextStyle(
                    color: AppColors.gris,
                    fontSize: 14,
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
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.deepOrange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.deepOrange.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning, color: Colors.deepOrange, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ce $etablissementLabel contient des employés qui seront désaffectés.',
                style: const TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 13,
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
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              backgroundColor: Colors.grey[200],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text(
              'ANNULER',
              style: TextStyle(
                color: AppColors.gris,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),

        const SizedBox(width: 16),

        // Bouton Désactiver
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            icon: const Icon(Icons.block, color: Colors.white, size: 18),
            label: const Text(
              'Désactiver',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
      ],
    );
  }
}