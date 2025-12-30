import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:fl_chart/fl_chart.dart';

class StockAdjustmentsWidget extends StatefulWidget {
  final Map<String, dynamic> ajustementsData;
  final bool isLoading;

  const StockAdjustmentsWidget({
    Key? key,
    required this.ajustementsData,
    required this.isLoading,
  }) : super(key: key);

  @override
  State<StockAdjustmentsWidget> createState() => _StockAdjustmentsWidgetState();
}

class _StockAdjustmentsWidgetState extends State<StockAdjustmentsWidget> {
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
            'Ajustements de Stock',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 20),
          _buildPieChartSection(),
        ],
      ),
    );
  }

  Widget _buildLoadingWidget() {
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
      child: Center(
        child: CircularProgressIndicator(
          color: AppColors.orange,
        ),
      ),
    );
  }

  Widget _buildEmptyWidget() {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ajustements de Stock',
            style: TextStyle(
              fontSize: 18,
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
                    size: 48,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucun ajustement de stock pour la période sélectionnée',
                    style: TextStyle(color: Colors.grey),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Répartition par motif d\'ajustement',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            // Graphique en camembert des motifs
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 200,
                child: _buildPieChart(motifs),
              ),
            ),
            // Liste des motifs avec légende
            Expanded(
              flex: 4,
              child: _buildMotifList(motifs),
            ),
          ],
        ),
      ],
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
          title: percentage >= 5 ? '${percentage.toStringAsFixed(1)}%' : '',
          radius: 80,
          titleStyle: const TextStyle(
            fontSize: 12,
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
        centerSpaceRadius: 30,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildMotifList(List<Map<String, dynamic>> motifs) {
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

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: motifs.length > 6 ? 6 : motifs.length,
      itemBuilder: (context, index) {
        final motif = motifs[index];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: colors[index % colors.length],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  (motif['motif'] as String?) ?? 'Inconnu',
                  style: const TextStyle(fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${motif['nombre']}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}