import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';

class DashboardChartSection extends StatefulWidget {
  final Map<String, dynamic> tableauBordData;

  const DashboardChartSection({
    Key? key,
    required this.tableauBordData,
  }) : super(key: key);

  @override
  State<DashboardChartSection> createState() => _DashboardChartSectionState();
}

class _DashboardChartSectionState extends State<DashboardChartSection> {
  final List<Color> gradientColors = [
    AppColors.orange,
    AppColors.orange.withOpacity(0.5),
  ];

  bool _showGrid = true;

  @override
  Widget build(BuildContext context) {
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
          // Titre et contrôles
          _buildHeader(),
          const SizedBox(height: 20),

          // Graphique principal - uniquement top produits
          SizedBox(
            height: 300,
            child: _buildProduitsChart(),
          ),

          // Légende ou informations supplémentaires
          const SizedBox(height: 16),
          _buildChartInfo(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Top Produits Vendus',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        _buildGridToggle(),
      ],
    );
  }

  Widget _buildGridToggle() {
    return IconButton(
      icon: Icon(
        _showGrid ? Icons.grid_on : Icons.grid_off,
        color: _showGrid ? AppColors.orange : Colors.grey,
      ),
      onPressed: () {
        setState(() {
          _showGrid = !_showGrid;
        });
      },
      tooltip: _showGrid ? 'Masquer la grille' : 'Afficher la grille',
    );
  }

  Widget _buildProduitsChart() {
    // Vérifier si les données sont disponibles
    if (!widget.tableauBordData.containsKey('donnees') ||
        !widget.tableauBordData['donnees'].containsKey('graphiques') ||
        !widget.tableauBordData['donnees']['graphiques']
            .containsKey('topProduits')) {
      return _buildNoDataWidget();
    }

    // Récupérer les données des top produits
    final List<dynamic> produitsData =
        widget.tableauBordData['donnees']['graphiques']['topProduits'];

    if (produitsData.isEmpty) {
      return _buildNoDataWidget();
    }

    // Limiter le nombre de produits à afficher
    final topProduits = produitsData.take(10).toList();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: (topProduits
                    .map((p) => p['montant'] as num)
                    .reduce((a, b) => a > b ? a : b) *
                1.1)
            .toDouble(),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (value) => Colors.grey.shade200,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final produit = topProduits[groupIndex];
              return BarTooltipItem(
                '${produit['nom']}\n',
                const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  TextSpan(
                    text:
                        '${NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(produit['montant'])} F',
                    style: TextStyle(
                      color: AppColors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextSpan(
                    text: '\n${produit['pourcentage']}',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= topProduits.length || value.toInt() < 0) {
                  return const SizedBox.shrink();
                }

                final produit = topProduits[value.toInt()];
                String nom = produit['nom'] as String;

                // Tronquer les noms trop longs
                if (nom.length > 10) {
                  nom = nom.substring(0, 8) + '...';
                }

                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    nom,
                    style: const TextStyle(
                      color: Color(0xff68737d),
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              },
              reservedSize: 40,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  NumberFormat.compact(locale: 'fr_FR').format(value),
                  style: const TextStyle(
                    color: Color(0xff68737d),
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: false,
        ),
        barGroups: List.generate(
          topProduits.length,
          (index) => BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: (topProduits[index]['montant'] as num).toDouble(),
                gradient: LinearGradient(
                  colors: [
                    AppColors.orange,
                    AppColors.orange.withOpacity(0.5),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                width: 20,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
            ],
          ),
        ),
        gridData: FlGridData(
          show: _showGrid,
          drawHorizontalLine: true,
          drawVerticalLine: false,
        ),
      ),
    );
  }

  Widget _buildChartInfo() {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Top produits vendus',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Répartition des ventes par produit. Identifiez vos produits stars et ceux à faible performance.',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bar_chart_outlined,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune donnée disponible pour ce graphique',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}