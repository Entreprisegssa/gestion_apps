// Widget pour les KPI (Key Performance Indicators)
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class KPIWidget extends StatelessWidget {
  final Map<String, dynamic> kpiData;

  const KPIWidget({
    Key? key,
    required this.kpiData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final formatNumber = NumberFormat.compact(locale: 'fr_FR');

    return Container(
      padding: const EdgeInsets.all(16),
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
          const Text(
            'Indicateurs de Performance',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),

          // KPI en ligne horizontale (Row au lieu de GridView)
          Row(
            children: [
              // KPI 1: Chiffre d'affaires
              Expanded(
                child: _buildKpiCard(
                  title: 'CA',
                  value: formatCurrency
                          .format(kpiData['chiffreAffaires']['valeur']) +
                      ' FCFA',
                  trend: kpiData['chiffreAffaires']['tendance'],
                  isPositiveTrend: kpiData['chiffreAffaires']
                      ['tendancePositive'],
                  icon: Icons.monetization_on,
                  iconColor: const Color(0xFF4B39EF),
                ),
              ),
              const SizedBox(width: 8),

              // KPI 2: Nombre de ventes
              Expanded(
                child: _buildKpiCard(
                  title: 'Ventes',
                  value: formatNumber.format(kpiData['nombreVentes']['valeur']),
                  trend: kpiData['nombreVentes']['tendance'],
                  isPositiveTrend: kpiData['nombreVentes']['tendancePositive'],
                  icon: Icons.shopping_cart,
                  iconColor: const Color(0xFF2EC947),
                ),
              ),
              const SizedBox(width: 8),

              // KPI 3: Panier moyen
              Expanded(
                child: _buildKpiCard(
                  title: 'Panier',
                  value:
                      formatCurrency.format(kpiData['panierMoyen']['valeur']) +
                          ' FCFA',
                  trend: kpiData['panierMoyen']['tendance'],
                  isPositiveTrend: kpiData['panierMoyen']['tendancePositive'],
                  icon: Icons.shopping_basket,
                  iconColor: const Color(0xFFFFA000),
                ),
              ),
              const SizedBox(width: 8),

              // KPI 4: Valorisation stock
              Expanded(
                child: _buildKpiCard(
                  title: 'Stock',
                  value: formatCurrency
                          .format(kpiData['valorisationStock']['valeur']) +
                      ' FCFA',
                  subValue:
                      '${kpiData['valorisationStock']['pourcentageCritique']} critique',
                  icon: Icons.inventory,
                  iconColor: const Color(0xFFE57373),
                  showTrend: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      height: 90, // Hauteur fixe réduite pour les cartes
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
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: 16, color: iconColor),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          if (subValue != null)
            Text(
              subValue,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          if (showTrend && trend != null)
            Row(
              children: [
                Icon(
                  isPositiveTrend ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 10,
                  color: isPositiveTrend ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 2),
                Text(
                  trend,
                  style: TextStyle(
                    fontSize: 11,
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
