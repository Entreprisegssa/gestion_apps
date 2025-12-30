import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SellerPerformanceChart extends StatelessWidget {
  final List<Map<String, dynamic>> vendeursDonnees;
  final double height;
  final Color barColor;

  const SellerPerformanceChart(
      {Key? key,
      required this.vendeursDonnees,
      this.height = 300,
      this.barColor = Colors.orange})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatter =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    // Tri des données par montant décroissant
    final sortedData = List<Map<String, dynamic>>.from(vendeursDonnees)
      ..sort((a, b) => (b['montant'] as num).compareTo(a['montant'] as num));

    // Limiter à 10 vendeurs maximum pour la lisibilité
    final displayData = sortedData.take(10).toList();

    return Container(
      height: height,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Performance des Vendeurs',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              // Légende
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Ventes',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: displayData.isEmpty
                ? const Center(child: Text('Aucune donnée disponible'))
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: displayData.isEmpty
                          ? 100
                          : (displayData.first['montant'] as num) * 1.2,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          tooltipBorderRadius: BorderRadius.circular(8),
                          tooltipPadding: const EdgeInsets.all(8),
                          tooltipMargin: 8,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            return BarTooltipItem(
                              '${displayData[groupIndex]['nom']}\n${formatter.format(displayData[groupIndex]['montant'])} FCFA',
                              const TextStyle(color: Colors.white),
                            );
                          },
                          getTooltipColor: (group) => Colors.blueGrey.shade800,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= displayData.length ||
                                  value.toInt() < 0) {
                                return const SizedBox();
                              }
                              // Raccourcir les noms trop longs
                              String name =
                                  displayData[value.toInt()]['nom'] as String;
                              if (name.length > 10) {
                                name = '${name.substring(0, 8)}...';
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 60,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                formatter.format(value),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      barGroups: List.generate(
                        displayData.length,
                        (index) => BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: (displayData[index]['montant'] as num)
                                  .toDouble(),
                              color: barColor,
                              width: 16,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(3),
                                topRight: Radius.circular(3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
