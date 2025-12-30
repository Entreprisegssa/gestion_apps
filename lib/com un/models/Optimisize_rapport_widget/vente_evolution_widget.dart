import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class VentesEvolutionChart extends StatelessWidget {
  final List<dynamic> ventesParJour;

  const VentesEvolutionChart({
    Key? key,
    required this.ventesParJour,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (ventesParJour.isEmpty) {
      return _buildEmptyChart();
    }

    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final dateFormat = DateFormat('dd/MM');

   // Préparer les données pour le graphique
List<FlSpot> spots = [];
double maxY = 0;
double totalVentes = 0;

for (int i = 0; i < ventesParJour.length; i++) {
  final vente = ventesParJour[i];
  final montant = (vente['montant'] ?? 0).toDouble();
  spots.add(FlSpot(i.toDouble(), montant));
  if (montant > maxY) maxY = montant;
  totalVentes += montant;
}

// Après avoir calculé maxY
if (maxY <= 0) maxY = 1; // Définir une valeur par défaut si maxY est 0

// Avant de calculer la moyenne
final moyenneVentes = ventesParJour.isEmpty ? 0 : totalVentes / ventesParJour.length;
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Évolution des ventes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.vert,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text('Ventes', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 16),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text('Moyenne', style: TextStyle(fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  // Ajoutez une vérification pour éviter un intervalle de zéro
                  horizontalInterval: maxY > 0
                      ? maxY / 5
                      : 1, // Si maxY est 0, utilisez 1 comme intervalle
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.shade200,
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: ventesParJour.length > 7
                          ? ventesParJour.length / 7
                          : 1,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= ventesParJour.length)
                          return const Text('');
                        final date = DateTime.parse(
                            ventesParJour[value.toInt()]['date']);
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            dateFormat.format(date),
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.grey,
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
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: ventesParJour.length.toDouble() - 1,
                minY: 0,
                maxY: maxY * 1.1,
                lineBarsData: [
                  // Ligne des ventes
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppColors.vert,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.vert.withOpacity(0.1),
                    ),
                  ),
                  // Ligne de moyenne
                  LineChartBarData(
                    spots: List.generate(
                      ventesParJour.length,
                      (index) => FlSpot(index.toDouble(), moyenneVentes.toDouble()),
                    ),
                    isCurved: false,
                    color: Colors.red,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: FlDotData(show: false),
                    dashArray: [5, 5],
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (value) => Colors.blueGrey.shade800,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final date = DateTime.parse(
                            ventesParJour[spot.x.toInt()]['date']);
                        return LineTooltipItem(
                          '${dateFormat.format(date)}\n${formatCurrency.format(spot.y)} F',
                          const TextStyle(color: Colors.white),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChart() {
    return Container(
      height: 280,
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
          'Aucune donnée de vente disponible',
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }
}
