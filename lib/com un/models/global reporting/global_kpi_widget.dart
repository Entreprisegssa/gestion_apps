import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class GlobalKPIWidget extends StatelessWidget {
  final Map<String, dynamic> tableauBordData;

  const GlobalKPIWidget({
    Key? key,
    required this.tableauBordData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final formatNumber = NumberFormat.compact(locale: 'fr_FR');

    // Extraire les données KPI du tableau de bord
    final Map<String, dynamic> kpiData =
        tableauBordData['donnees']?['kpi'] ?? {};
    final Map<String, dynamic> alertes =
        tableauBordData['donnees']?['alertes'] ?? {};
    final Map<String, dynamic> entrepriseData =
        tableauBordData['donnees']?['entreprise'] ?? {};

    // Obtenir le nombre de produits totaux
    int nombreProduitsTotal = 0;
    if (tableauBordData['donnees']?['graphiques']?['topProduits'] != null) {
      nombreProduitsTotal =
          tableauBordData['donnees']['graphiques']['topProduits'].length;
    }

    // Obtenir le nombre de vendeurs totaux
    int nombreVendeursTotal = 0;
    if (tableauBordData['donnees']?['graphiques']?['topVendeurs'] != null) {
      nombreVendeursTotal =
          tableauBordData['donnees']['graphiques']['topVendeurs'].length;
    }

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
            'Vue d\'ensemble de l\'entreprise',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),

          // Première ligne de KPIs
          Row(
            children: [
              // KPI 1: Chiffre d'affaires
              Expanded(
                child: _buildKpiCard(
                  title: 'CA Total',
                  value: formatCurrency
                          .format(kpiData['chiffreAffaires']?['valeur'] ?? 0) +
                      ' F',
                  trend: kpiData['chiffreAffaires']?['tendance'],
                  isPositiveTrend:
                      kpiData['chiffreAffaires']?['tendancePositive'] ?? false,
                  icon: Icons.monetization_on,
                  iconColor: const Color(0xFF4B39EF),
                ),
              ),
              const SizedBox(width: 8),

              // KPI 2: Valeur Stock
              Expanded(
                child: _buildKpiCard(
                  title: 'Valeur Stock',
                  value: formatCurrency.format(
                          kpiData['valorisationStock']?['valeur'] ?? 0) +
                      ' F',
                  subValue:
                      '${kpiData['valorisationStock']?['pourcentageCritique'] ?? '0%'} critique',
                  icon: Icons.inventory,
                  iconColor: const Color(0xFFFFA000),
                  showTrend: false,
                ),
              ),
              const SizedBox(width: 8),

              // KPI 3: Magasins actifs
              Expanded(
                child: _buildKpiCard(
                  title: 'Magasins',
                  value: '${entrepriseData['nombreMagasins'] ?? 0}',
                  subValue: 'actifs',
                  icon: Icons.store,
                  iconColor: const Color(0xFF2EC947),
                  showTrend: false,
                ),
              ),
              const SizedBox(width: 8),

              // KPI 4: Vendeurs/Produits
              Expanded(
                child: _buildKpiCard(
                  title: 'Équipe & Produits',
                  value: '${nombreVendeursTotal} vendeurs',
                  subValue:
                      '${formatNumber.format(nombreProduitsTotal)} produits',
                  icon: Icons.people_outline,
                  iconColor: const Color(0xFF4B39EF),
                  showTrend: false,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Deuxième ligne de KPIs
          Row(
            children: [
              // KPI 5: Ventes quotidiennes
              Expanded(
                child: _buildKpiCard(
                  title: 'Ventes/Jour',
                  value: formatCurrency.format(
                          kpiData['ventesQuotidiennes']?['valeur'] ?? 0) +
                      ' F',
                  icon: Icons.today,
                  iconColor: const Color(0xFF795548),
                  showTrend: false,
                ),
              ),
              const SizedBox(width: 8),

              // KPI 6: Taux de rotation
              Expanded(
                child: _buildKpiCard(
                  title: 'Rotation Stock',
                  value: kpiData['tauxRotation']?['valeur'] ?? '0',
                  subValue: 'fois/période',
                  icon: Icons.autorenew,
                  iconColor: const Color(0xFF00796B),
                  showTrend: false,
                ),
              ),
              const SizedBox(width: 8),

              // KPI 7: Panier moyen
              Expanded(
                child: _buildKpiCard(
                  title: 'Panier Moyen',
                  value: formatCurrency
                          .format(kpiData['panierMoyen']?['valeur'] ?? 0) +
                      ' F',
                  trend: kpiData['panierMoyen']?['tendance'],
                  isPositiveTrend:
                      kpiData['panierMoyen']?['tendancePositive'] ?? false,
                  icon: Icons.shopping_cart,
                  iconColor: const Color(0xFF3F51B5),
                ),
              ),
              const SizedBox(width: 8),

              // KPI 8: Produits en rupture
              Expanded(
                child: _buildKpiCard(
                  title: 'Alertes Stock',
                  value: '${alertes['stockCritique'] ?? 0}',
                  subValue: '${alertes['stockNul'] ?? 0} en rupture',
                  icon: Icons.warning_amber_rounded,
                  iconColor: (alertes['stockNul'] ?? 0) > 0
                      ? Colors.red.shade400
                      : Colors.orange.shade400,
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
      height: 90,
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
