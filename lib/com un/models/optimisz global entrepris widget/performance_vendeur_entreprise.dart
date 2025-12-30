import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:intl/intl.dart';

class VendeursPerformanceWidget extends StatefulWidget {
 final Map<String, dynamic> performanceData;
 final bool isLoading;
 final Function() onRefresh;

 const VendeursPerformanceWidget({
   Key? key,
   required this.performanceData,
   this.isLoading = false,
   required this.onRefresh,
 }) : super(key: key);

 @override
 State<VendeursPerformanceWidget> createState() =>
     _VendeursPerformanceWidgetState();
}

class _VendeursPerformanceWidgetState extends State<VendeursPerformanceWidget> {
 final ScrollController _scrollController = ScrollController();
 final NumberFormat _currencyFormat =
     NumberFormat.currency(locale: 'fr_FR', symbol: 'CFA', decimalDigits: 0);
 bool _showChart = true;

 @override
 Widget build(BuildContext context) {
   return Card(
     color: Colors.white,
     elevation: 2,
     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
     child: Padding(
       padding: const EdgeInsets.all(2.0),
       child: Column(
         crossAxisAlignment: CrossAxisAlignment.start,
         children: [
           // En-tête avec titre et boutons
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: [
               const Text(
                 'Perfor. Vendeurs',
                 style: TextStyle(
                   fontSize: 16,
                   fontWeight: FontWeight.bold,
                   color: Colors.black,
                 ),
               ),
               Row(
                 children: [
                   // Toggle entre graphique et tableau
                   IconButton(
                     icon: Icon(
                       _showChart ? Icons.table_chart : Icons.bar_chart,
                       color: Colors.orange,
                     ),
                     onPressed: () {
                       setState(() {
                         _showChart = !_showChart;
                       });
                     },
                     tooltip: _showChart ? 'Voir tableau' : 'Voir graphique',
                   ),
                   // Bouton de rafraîchissement
                   IconButton(
                     icon: const Icon(Icons.refresh, color: Colors.green),
                     onPressed: widget.onRefresh,
                     tooltip: 'Rafraîchir les données',
                   ),
                 ],
               ),
             ],
           ),
           const SizedBox(height: 16),

           // Affichage principal: graphique ou tableau
           widget.isLoading
               ? const Center(child: CircularProgressIndicator())
               : _showChart
                   ? _buildChart()
                   : _buildTable(),
         ],
       ),
     ),
   );
 }

 Widget _buildChart() {
   final vendeurs = _getVendeurs();
   
   if (vendeurs.isEmpty) {
     return const Center(
       child: Text('Aucune donnée disponible'),
     );
   }

   // Limiter aux 10 meilleurs vendeurs pour le graphique
   final topVendeurs = List<dynamic>.from(vendeurs)
     ..sort((a, b) {
       final ventesA = _getSafeDouble(a['totalVentes']);
       final ventesB = _getSafeDouble(b['totalVentes']);
       return ventesB.compareTo(ventesA);
     });

   final chartData = topVendeurs.take(10).map((vendeur) {
     return _VendeurData(
       vendeur['nom'] ?? 'Inconnu',
       _getSafeInt(vendeur['nombreVentes']),
       _getSafeDouble(vendeur['totalVentes']),
     );
   }).toList();

   return SizedBox(
     height: 300,
     child: SfCartesianChart(
       primaryXAxis: CategoryAxis(
         labelRotation: -45,
         labelStyle: const TextStyle(fontSize: 10),
       ),
       primaryYAxis: NumericAxis(
         title: AxisTitle(text: 'Nombre de ventes'),
         labelFormat: '{value}',
       ),
       axes: [
         NumericAxis(
           name: 'montantAxis',
           opposedPosition: true,
           title: AxisTitle(text: 'Chiffre d\'affaires (CFA)'),
           numberFormat: NumberFormat.compact(locale: 'fr_FR'),
         ),
       ],
       tooltipBehavior: TooltipBehavior(enable: true),
       legend: Legend(
         isVisible: true,
         position: LegendPosition.bottom,
       ),
       series: <CartesianSeries>[
         ColumnSeries<_VendeurData, String>(
           name: 'Nombre de ventes',
           dataSource: chartData,
           xValueMapper: (_VendeurData data, _) => data.vendeur,
           yValueMapper: (_VendeurData data, _) => data.nombreVentes,
           color: Colors.orange,
           dataLabelSettings: const DataLabelSettings(
             isVisible: true,
             labelAlignment: ChartDataLabelAlignment.top,
           ),
         ),
         LineSeries<_VendeurData, String>(
           name: 'Chiffre d\'affaires',
           dataSource: chartData,
           xValueMapper: (_VendeurData data, _) => data.vendeur,
           yValueMapper: (_VendeurData data, _) => data.totalVentes,
           yAxisName: 'montantAxis',
           color: Colors.red,
           markerSettings: const MarkerSettings(isVisible: true),
           dataLabelSettings: const DataLabelSettings(isVisible: true),
         ),
       ],
     ),
   );
 }

 Widget _buildTable() {
   final vendeurs = _getVendeurs();
   
   if (vendeurs.isEmpty) {
     return const Center(
       child: Text('Aucune donnée disponible'),
     );
   }

   // Trier les vendeurs par chiffre d'affaires décroissant
   final sortedVendeurs = List<dynamic>.from(vendeurs)
     ..sort((a, b) {
       final ventesB = _getSafeDouble(b['totalVentes']);
       final ventesA = _getSafeDouble(a['totalVentes']);
       return ventesB.compareTo(ventesA);
     });

   return Scrollbar(
     controller: _scrollController,
     thumbVisibility: true,
     child: SingleChildScrollView(
       controller: _scrollController,
       child: SingleChildScrollView(
         scrollDirection: Axis.horizontal,
         child: DataTable(
           columnSpacing: 20,
           headingRowColor: MaterialStateProperty.all(Colors.blue.shade50),
           dataRowColor: MaterialStateProperty.resolveWith<Color>(
             (Set<MaterialState> states) {
               if (states.contains(MaterialState.selected))
                 return Colors.orange.withOpacity(0.1);
               if (states.contains(MaterialState.hovered))
                 return Colors.orange.withOpacity(0.05);
               return Colors.transparent;
             },
           ),
           columns: const [
             DataColumn(
               label: Text('Rang', style: TextStyle(fontWeight: FontWeight.bold)),
               numeric: true,
             ),
             DataColumn(
               label: Text('Vendeur', style: TextStyle(fontWeight: FontWeight.bold)),
             ),
             DataColumn(
               label: Text('Magasin', style: TextStyle(fontWeight: FontWeight.bold)),
             ),
             DataColumn(
               label: Text('Ventes', style: TextStyle(fontWeight: FontWeight.bold)),
               numeric: true,
             ),
             DataColumn(
               label: Text('Chiffre d\'affaires', 
                 style: TextStyle(fontWeight: FontWeight.bold)),
               numeric: true,
             ),
             DataColumn(
               label: Text('Panier moyen', 
                 style: TextStyle(fontWeight: FontWeight.bold)),
               numeric: true,
             ),
           ],
           rows: List<DataRow>.generate(
             sortedVendeurs.length,
             (index) {
               final vendeur = sortedVendeurs[index];
               final nombreVentes = _getSafeInt(vendeur['nombreVentes']);
               final totalVentes = _getSafeDouble(vendeur['totalVentes']);
               final panierMoyen = nombreVentes > 0 
                   ? totalVentes / nombreVentes 
                   : 0;
               
               return DataRow(
                 cells: [
                   // Rang
                   DataCell(
                     Container(
                       padding: const EdgeInsets.all(4),
                       decoration: BoxDecoration(
                         color: index < 3 ? Colors.amber : Colors.transparent,
                         shape: BoxShape.circle,
                       ),
                       child: Text(
                         '${index + 1}',
                         style: TextStyle(
                           fontWeight: index < 3 ? FontWeight.bold : FontWeight.normal,
                           color: index < 3 ? Colors.white : Colors.black,
                         ),
                       ),
                     ),
                   ),
                   // Nom du vendeur
                   DataCell(
                     Text(vendeur['nom'] ?? 'Inconnu'),
                   ),
                   // Magasin
                   DataCell(
                     Text(vendeur['magasinNom'] ?? 'Non spécifié'),
                   ),
                   // Nombre de ventes
                   DataCell(
                     Text(
                       nombreVentes.toString(),
                       style:TextStyle(
                         fontWeight: FontWeight.bold,
                         color: AppColors.orange,
                       ),
                     ),
                   ),
                   // Chiffre d'affaires
                   DataCell(
                     Text(
                       _currencyFormat.format(totalVentes),
                       style: const TextStyle(
                         fontWeight: FontWeight.bold,
                         color: Colors.green,
                       ),
                     ),
                   ),
                   // Panier moyen
                   DataCell(
                     Text(
                       _currencyFormat.format(panierMoyen),
                     ),
                   ),
                 ],
               );
             },
           ),
         ),
       ),
     ),
   );
 }

 List<dynamic> _getVendeurs() {
   if (widget.performanceData.isEmpty) {
     return [];
   }
   
   // Adapter selon votre structure de données
   if (widget.performanceData['vendeurs'] != null) {
     return widget.performanceData['vendeurs'];
   }
   
   if (widget.performanceData['data']?['vendeurs'] != null) {
     return widget.performanceData['data']['vendeurs'];
   }
   
   return [];
 }

 double _getSafeDouble(dynamic value) {
   if (value == null) return 0;
   if (value is double) return value;
   if (value is int) return value.toDouble();
   if (value is String) {
     try {
       return double.parse(value);
     } catch (_) {
       return 0;
     }
   }
   return 0;
 }

 int _getSafeInt(dynamic value) {
   if (value == null) return 0;
   if (value is int) return value;
   if (value is double) return value.round();
   if (value is String) {
     try {
       return int.parse(value);
     } catch (_) {
       return 0;
     }
   }
   return 0;
 }
}

// Classe pour les données du graphique
class _VendeurData {
 final String vendeur;
 final int nombreVentes;
 final double totalVentes;

 _VendeurData(this.vendeur, this.nombreVentes, this.totalVentes);
}