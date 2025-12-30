import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ModelHistoriqueAjustement extends StatelessWidget {
  final List<Map<String, dynamic>> ajustements;
  final bool isLoading;
  final ScrollController? scrollController;
  final bool isMobile;

  const ModelHistoriqueAjustement({
    Key? key,
    required this.ajustements,
    required this.isLoading,
    this.scrollController,
    this.isMobile = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Pour le mode mobile (dans un bottom sheet), on ne montre pas l'en-tête
    // puisqu'il sera géré par le bottom sheet lui-même
    if (isMobile) {
      return _buildAjustementsList(context);
    }

    // Pour le mode desktop/tablet, on montre l'en-tête complet
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Row(
            children: [
              Icon(
                Icons.history,
                color: Colors.orange.shade700,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Historique des ajustements',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade700,
                ),
              ),
              const Spacer(),
              if (ajustements.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${ajustements.length} ajustement(s)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),

          // Liste des ajustements
          Expanded(
            child: _buildAjustementsList(context),
          ),
        ],
      ),
    );
  }

  Widget _buildAjustementsList(BuildContext context) {
    return isLoading
        ? const Center(child: CircularProgressIndicator())
        : ajustements.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: isMobile ? 36 : 48,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Aucun ajustement trouvé',
                      style: TextStyle(
                        fontSize: isMobile ? 14 : 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Les ajustements effectués sur ce bon apparaîtront ici',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isMobile ? 12 : 14,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                controller: scrollController,
                padding: EdgeInsets.symmetric(
                    vertical: 16, horizontal: isMobile ? 16 : 0),
                itemCount: ajustements.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final ajustement = ajustements[index];
                  return _buildAjustementItem(context, ajustement);
                },
              );
  }

  Widget _buildAjustementItem(
      BuildContext context, Map<String, dynamic> ajustement) {
    // Récupérer les informations de l'ajustement
    final bool isAugmentation = ajustement['typeAjustement'] == 'augmentation';
    final DateTime date = ajustement.containsKey('dateAjustement')
        ? (ajustement['dateAjustement'] as Timestamp).toDate()
        : DateTime.now();
    final String formattedDate = DateFormat('dd/MM/yyyy à HH:mm').format(date);
    final String nomProduit = ajustement['nomProduit'] ?? 'Produit inconnu';
    final String unite = ajustement['unite'] ?? '';

    // Pour l'affichage plus clair - quantités du stock global avant/après
    final num quantiteAvant = ajustement['quantiteAvant'] ?? 0;
    final num quantiteApres = ajustement['quantiteApres'] ?? 0;
    final num difference = ajustement['difference'] ?? 0;

    // Quantité du bon (pour référence)
    final num quantiteInitialeBon = ajustement['quantiteInitialeBon'] ?? 0;

    final String motif = ajustement['motif'] ?? 'Aucun motif fourni';

    // Adapter les tailles pour le mobile si nécessaire
    final double iconSize = isMobile ? 16 : 20;
    final double mainFontSize = isMobile ? 14 : 16;
    final double secondaryFontSize = isMobile ? 11 : 12;
    final double detailFontSize = isMobile ? 12 : 14;
    final double padding = isMobile ? 12 : 16;

    return Card(
      elevation: 0,
      color: isAugmentation ? Colors.green.shade50 : Colors.red.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isAugmentation ? Colors.green.shade200 : Colors.red.shade200,
          width: 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec date et type d'ajustement
            Row(
              children: [
                Icon(
                  isAugmentation ? Icons.add_circle : Icons.remove_circle,
                  color: isAugmentation ? Colors.green : Colors.red,
                  size: iconSize,
                ),
                const SizedBox(width: 8),
                Text(
                  isAugmentation ? 'Ajout au stock' : 'Retrait du stock',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: secondaryFontSize + 1,
                    color: isAugmentation
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                  ),
                ),
                const Spacer(),
                Text(
                  formattedDate,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: secondaryFontSize,
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 8 : 12),

            // Nom du produit
            Text(
              nomProduit,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: mainFontSize,
              ),
            ),
            SizedBox(height: isMobile ? 8 : 10),

            // Afficher la quantité avant/après dans le stock global
            Row(
              children: [
                _buildInfoBadge('Stock avant', '$quantiteAvant $unite',
                    Colors.grey.shade200, Colors.grey.shade800, isMobile),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward,
                  color: Colors.grey.shade500,
                  size: iconSize - 2,
                ),
                const SizedBox(width: 8),
                _buildInfoBadge(
                    'Stock après',
                    '$quantiteApres $unite',
                    isAugmentation
                        ? Colors.green.shade200
                        : Colors.red.shade200,
                    isAugmentation
                        ? Colors.green.shade800
                        : Colors.red.shade800,
                    isMobile),
              ],
            ),

            SizedBox(height: isMobile ? 8 : 10),

            // Quantité ajustée avec badge
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 8 : 10,
                      vertical: isMobile ? 4 : 5),
                  decoration: BoxDecoration(
                    color: isAugmentation
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isAugmentation
                          ? Colors.green.shade300
                          : Colors.red.shade300,
                    ),
                  ),
                  child: Text(
                    '${isAugmentation ? "+" : "-"}${difference.abs()} $unite',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: secondaryFontSize + 1,
                      color: isAugmentation
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (quantiteInitialeBon > 0)
                  Expanded(
                    child: Text(
                      'Quantité dans le bon: $quantiteInitialeBon $unite',
                      style: TextStyle(
                        fontSize: secondaryFontSize,
                        color: Colors.grey.shade600,
                        fontStyle: FontStyle.italic,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),

            SizedBox(height: isMobile ? 8 : 10),

            // Motif
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(isMobile ? 8 : 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Motif:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: secondaryFontSize,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    motif,
                    style: TextStyle(
                      fontSize: detailFontSize,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBadge(String label, String value, Color bgColor,
      Color textColor, bool isMobile) {
    final double labelSize = isMobile ? 9 : 10;
    final double valueSize = isMobile ? 11 : 12;

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 8 : 10, vertical: isMobile ? 4 : 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: labelSize,
              color: textColor.withOpacity(0.7),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: valueSize,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
