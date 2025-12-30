import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MagasinKPIWidget extends StatelessWidget {
  final Map<String, dynamic> rapportMagasin;
  final bool compactMode; // Nouveau paramètre pour le mode mobile

  const MagasinKPIWidget({
    Key? key,
    required this.rapportMagasin,
    this.compactMode = false, // Par défaut, mode tablette/desktop
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final formatNumber = NumberFormat.compact(
        locale:
            'fr_FR'); // Correction ici - déjà défini mais utilisé correctement

    // Extraire les données KPI du rapport magasin
    final Map<String, dynamic> kpiData = rapportMagasin['kpi'] ?? {};
    final Map<String, dynamic> ventesData =
        rapportMagasin['ventes']?['totaux'] ?? {};
    final Map<String, dynamic> stockData =
        rapportMagasin['stock']?['totaux'] ?? {};
    final Map<String, dynamic> transfertsData =
        rapportMagasin['transferts'] ?? {};
    final List<dynamic> vendeurs = rapportMagasin['vendeurs'] ?? [];

    // Ajouter l'extraction des données d'entrées
    final Map<String, dynamic> entreesData =
        rapportMagasin['entrees']?['totaux'] ?? {};
    final Map<String, dynamic> entreesKPI = kpiData['entrees'] ?? {};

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
                'Perfor. Magasin',
                style: TextStyle(
                  fontSize: compactMode ? 14.0 : 16.0,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              if (rapportMagasin['metadata'] != null &&
                  rapportMagasin['metadata']['derniereMiseAJour'] != null)
                Text(
                  'Mis à jour: ${_formatMetadataDate(rapportMagasin['metadata']['derniereMiseAJour'])}',
                  style: TextStyle(
                    fontSize: compactMode ? 10.0 : 11.0,
                    color: Colors.grey,
                  ),
                ),
            ],
          ),
          SizedBox(height: compactMode ? 12.0 : 16.0),

          // Première ligne de KPIs - 2 ou 4 par ligne selon le mode
          compactMode
              ? _buildMobileKPIRows(
                  formatCurrency,
                  kpiData,
                  ventesData,
                  stockData,
                  transfertsData,
                  cardHeight,
                  cardSpacing,
                  cardPadding,
                  titleFontSize,
                  valueFontSize,
                  subValueFontSize,
                  iconSize,
                  formatNumber,
                )
              : _buildTabletKPIRows(
                  formatCurrency,
                  kpiData,
                  ventesData,
                  stockData,
                  transfertsData,
                  cardHeight,
                  cardSpacing,
                  cardPadding,
                  titleFontSize,
                  valueFontSize,
                  subValueFontSize,
                  iconSize,
                  formatNumber,
                ),

          // Version compacte des top vendeurs pour mobile
          if (vendeurs.isNotEmpty && compactMode) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Top vendeurs',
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
            // Liste verticale des 3 meilleurs vendeurs (plus adaptée au format mobile)
            Column(
              children: vendeurs.take(3).map((vendeur) {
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
                        Icon(Icons.person, size: 14, color: Color(0xFF4B39EF)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            vendeur['nom'] ?? 'Vendeur',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF4B39EF),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          formatCurrency.format(vendeur['totalVentes'] ?? 0) +
                              ' F',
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

          // Version compacte des top vendeurs pour mobile
          if (vendeurs.isNotEmpty && compactMode && vendeurs.length >= 1) ...[
            const SizedBox(height: 12),
            Text(
              'Top vendeur',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Color(0xFF4B39EF).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.person, size: 14, color: Color(0xFF4B39EF)),
                  const SizedBox(width: 6),
                  Text(
                    vendeurs[0]['nom'] ?? 'Vendeur 1',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF4B39EF),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    formatCurrency.format(vendeurs[0]['totalVentes'] ?? 0) +
                        ' F',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4B39EF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Construire les rangées de KPIs pour le mode mobile (2 par ligne)
  Widget _buildMobileKPIRows(
    NumberFormat formatCurrency,
    Map<String, dynamic> kpiData,
    Map<String, dynamic> ventesData,
    Map<String, dynamic> stockData,
    Map<String, dynamic> transfertsData,
    double cardHeight,
    double cardSpacing,
    double cardPadding,
    double titleFontSize,
    double valueFontSize,
    double subValueFontSize,
    double iconSize,
    NumberFormat formatNumber,
  ) {
    // Extraire les données d'entrées nécessaires
    final entreesData = rapportMagasin['entrees']?['totaux'] ?? {};
    final entreesKPI = kpiData['entrees'] ?? {};
    final ratioEntreesVentes = entreesKPI['ratioEntreesVentes'] ?? '0';
    final tendanceEntreesValeur = entreesKPI['tendanceValeur'] ?? '0%';
    final tendancePositiveEntrees =
        entreesKPI['tendancePositiveValeur'] ?? false;

    return Column(
      children: [
        // Ligne 1: Chiffre d'affaires et Nombre de ventes
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'Chiffre d\'affaires',
                value: formatCurrency
                        .format(kpiData['chiffreAffaires']?['valeur'] ?? 0) +
                    ' F',
                trend: kpiData['chiffreAffaires']?['tendance'],
                isPositiveTrend:
                    kpiData['chiffreAffaires']?['tendancePositive'] ?? false,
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
                trend: kpiData['nombreVentes']?['tendance'],
                isPositiveTrend:
                    kpiData['nombreVentes']?['tendancePositive'] ?? false,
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

        // Ligne 2: Panier moyen et Ventes/Jour
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'Panier moyen',
                value: formatCurrency
                        .format(kpiData['panierMoyen']?['valeur'] ?? 0) +
                    ' F',
                trend: kpiData['panierMoyen']?['tendance'],
                isPositiveTrend:
                    kpiData['panierMoyen']?['tendancePositive'] ?? false,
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
                title: 'Ventes/Jour',
                value: formatCurrency
                        .format(kpiData['ventesQuotidiennes']?['valeur'] ?? 0) +
                    ' F',
                icon: Icons.today,
                iconColor: const Color(0xFF795548),
                showTrend: false,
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

        // Ligne 3: Valeur Stock et Rotation Stock
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'Valeur Stock',
                value:
                    formatCurrency.format(stockData['valeurTotaleStock'] ?? 0) +
                        ' F',
                subValue:
                    '${stockData['pourcentageCritique'] ?? '0%'} critique',
                icon: Icons.inventory,
                iconColor: const Color(0xFFFFA000),
                showTrend: false,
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
                title: 'Alertes Stock',
                value: '${stockData['nombreProduitsStockCritique'] ?? 0}',
                subValue:
                    '${stockData['nombreProduitsStockNul'] ?? 0} en rupture',
                icon: Icons.warning_amber_rounded,
                iconColor: (stockData['nombreProduitsStockNul'] ?? 0) > 0
                    ? Colors.red.shade400
                    : Colors.orange.shade400,
                showTrend: false,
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

        // Ajouter une quatrième ligne pour les entrées en stock
        SizedBox(height: cardSpacing),
        Row(
          children: [
            // KPI Entrées (Valeur)
            Expanded(
              child: _buildKpiCard(
                title: 'Entrées Stock',
                value: formatCurrency.format(entreesData['valeurTotale'] ?? 0) +
                    ' F',
                trend: tendanceEntreesValeur,
                isPositiveTrend: tendancePositiveEntrees,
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

            // KPI Ratio Entrées/Ventes
            Expanded(
              child: _buildKpiCard(
                title: 'Ratio E/V',
                value: ratioEntreesVentes,
                subValue: '${entreesData['nombreBons'] ?? 0} bons',
                icon: Icons.compare_arrows,
                iconColor: const Color(0xFF009688), // Teal
                showTrend: false,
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
    Map<String, dynamic> kpiData,
    Map<String, dynamic> ventesData,
    Map<String, dynamic> stockData,
    Map<String, dynamic> transfertsData,
    double cardHeight,
    double cardSpacing,
    double cardPadding,
    double titleFontSize,
    double valueFontSize,
    double subValueFontSize,
    double iconSize,
    NumberFormat formatNumber,
  ) {
    // Extraire les données d'entrées nécessaires
    final entreesData = rapportMagasin['entrees']?['totaux'] ?? {};
    final entreesKPI = kpiData['entrees'] ?? {};
    final ratioEntreesVentes = entreesKPI['ratioEntreesVentes'] ?? '0';
    final tendanceEntreesValeur = entreesKPI['tendanceValeur'] ?? '0%';
    final tendancePositiveEntrees =
        entreesKPI['tendancePositiveValeur'] ?? false;

    return Column(
      children: [
        // Première ligne de KPIs
        Row(
          children: [
            // KPI 1: Chiffre d'affaires
            Expanded(
              child: _buildKpiCard(
                title: 'Chiffre d\'affaires',
                value: formatCurrency
                        .format(kpiData['chiffreAffaires']?['valeur'] ?? 0) +
                    ' F',
                trend: kpiData['chiffreAffaires']?['tendance'],
                isPositiveTrend:
                    kpiData['chiffreAffaires']?['tendancePositive'] ?? false,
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
                trend: kpiData['nombreVentes']?['tendance'],
                isPositiveTrend:
                    kpiData['nombreVentes']?['tendancePositive'] ?? false,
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
                value: formatCurrency
                        .format(kpiData['panierMoyen']?['valeur'] ?? 0) +
                    ' F',
                trend: kpiData['panierMoyen']?['tendance'],
                isPositiveTrend:
                    kpiData['panierMoyen']?['tendancePositive'] ?? false,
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

            // KPI 4: Ventes quotidiennes
            Expanded(
              child: _buildKpiCard(
                title: 'Ventes/Jour',
                value: formatCurrency
                        .format(kpiData['ventesQuotidiennes']?['valeur'] ?? 0) +
                    ' F',
                icon: Icons.today,
                iconColor: const Color(0xFF795548),
                showTrend: false,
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
            // KPI 5: Valeur Stock
            Expanded(
              child: _buildKpiCard(
                title: 'Valeur Stock',
                value:
                    formatCurrency.format(stockData['valeurTotaleStock'] ?? 0) +
                        ' F',
                subValue:
                    '${stockData['pourcentageCritique'] ?? '0%'} critique',
                icon: Icons.inventory,
                iconColor: const Color(0xFFFFA000),
                showTrend: false,
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 6: Taux de rotation
            Expanded(
              child: _buildKpiCard(
                title: 'Rotation Stock',
                value: kpiData['tauxRotation']?['valeur'] ?? '0',
                subValue: 'fois/période',
                icon: Icons.autorenew,
                iconColor: const Color(0xFF00796B),
                showTrend: false,
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 7: Produits en rupture
            Expanded(
              child: _buildKpiCard(
                title: 'Alertes Stock',
                value: '${stockData['nombreProduitsStockCritique'] ?? 0}',
                subValue:
                    '${stockData['nombreProduitsStockNul'] ?? 0} en rupture',
                icon: Icons.warning_amber_rounded,
                iconColor: (stockData['nombreProduitsStockNul'] ?? 0) > 0
                    ? Colors.red.shade400
                    : Colors.orange.shade400,
                showTrend: false,
                height: cardHeight,
                padding: cardPadding,
                titleFontSize: titleFontSize,
                valueFontSize: valueFontSize,
                subValueFontSize: subValueFontSize,
                iconSize: iconSize,
              ),
            ),
            SizedBox(width: cardSpacing),

            // KPI 8: Transferts
            Expanded(
              child: _buildKpiCard(
                title: 'Transferts',
                value: '↓${transfertsData['entrants']?['total'] ?? 0}',
                subValue: '↑${transfertsData['sortants']?['total'] ?? 0}',
                icon: Icons.swap_horiz,
                iconColor: const Color(0xFF9C27B0),
                showTrend: false,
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

        // Ajouter une troisième ligne pour les entrées en stock
        SizedBox(height: cardSpacing),
        Row(
          children: [
            // KPI 9: Valeur des Entrées
            Expanded(
              child: _buildKpiCard(
                title: 'Valeur Entrées',
                value: formatCurrency.format(entreesData['valeurTotale'] ?? 0) +
                    ' F',
                trend: tendanceEntreesValeur,
                isPositiveTrend: tendancePositiveEntrees,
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
                showTrend: false,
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
                value: ratioEntreesVentes,
                subValue: 'approvisionnement',
                icon: Icons.compare_arrows,
                iconColor: const Color(0xFF3949AB), // Indigo
                showTrend: false,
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
                value: formatNumber.format(entreesData['quantiteTotale'] ?? 0),
                subValue: 'unités',
                icon: Icons.add_shopping_cart,
                iconColor: const Color(0xFF00BCD4), // Cyan
                showTrend: false,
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
    bool showTrend = true,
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
                  size:
                      iconSize - 6, // Réduire la taille de l'icône de tendance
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
