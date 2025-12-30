import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

/// Composant pour afficher une ligne de produit en version mobile
class LigneProduitCentreDeControleMobile extends StatelessWidget {
  /// ID du produit
  final String idProduit;

  /// ID du magasin
  final String idMagasin;

  /// Nom du produit
  final String nomProduit;

  /// Catégorie du produit
  final String categorie;

  /// Quantité du produit
  final num quantite;

  /// Quantité critique du produit
  final num quantiteCritique;

  /// Unité de mesure (kg, pièce, etc.)
  final String unite;

  /// Prix d'achat
  final String prixAchat;

  /// Prix de vente
  final String prixVente;

  /// Callback lorsqu'on clique sur l'icône d'édition
  final Function()? onEdit;

  /// Callback pour désactiver le produit
  final Function()? onToggleStatus;

  /// Callback pour mettre à jour la quantité critique
  final Function(String idProduit, String idMagasin, int nouvelleQteCritique)?
      onUpdateQteCritique;

  /// Si le produit est disponible
  final bool disponible;

  const LigneProduitCentreDeControleMobile({
    Key? key,
    required this.idProduit,
    required this.idMagasin,
    required this.nomProduit,
    required this.categorie,
    required this.quantite,
    required this.quantiteCritique,
    required this.unite,
    required this.prixAchat,
    required this.prixVente,
    this.onEdit,
    this.onToggleStatus,
    this.onUpdateQteCritique,
    this.disponible = true,
  }) : super(key: key);

  // Affiche une boîte de dialogue pour modifier la quantité critique
// Affiche une boîte de dialogue pour modifier la quantité critique
  void _showQteCritiqueDialog(BuildContext context) {
    final TextEditingController controller =
        TextEditingController(text: quantiteCritique.toString());

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text('Modifier la quantité critique',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: Container(
            width: MediaQuery.of(context).size.width * 0.8,
            constraints: BoxConstraints(
              maxWidth: 400,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Informations du produit (non modifiables)
                Text(
                  nomProduit,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),

                Text(
                  'Catégorie: $categorie',
                  style: TextStyle(
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 4),

                Text(
                  'Quantité actuelle: $quantite $unite',
                  style: TextStyle(
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 20),

                // Champ de saisie pour la quantité critique
                Text(
                  'Quantité critique:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8),

                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: BorderSide(
                        color: const Color(0xFFEEEEEE),
                        width: 1.0,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 14.0),
                    filled: true,
                    fillColor: Colors.grey[50],
                    suffixText: unite,
                  ),
                  autofocus: true,
                ),
              ],
            ),
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 10.0),
                    backgroundColor: Colors.black,
                  ),
                  child: const Text(
                    'Annuler',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Convertir en entier et appeler le callback
                    final int? nouvelleQteCritique =
                        int.tryParse(controller.text);
                    if (nouvelleQteCritique != null &&
                        onUpdateQteCritique != null) {
                      onUpdateQteCritique!(
                          idProduit, idMagasin, nouvelleQteCritique);
                      Navigator.of(context).pop();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 10.0),
                  ),
                  child: const Text('Enregistrer',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Vérifier si la quantité est inférieure ou égale à la quantité critique
    final bool estCritique = quantite <= quantiteCritique;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec nom, catégorie et indicateur de disponibilité
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Indicateur de disponibilité
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 5, right: 10),
                decoration: BoxDecoration(
                  color: disponible ? AppColors.vert : Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),

              // Nom et catégorie
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nomProduit,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      categorie,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // Actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Bouton d'édition
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Colors.amber,
                      size: 20,
                    ),
                    onPressed: onEdit,
                    splashRadius: 20,
                    tooltip: 'Modifier',
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),

                  // Bouton pour modifier la quantité critique
                  IconButton(
                    icon: const Icon(
                      Icons.warning_amber_outlined,
                      color: Colors.orange,
                      size: 20,
                    ),
                    onPressed: onUpdateQteCritique != null
                        ? () => _showQteCritiqueDialog(context)
                        : null,
                    splashRadius: 20,
                    tooltip: 'Modifier la quantité critique',
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),

                  // Bouton pour activer/désactiver
                  IconButton(
                    icon: Icon(
                      disponible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: disponible ? AppColors.vert : Colors.grey,
                      size: 20,
                    ),
                    onPressed: onToggleStatus,
                    splashRadius: 20,
                    tooltip: disponible ? 'Désactiver' : 'Activer',
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Informations produit
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Quantité et unité avec indicateur visuel si critique
              Expanded(
                child: _buildInfoField(
                  'Quantité',
                  '$quantite $unite',
                  isWarning: estCritique,
                ),
              ),

              // Prix d'achat avec unité
              // Expanded(
              //   child: _buildInfoField(
              //     'Prix d\'achat',
              //     '$prixAchat',
              //   ),
              // ),

              // Prix de vente avec unité
              Expanded(
                child: _buildInfoField(
                  'Prix de vente',
                  '$prixVente',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper pour construire les champs d'information
  Widget _buildInfoField(String label, String value, {bool isWarning = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isWarning ? FontWeight.bold : FontWeight.w500,
                color: isWarning ? Colors.red : null,
              ),
            ),
            if (isWarning)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 14,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
