import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:fl_chart/fl_chart.dart';

class StockAdjustmentsMobileWidget extends StatefulWidget {
  final Map<String, dynamic> ajustementsData;
  final bool isLoading;

  const StockAdjustmentsMobileWidget({
    super.key,
    required this.ajustementsData,
    required this.isLoading,
  });

  @override
  State<StockAdjustmentsMobileWidget> createState() => _StockAdjustmentsMobileWidgetState();
}

class _StockAdjustmentsMobileWidgetState extends State<StockAdjustmentsMobileWidget> {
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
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
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Distribution par motif et graphique
          _buildMobileMotifSection(),
        ],
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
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
            const SizedBox(height: 16),
            const Text(
              'Chargement des données...',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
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
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 12),
          const Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 36,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Aucun ajustement de stock pour la période sélectionnée',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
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

  Widget _buildMobileMotifSection() {
    final motifs = List<Map<String, dynamic>>.from(widget.ajustementsData['motifs']);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Répartition par motif',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: Row(
                children: [
                  // Graphique en camembert des motifs
                  Expanded(
                    flex: 5,
                    child: _buildMobilePieChart(motifs),
                  ),
                  // Liste des motifs
                  Expanded(
                    flex: 5,
                    child: _buildMobileMotifList(motifs),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobilePieChart(List<Map<String, dynamic>> motifs) {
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
          title: percentage >= 10 ? '${percentage.toStringAsFixed(0)}%' : '', // Afficher le pourcentage si assez grand
          radius: 80,
          titleStyle: const TextStyle(
            fontSize: 10,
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

  Widget _buildMobileMotifList(List<Map<String, dynamic>> motifs) {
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

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: motifs.length > 5 ? 5 : motifs.length, // Limiter à 5 motifs
      itemBuilder: (context, index) {
        final motif = motifs[index];
        final nombre = motif['nombre'] as int? ?? 0;
        final percentage = totalAdjustments > 0 
            ? (nombre / totalAdjustments * 100)
            : 0.0;
            
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: colors[index % colors.length],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: Text(
                  (motif['motif'] as String?) ?? 'Inconnu',
                  style: const TextStyle(fontSize: 10),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: colors[index % colors.length],
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}