import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:fl_chart/fl_chart.dart';

class StockAdjustmentsTabletWidget extends StatefulWidget {
  final Map<String, dynamic> ajustementsData;
  final bool isLoading;

  const StockAdjustmentsTabletWidget({
    super.key,
    required this.ajustementsData,
    required this.isLoading,
  });

  @override
  State<StockAdjustmentsTabletWidget> createState() => _StockAdjustmentsTabletWidgetState();
}

class _StockAdjustmentsTabletWidgetState extends State<StockAdjustmentsTabletWidget> {
  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return _buildLoadingWidget();
    }

    if (widget.ajustementsData.isEmpty ||
        !widget.ajustementsData.containsKey('motifs') ||
        (widget.ajustementsData['motifs'] as List).isEmpty) {
      return _buildEmptyWidget();
    }

    return Container(
      padding: const EdgeInsets.all(20),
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
          // En-tête avec le titre
          const Text(
            'Ajustements de Stock',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 30),
          
          // Graphique en camembert
          _buildPieChartSection(),
        ],
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(20),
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
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.orange),
            const SizedBox(height: 20),
            const Text('Chargement des données d\'ajustements...'),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(20),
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
            'Ajustements de Stock',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Aucun ajustement de stock pour la période sélectionnée',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPieChartSection() {
    final motifs = List<Map<String, dynamic>>.from(widget.ajustementsData['motifs']);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Répartition par motif d\'ajustement',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            // Graphique en camembert plus grand pour tablette
            SizedBox(
              height: 300,
              child: _buildPieChart(motifs),
            ),
            const SizedBox(height: 20),
            // Légende améliorée pour tablette
            _buildEnhancedMotifList(motifs),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart(List<Map<String, dynamic>> motifs) {
    final totalAdjustments = motifs.fold<int>(
        0, (sum, motif) => sum + (motif['nombre'] as int? ?? 0));

    final List<PieChartSectionData> sections = [];
    final List<Color> colors = [
      Colors.blue,
      Colors.orange,
      Colors.green,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.amber,
      Colors.pink,
    ];

    for (int i = 0; i < motifs.length; i++) {
      final motif = motifs[i];
      final nombre = motif['nombre'] as int? ?? 0;
      final percentage =
          totalAdjustments > 0 ? (nombre / totalAdjustments * 100) : 0.0;

      sections.add(
        PieChartSectionData(
          value: nombre.toDouble(),
          title: percentage >= 4 ? '${percentage.toStringAsFixed(1)}%' : '',
          radius: 120,  // Rayon encore plus grand pour mettre en valeur le graphique
          titleStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          color: colors[i % colors.length],
        ),
      );
    }

    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 40,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildEnhancedMotifList(List<Map<String, dynamic>> motifs) {
    final List<Color> colors = [
      Colors.blue,
      Colors.orange,
      Colors.green,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.amber,
      Colors.pink,
    ];

    final totalAdjustments = motifs.fold<int>(
        0, (sum, motif) => sum + (motif['nombre'] as int? ?? 0));

    return Column(
      children: [
        for (int i = 0; i < motifs.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: colors[i % colors.length],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 6,
                  child: Text(
                    (motifs[i]['motif'] as String?) ?? 'Inconnu',
                    style: const TextStyle(fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '${motifs[i]['nombre']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '${((motifs[i]['nombre'] as int? ?? 0) / totalAdjustments * 100).toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: colors[i % colors.length],
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}