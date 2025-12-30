import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class VendeursPerformanceChart extends StatelessWidget {
  final List<dynamic> vendeursData;

  const VendeursPerformanceChart({
    Key? key,
    required this.vendeursData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (vendeursData.isEmpty) {
      return Container(
        height: 300,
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
        child: const Center(
          child: Text(
            'Aucune donnée de vendeur disponible',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    // Filtrer les données null et s'assurer que chaque élément a les propriétés requises
    final nonNullVendeursData = vendeursData
        .where((v) => v != null)
        .map((v) => {
              'totalVentes': v['totalVentes'] ?? 0,
              'nombreVentes': v['nombreVentes'] ?? 0,
              'panierMoyen': v['panierMoyen'] ?? 0,
              'nom': v['nom'] ?? 'Inconnu',
            })
        .toList();

    if (nonNullVendeursData.isEmpty) {
      return Container(
        height: 300,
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
        child: const Center(
          child: Text(
            'Données de vendeurs incomplètes',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    // Trier les vendeurs par chiffre d'affaires
    final sortedVendeurs = List.from(nonNullVendeursData)
      ..sort((a, b) => (b['totalVentes']).compareTo(a['totalVentes']));

    // Prendre les 10 premiers vendeurs
    final topVendeurs = sortedVendeurs.take(10).toList();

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
            'Performance des vendeurs',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 20),

          // Graphique à barres
          SizedBox(
            height: 300,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: topVendeurs.isEmpty
                    ? 0
                    : (topVendeurs.first['totalVentes'] ?? 0).toDouble() * 1.2,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (value) => Colors.blueGrey.shade800,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final vendeur = topVendeurs[group.x.toInt()];
                      return BarTooltipItem(
                        '${vendeur['nom']}\n',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        children: [
                          TextSpan(
                            text: 'CA: ${formatCurrency.format(rod.toY)} F\n',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                          TextSpan(
                            text: 'Ventes: ${vendeur['nombreVentes']}\n',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                          TextSpan(
                            text:
                                'Panier moy.: ${formatCurrency.format(vendeur['panierMoyen'])} F',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= topVendeurs.length)
                          return const Text('');
                        final vendeur = topVendeurs[value.toInt()];
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: RotationTransition(
                            turns: const AlwaysStoppedAnimation(-45 / 360),
                            child: Text(
                              (vendeur['nom'] as String?)?.split(' ')[0] ?? '',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      },
                      reservedSize: 40,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 60,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          formatCurrency.format(value),
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  topTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: topVendeurs.isEmpty ||
                          (topVendeurs.first['totalVentes'] ?? 0) <= 0
                      ? 1
                      : max((topVendeurs.first['totalVentes'] ?? 0) / 5, 1),
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    );
                  },
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(topVendeurs.length, (index) {
                  final vendeur = topVendeurs[index];
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: (vendeur['totalVentes'] ?? 0).toDouble(),
                        color: AppColors.orange,
                        width: 20,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Légende et statistiques
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Total CA',
                formatCurrency.format(nonNullVendeursData.fold(
                        0.0, (sum, v) => sum + (v['totalVentes'] ?? 0))) +
                    ' F',
                Icons.attach_money,
                AppColors.gris,
              ),
              _buildStatItem(
                'Moyenne/vendeur',
                formatCurrency.format(nonNullVendeursData.isEmpty
                        ? 0
                        : nonNullVendeursData.fold(0.0,
                                (sum, v) => sum + (v['totalVentes'] ?? 0)) /
                            nonNullVendeursData.length) +
                    ' F',
                Icons.person,
                Colors.green,
              ),
              _buildStatItem(
                'Nombre vendeurs',
                '${nonNullVendeursData.length}',
                Icons.people,
                Colors.orange,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}
