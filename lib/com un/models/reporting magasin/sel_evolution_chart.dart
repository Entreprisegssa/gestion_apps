import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class SalesEvolutionChart extends StatelessWidget {
  final List<Map<String, dynamic>> ventesJournalieres;
  final double height;
  final Color lineColor;
  final Color gradientColor;
  final bool showAverage;

  const SalesEvolutionChart({
    Key? key,
    required this.ventesJournalieres,
    this.height = 300,
    this.lineColor =
        const Color(0xFFFFA500), // Replace with a constant color value
    this.gradientColor = const Color.fromARGB(64, 29, 202, 124),
    this.showAverage = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final formatDate = DateFormat('dd/MM');

    // Si pas de données, afficher un message
    if (ventesJournalieres.isEmpty) {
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
        child: const Center(
          child: Text('Aucune donnée de vente disponible'),
        ),
      );
    }

    // Calculer la moyenne des ventes
    double moyenneVentes = 0;
    if (ventesJournalieres.isNotEmpty) {
      double totalVentes = 0;
      for (var jour in ventesJournalieres) {
        totalVentes += (jour['montant'] as num).toDouble();
      }
      moyenneVentes = totalVentes / ventesJournalieres.length;
    }

    // Organiser les données pour le graphique
    List<FlSpot> spots = [];
    double maxY = 0;

    for (int i = 0; i < ventesJournalieres.length; i++) {
      final montant = (ventesJournalieres[i]['montant'] as num).toDouble();
      spots.add(FlSpot(i.toDouble(), montant));
      if (montant > maxY) maxY = montant;
    }

    // S'assurer que maxY n'est pas 0 pour éviter des problèmes d'affichage
    if (maxY == 0) maxY = 100;
    // Ajouter une marge au-dessus
    maxY = maxY * 1.2;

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
                'Évolution des Ventes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              if (showAverage)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.trending_up,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Moy: ${formatCurrency.format(moyenneVentes)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 5,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey[200],
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: ventesJournalieres.length > 10
                          ? (ventesJournalieres.length / 5).floorToDouble()
                          : 1,
                      getTitlesWidget: (value, meta) {
                        final interval = ventesJournalieres.length > 10
                            ? (ventesJournalieres.length / 5).floorToDouble()
                            : 1;
                        // Afficher seulement quelques dates pour éviter l'encombrement
                        if (value.toInt() >= ventesJournalieres.length ||
                            value % interval != 0) {
                          return const SizedBox();
                        }

                        // Convertir la date du format ISO (YYYY-MM-DD) au format lisible
                        String dateStr =
                            ventesJournalieres[value.toInt()]['date'];
                        DateTime? date;
                        try {
                          date = DateTime.parse(dateStr);
                        } catch (e) {
                          return Text(dateStr.substring(5),
                              style: const TextStyle(
                                  fontSize: 10, color: Colors.grey));
                        }

                        return Text(
                          formatDate.format(date),
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          formatCurrency.format(value),
                          style: const TextStyle(
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border(
                    bottom: BorderSide(color: Colors.grey[300]!),
                    left: BorderSide(color: Colors.grey[300]!),
                  ),
                ),
                minX: 0,
                maxX: (ventesJournalieres.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    tooltipBorderRadius: BorderRadius.circular(8),
                    tooltipPadding: const EdgeInsets.all(8),
                    tooltipMargin: 10,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((touchedSpot) {
                        final index = touchedSpot.x.toInt();
                        if (index >= 0 && index < ventesJournalieres.length) {
                          final dataPoint = ventesJournalieres[index];
                          String dateStr = dataPoint['date'];
                          String montantStr =
                              formatCurrency.format(dataPoint['montant']);

                          DateTime? date;
                          try {
                            date = DateTime.parse(dateStr);
                            dateStr = DateFormat('dd MMM yyyy').format(date);
                          } catch (e) {
                            // Utiliser la date telle quelle si le parsing échoue
                          }

                          return LineTooltipItem(
                            '$dateStr\n',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                            children: [
                              TextSpan(
                                text: '$montantStr FCFA',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.normal,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );
                        }
                        return null;
                      }).toList();
                    },
                    getTooltipColor: (value) => lineColor.withOpacity(0.8),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: lineColor,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: gradientColor,
                    ),
                  ),
                ],
                // Ligne de la moyenne si demandée
                extraLinesData: showAverage
                    ? ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: moyenneVentes,
                            color: Colors.redAccent.withOpacity(0.7),
                            strokeWidth: 1,
                            dashArray: [5, 5],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              padding:
                                  const EdgeInsets.only(right: 8, bottom: 5),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.redAccent,
                                fontWeight: FontWeight.bold,
                              ),
                              labelResolver: (line) => 'Moyenne',
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
