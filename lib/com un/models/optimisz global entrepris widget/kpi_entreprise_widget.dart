import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class EntrepriseKPIWidget extends StatelessWidget {
  final Map<String, dynamic> rapportGlobal;
  final bool compactMode; // Paramètre pour mode mobile/tablette

  const EntrepriseKPIWidget({
    Key? key,
    required this.rapportGlobal,
    this.compactMode = false, // Par défaut, mode tablette/desktop
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final formatNumber = NumberFormat.compact(locale: 'fr_FR');

    // Extraire les données KPI du rapport global
    final Map<String, dynamic> totauxData = rapportGlobal['totaux'] ?? {};
    final Map<String, dynamic> ventesData = totauxData['ventes'] ?? {};
    final Map<String, dynamic> stockData = totauxData['stock'] ?? {};
    final Map<String, dynamic> transfertsData = totauxData['transferts'] ?? {};
    final Map<String, dynamic> ajustementsData =
        totauxData['ajustements'] ?? {};
    final Map<String, dynamic> entreesData =
        totauxData['entrees'] ?? {}; // Ajout des entrées
    final Map<String, dynamic> metadata = rapportGlobal['metadata'] ?? {};
    final List<dynamic> magasinsPerformance =
        rapportGlobal['performances'] ?? [];

    // Adapter les paramètres en fonction du mode (compact ou standard)
    final double cardHeight = compactMode ? 70.0 : 90.0;
    final double titleFontSize = compactMode ? 11.0 : 13.0;
    final double valueFontSize = compactMode ? 13.0 : 15.0;
    final double subValueFontSize = compactMode ? 10.0 : 11.0;
    final double iconSize = compactMode ? 14.0 : 16.0;
    final double containerPadding = compactMode ? 12.0 : 16.0;
    final double cardPadding = compactMode ? 8.0 : 10.0;
    final double cardSpacing = compactMode ? 6.0 : 8.0;

    return Container(
      padding: EdgeInsets.all(containerPadding),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Performance',
                style: TextStyle(
                  fontSize: compactMode ? 14.0 : 16.0,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              if (metadata['derniereMiseAJour'] != null)
                Text(
                  'Mis à jour: ${_formatMetadataDate(metadata['derniereMiseAJour'])}',
                  style: TextStyle(
                    fontSize: compactMode ? 10.0 : 11.0,
                    color: Colors.grey,
                  ),
                ),
            ],
          ),
          SizedBox(height: compactMode ? 12.0 : 16.0),

          // Lignes de KPIs adaptées selon le mode
          compactMode
              ? _buildMobileKPIRows(
                  formatCurrency,
                  formatNumber,
                  ventesData,
                  stockData,
                  transfertsData,
                  ajustementsData,
                  entreesData, // Ajout des entrées
                  metadata,
                  cardHeight,
                  cardSpacing,
                  cardPadding,
                  titleFontSize,
                  valueFontSize,
                  subValueFontSize,
                  iconSize)
              : _buildTabletKPIRows(
                  formatCurrency,
                  formatNumber,
                  ventesData,
                  stockData,
                  transfertsData,
                  ajustementsData,
                  entreesData, // Ajout des entrées
                  metadata,
                  cardHeight,
                  cardSpacing,
                  cardPadding,
                  titleFontSize,
                  valueFontSize,
                  subValueFontSize,
                  iconSize), // Affichage compact des meilleures performances magasins en mode mobile
          if (magasinsPerformance.isNotEmpty && compactMode) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Top magasins',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                Text(
                  'Voir tous',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF4B39EF),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Liste verticale des 3 meilleurs magasins
            Column(
              children: magasinsPerformance.take(3).map((magasin) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Color(0xFF4B39EF).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.store, size: 14, color: Color(0xFF4B39EF)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            magasin['magasinNom'] ?? 'Magasin',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF4B39EF),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          formatCurrency.format(magasin['ventes'] ?? 0) + ' F',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4B39EF),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // Construire les rangées de KPIs pour le mode mobile (2 par ligne)
  Widget _buildMobileKPIRows(
    NumberFormat formatCurrency,
    NumberFormat formatNumber,
    Map<String, dynamic> ventesData,
    Map<String, dynamic> stockData,
    Map<String, dynamic> transfertsData,
    Map<String, dynamic> ajustementsData,
    Map<String, dynamic> entreesData, // Nouveau paramètre
    Map<String, dynamic> metadata,
    double cardHeight,
    double cardSpacing,
    double cardPadding,
    double titleFontSize,
    double valueFontSize,
    double subValueFontSize,
    double iconSize,
  ) {
    return Column(
      children: [
        // Ligne 1: Chiffre d'affaires et Nombre de ventes
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'Chiffre d\'affaires',
                value: formatCurrency.format(ventesData['montant'] ?? 0) + ' F',
                subValue: '${metadata['nombreMagasins'] ?? 0} magasins',
                icon: Icons.monetization_on,
                iconColor: const Color(0xFF4B39EF),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),
            Expanded(
              child: _buildKpiCard(
                title: 'Ventes réalisées',
                value: '${ventesData['nombreVentes'] ?? 0}',
                subValue: '${ventesData['nombreProduits'] ?? 0} produits',
                icon: Icons.receipt_long,
                iconColor: const Color(0xFF2EC947),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
          ],
        ),
        SizedBox(height: cardSpacing),

        // Ligne 2: Panier moyen et CA Moyen par magasin
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'Panier moyen',
                value: formatCurrency.format(ventesData['panierMoyen'] ?? 0) +
                    ' F',
                icon: Icons.shopping_cart,
                iconColor: const Color(0xFF3F51B5),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),
            Expanded(
              child: _buildKpiCard(
                title: 'CA/Magasin',
                value: formatCurrency.format(
                      metadata['nombreMagasins'] != null &&
                              metadata['nombreMagasins'] > 0
                          ? (ventesData['montant'] ?? 0) /
                              metadata['nombreMagasins']
                          : 0,
                    ) +
                    ' F',
                icon: Icons.store,
                iconColor: const Color(0xFF795548),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
          ],
        ),
        SizedBox(height: cardSpacing),

        // Ligne 3: Valeur Stock et Stock Critique
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'Valeur Stock',
                value: formatCurrency.format(stockData['valeur'] ?? 0) + ' F',
                icon: Icons.inventory,
                iconColor: const Color(0xFFFFA000),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),
            Expanded(
              child: _buildKpiCard(
                title: 'Stock Critique',
                value: '${stockData['nombreProduitsStockCritique'] ?? 0}',
                subValue:
                    '${stockData['nombreProduitsStockNul'] ?? 0} en rupture',
                icon: Icons.warning_amber_rounded,
                iconColor: (stockData['nombreProduitsStockNul'] ?? 0) > 0
                    ? Colors.red.shade400
                    : Colors.orange.shade400,
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
          ],
        ),
        SizedBox(height: cardSpacing),

        // NOUVELLE LIGNE: Entrées en stock
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'Entrées Stock',
                value: formatCurrency.format(entreesData['valeur'] ?? 0) + ' F',
                subValue: '${entreesData['nombreBons'] ?? 0} bons',
                icon: Icons.inventory_2,
                iconColor: const Color(0xFF673AB7), // Violet
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),
            Expanded(
              child: _buildKpiCard(
                title: 'Ratio E/V',
                value:
                    ventesData['montant'] != null && ventesData['montant'] > 0
                        ? ((entreesData['valeur'] ?? 0) / ventesData['montant'])
                            .toStringAsFixed(2)
                        : '0',
                subValue: 'approvisionnement',
                icon: Icons.compare_arrows,
                iconColor: const Color(0xFF3949AB), // Indigo
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Construire les rangées de KPIs pour le mode tablette (4 par ligne)
  Widget _buildTabletKPIRows(
    NumberFormat formatCurrency,
    NumberFormat formatNumber,
    Map<String, dynamic> ventesData,
    Map<String, dynamic> stockData,
    Map<String, dynamic> transfertsData,
    Map<String, dynamic> ajustementsData,
    Map<String, dynamic> entreesData, // Nouveau paramètre
    Map<String, dynamic> metadata,
    double cardHeight,
    double cardSpacing,
    double cardPadding,
    double titleFontSize,
    double valueFontSize,
    double subValueFontSize,
    double iconSize,
  ) {
    return Column(
      children: [
        // Première ligne de KPIs
        Row(
          children: [
            // KPI 1: Chiffre d'affaires global
            Expanded(
              child: _buildKpiCard(
                title: 'Chiffre d\'affaires',
                value: formatCurrency.format(ventesData['montant'] ?? 0) + ' F',
                subValue: '${metadata['nombreMagasins'] ?? 0} magasins',
                icon: Icons.monetization_on,
                iconColor: const Color(0xFF4B39EF),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 2: Nombre de ventes
            Expanded(
              child: _buildKpiCard(
                title: 'Ventes réalisées',
                value: '${ventesData['nombreVentes'] ?? 0}',
                subValue: '${ventesData['nombreProduits'] ?? 0} produits',
                icon: Icons.receipt_long,
                iconColor: const Color(0xFF2EC947),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 3: Panier moyen
            Expanded(
              child: _buildKpiCard(
                title: 'Panier moyen',
                value: formatCurrency.format(ventesData['panierMoyen'] ?? 0) +
                    ' F',
                icon: Icons.shopping_cart,
                iconColor: const Color(0xFF3F51B5),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 4: CA Moyen par magasin
            Expanded(
              child: _buildKpiCard(
                title: 'CA/Magasin',
                value: formatCurrency.format(
                      metadata['nombreMagasins'] != null &&
                              metadata['nombreMagasins'] > 0
                          ? (ventesData['montant'] ?? 0) /
                              metadata['nombreMagasins']
                          : 0,
                    ) +
                    ' F',
                icon: Icons.store,
                iconColor: const Color(0xFF795548),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
          ],
        ),
        SizedBox(height: cardSpacing),

        // Deuxième ligne de KPIs
        Row(
          children: [
            // KPI 5: Valeur totale du stock
            Expanded(
              child: _buildKpiCard(
                title: 'Valeur Stock',
                value: formatCurrency.format(stockData['valeur'] ?? 0) + ' F',
                icon: Icons.inventory,
                iconColor: const Color(0xFFFFA000),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 6: Produits en stock critique
            Expanded(
              child: _buildKpiCard(
                title: 'Stock Critique',
                value: '${stockData['nombreProduitsStockCritique'] ?? 0}',
                subValue:
                    '${stockData['nombreProduitsStockNul'] ?? 0} en rupture',
                icon: Icons.warning_amber_rounded,
                iconColor: (stockData['nombreProduitsStockNul'] ?? 0) > 0
                    ? Colors.red.shade400
                    : Colors.orange.shade400,
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 7: Total des transferts
            Expanded(
              child: _buildKpiCard(
                title: 'Transferts',
                value: '${transfertsData['entrants'] ?? 0}',
                subValue: '${transfertsData['sortants'] ?? 0} sortants',
                icon: Icons.swap_horiz,
                iconColor: const Color(0xFF9C27B0),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 8: Ajustements
            Expanded(
              child: _buildKpiCard(
                title: 'Ajustements',
                value: '${ajustementsData['total'] ?? 0}',
                icon: Icons.edit,
                iconColor: const Color(0xFF607D8B),
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
          ],
        ),

        // NOUVELLE LIGNE: Troisième ligne pour les entrées en stock
        SizedBox(height: cardSpacing),
        Row(
          children: [
            // KPI 9: Valeur des Entrées
            Expanded(
              child: _buildKpiCard(
                title: 'Valeur Entrées',
                value: formatCurrency.format(entreesData['valeur'] ?? 0) + ' F',
                icon: Icons.inventory_2,
                iconColor: const Color(0xFF673AB7), // Violet
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 10: Nombre de Bons
            Expanded(
              child: _buildKpiCard(
                title: 'Bons d\'entrée',
                value: '${entreesData['nombreBons'] ?? 0}',
                subValue: 'bons',
                icon: Icons.receipt_long,
                iconColor: const Color(0xFF009688), // Teal
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 11: Ratio Entrées/Ventes
            Expanded(
              child: _buildKpiCard(
                title: 'Ratio E/V',
                value:
                    ventesData['montant'] != null && ventesData['montant'] > 0
                        ? ((entreesData['valeur'] ?? 0) / ventesData['montant'])
                            .toStringAsFixed(2)
                        : '0',
                subValue: 'approvisionnement',
                icon: Icons.compare_arrows,
                iconColor: const Color(0xFF3949AB), // Indigo
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 12: Quantité Entrées
            Expanded(
              child: _buildKpiCard(
                title: 'Qté Entrées',
                value: formatNumber.format(entreesData['quantite'] ?? 0),
                subValue: 'unités',
                icon: Icons.add_shopping_cart,
                iconColor: const Color(0xFF00BCD4), // Cyan
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatMetadataDate(dynamic dateValue) {
    try {
      if (dateValue is DateTime) {
        return DateFormat('dd/MM/yyyy HH:mm').format(dateValue);
      } else if (dateValue is Map && dateValue.containsKey('_seconds')) {
        // Si c'est un Timestamp Firestore en format JSON
        final seconds = dateValue['_seconds'] as int;
        final date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
        return DateFormat('dd/MM/yyyy HH:mm').format(date);
      } else if (dateValue != null) {
        // Essayer de convertir en Timestamp Firestore
        try {
          final timestamp = dateValue as dynamic;
          final date = timestamp.toDate() as DateTime;
          return DateFormat('dd/MM/yyyy HH:mm').format(date);
        } catch (e) {
          // Si la conversion échoue, retourner une chaîne par défaut
          return 'Date inconnue';
        }
      }
    } catch (e) {
      print('Erreur lors du formatage de la date: $e');
    }
    return 'Date inconnue';
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    String? trend,
    bool isPositiveTrend = true,
    required IconData icon,
    required Color iconColor,
    String? subValue,
    bool showTrend = false,
    required double height,
    required double padding,
    required double titleFontSize,
    required double valueFontSize,
    required double subValueFontSize,
    required double iconSize,
  }) {
    return Container(
      padding:
          EdgeInsets.symmetric(horizontal: padding, vertical: padding * 0.8),
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey[50],
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: titleFontSize,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: iconSize, color: iconColor),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: valueFontSize,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (subValue != null)
            Text(
              subValue,
              style: TextStyle(
                fontSize: subValueFontSize,
                color: Colors.grey,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          if (showTrend && trend != null)
            Row(
              children: [
                Icon(
                  isPositiveTrend ? Icons.arrow_upward : Icons.arrow_downward,
                  size: iconSize - 6,
                  color: isPositiveTrend ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 2),
                Text(
                  trend,
                  style: TextStyle(
                    fontSize: subValueFontSize,
                    color: isPositiveTrend ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
