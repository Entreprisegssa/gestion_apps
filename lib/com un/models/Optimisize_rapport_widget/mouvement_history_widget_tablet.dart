import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:gestion_apps/com%20un/functions/safe_access_utils.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart'; // Ensure this import is present

class MouvementsProduitsTabletWidget extends StatefulWidget {
  final Map<String, dynamic> mouvementsData;
  final Map<String, dynamic>? stockData; // Ajouté pour le stock
  final bool isLoading;
  final Function() onRefresh;
  final String? productId;

  const MouvementsProduitsTabletWidget({
    Key? key,
    required this.mouvementsData,
    this.stockData,
    this.isLoading = false,
    required this.onRefresh,
    this.productId,
  }) : super(key: key);

  @override
  State<MouvementsProduitsTabletWidget> createState() =>
      _MouvementsProduitsTabletWidgetState();
}

class _MouvementsProduitsTabletWidgetState
    extends State<MouvementsProduitsTabletWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  final NumberFormat _currencyFormat =
      NumberFormat.currency(locale: 'fr_FR', symbol: '€', decimalDigits: 2);

  String _selectedChartType = 'quantite';
  int _sortColumnIndex = 0;
  bool _sortAscending = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimationLimiter(
      child: Card(
        color: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec titre et boutons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.productId != null
                        ? 'Mouvements du produit'
                        : 'Mouvements des produits',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // TabBar pour basculer entre tableau et graphique
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.grey[100],
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: AppColors.vert,
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.grey[600],
                  labelStyle: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontSize: 16,
                  ),
                  tabs: const [
                    Tab(text: 'Tableau'),
                    Tab(text: 'Graphique'),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // TabBarView pour afficher le contenu correspondant
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Onglet Tableau
                    _buildDataTable(),

                    // Onglet Graphique
                    _buildChart(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Construction du tableau de données
  Widget _buildDataTable() {
    if (widget.isLoading) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
        ),
      );
    }

    if (widget.mouvementsData.isEmpty) {
      return Center(
        child: Text(
          'Aucune donnée disponible',
          style: TextStyle(fontSize: 18),
        ),
      );
    }

    final List<dynamic> produits = _getProduitsFromData();

    if (produits.isEmpty) {
      return Center(
        child: Text(
          'Aucun produit trouvé',
          style: TextStyle(fontSize: 18),
        ),
      );
    }

    // Trier la liste selon la colonne sélectionnée
    _sortProduits(produits);

    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      radius: Radius.circular(10),
      thickness: 8,
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        child: AnimationLimiter(
          child: DataTable(
            horizontalMargin: 20,
            columnSpacing: 24,
            dataRowHeight: 56,
            headingRowHeight: 64,
            sortColumnIndex: _sortColumnIndex,
            sortAscending: _sortAscending,
            columns: [
              DataColumn(
                label: Text('Produit',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: Text('Stock',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: Text('Ventes',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: Text('Entrées',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: Text('Ajust. +',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: Text('Ajust. -',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: Text('Transf. +',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: Text('Transf. -',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
            ],
            rows: List<DataRow>.generate(
              produits.length,
              (index) => _buildDataRow(produits[index], index),
            ),
          ),
        ),
      ),
    );
  }

  // Construire une ligne de données pour le tableau
  DataRow _buildDataRow(dynamic produit, int index) {
    int stockQuantity = 0;
    final String produitId = safeAccess<String>(produit, ['id']) ?? '';

    // Récupération des données de stock
    if (widget.stockData != null && widget.stockData!['produits'] != null) {
      final stockProduits = widget.stockData!['produits'] as List<dynamic>;

      final stockProduit = stockProduits.firstWhere(
        (p) => p['id'] == produitId,
        orElse: () => {'stockActuel': 0},
      );
      stockQuantity = (stockProduit['stockActuel'] ?? 0).round();
    }

    // Récupérer les mouvements en vérifiant chaque propriété
    final mouvements =
        safeAccess<Map<String, dynamic>>(produit, ['mouvements']) ?? {};

    // Récupérer chaque type de mouvement avec sécurité (valeur par défaut 0)
    final ventes = safeAccess<num>(mouvements, ['ventes'])?.toInt() ?? 0;
    final entrees = safeAccess<num>(mouvements, ['entrees'])?.toInt() ?? 0;
    final ajustPlus = _getSafeValue(mouvements, 'ajustPlus');
    final ajustMoins = _getSafeValue(mouvements, 'ajustMoins');
    final transfertsPlus = _getSafeValue(mouvements, 'transfertsPlus');
    final transfertsMoins = _getSafeValue(mouvements, 'transfertsMoins');

    return DataRow(
      color: MaterialStateProperty.resolveWith<Color>(
        (Set<MaterialState> states) {
          if (index % 2 == 0) return Colors.grey.withOpacity(0.05);
          return Colors.white;
        },
      ),
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inventory_2_outlined,
                  size: 16, color: AppColors.vert),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  produit['nom'] ?? 'Inconnu',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          onTap: () {
            // Action lors du clic sur une cellule
            _showProductDetails(produit);
          },
        ),
        // Cellule pour le stock
        DataCell(
          Text(
            stockQuantity.toStringAsFixed(1),
            style: TextStyle(
              color: stockQuantity > 0
                  ? Colors.teal
                  : (stockQuantity == 0 ? Colors.red : Colors.grey),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        // Cellule pour les ventes
        DataCell(
          Text(
            ventes.toString(),
            style: TextStyle(
              color: ventes > 0 ? Colors.blue : Colors.grey,
              fontWeight: ventes > 0 ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        // Cellule pour les entrées
        DataCell(
          Text(
            entrees.toString(),
            style: TextStyle(
              color: entrees > 0 ? Colors.green : Colors.grey,
              fontWeight: entrees > 0 ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        // Cellule pour les ajustements positifs
        DataCell(
          Text(
            ajustPlus.toString(),
            style: TextStyle(
              color: ajustPlus > 0 ? Colors.amber.shade800 : Colors.grey,
              fontWeight: ajustPlus > 0 ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        // Cellule pour les ajustements négatifs
        DataCell(
          Text(
            ajustMoins.toString(),
            style: TextStyle(
              color: ajustMoins > 0 ? Colors.red : Colors.grey,
              fontWeight: ajustMoins > 0 ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        // Cellule pour les transferts entrants
        DataCell(
          Text(
            transfertsPlus.toString(),
            style: TextStyle(
              color: transfertsPlus > 0 ? Colors.purple : Colors.grey,
              fontWeight:
                  transfertsPlus > 0 ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        // Cellule pour les transferts sortants
        DataCell(
          Text(
            transfertsMoins.toString(),
            style: TextStyle(
              color: transfertsMoins > 0 ? Colors.orange : Colors.grey,
              fontWeight:
                  transfertsMoins > 0 ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  // Construction du graphique
  // Construction du graphique
  Widget _buildChart() {
    if (widget.isLoading) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
        ),
      );
    }

    // Utilisons la méthode _getProduitsFromData pour récupérer les produits
    final produits = _getProduitsFromData();

    if (produits.isEmpty) {
      return Center(
        child: Text(
          'Aucun produit trouvé',
          style: TextStyle(fontSize: 18),
        ),
      );
    }

    // Préparer les produits triés par ventes
    final List<dynamic> sortedProduits = List<dynamic>.from(produits);
    sortedProduits.sort((a, b) {
      final mouvementsA = a['mouvements'] ?? {};
      final mouvementsB = b['mouvements'] ?? {};

      final ventesA = _getSafeValue(mouvementsA, 'ventes');
      final ventesB = _getSafeValue(mouvementsB, 'ventes');

      return ventesB - ventesA; // Tri décroissant par ventes
    });

    // Limiter à 15 produits pour les tablettes
    final topProduits = sortedProduits.take(15).toList();

    return Column(
      children: [
        // Options du graphique
        Container(
          padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ChoiceChip(
                label: Text('Quantité', style: TextStyle(fontSize: 16)),
                selected: _selectedChartType == 'quantite',
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedChartType = 'quantite';
                    });
                  }
                },
                selectedColor: AppColors.vert,
                labelStyle: TextStyle(
                  color: _selectedChartType == 'quantite'
                      ? Colors.white
                      : Colors.black,
                ),
              ),
              SizedBox(width: 16),
              ChoiceChip(
                label: Text('Comparaison', style: TextStyle(fontSize: 16)),
                selected: _selectedChartType == 'comparaison',
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedChartType = 'comparaison';
                    });
                  }
                },
                selectedColor: AppColors.vert,
                labelStyle: TextStyle(
                  color: _selectedChartType == 'comparaison'
                      ? Colors.white
                      : Colors.black,
                ),
              ),
              SizedBox(width: 16),
              ChoiceChip(
                label: Text('Linéaire', style: TextStyle(fontSize: 16)),
                selected: _selectedChartType == 'radar',
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedChartType =
                          'radar'; // On garde le même nom de variable
                    });
                  }
                },
                selectedColor: AppColors.vert,
                labelStyle: TextStyle(
                  color: _selectedChartType == 'radar'
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 16),

        // Graphique
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: _selectedChartType == 'quantite'
                ? _buildQuantityChart(topProduits)
                : _selectedChartType == 'comparaison'
                    ? _buildComparisonChart(topProduits)
                    : _buildLinearChart(topProduits),
          ),
        ),
      ],
    );
  }

  // Extraire les produits des données reçues
  // Extraire les produits des données reçues
  List<dynamic> _getProduitsFromData() {
    // La fonction Cloud peut retourner les données dans différentes structures
    if (widget.mouvementsData.isEmpty) {
      return [];
    }

    // Première possibilité: les produits sont directement dans data.produits
    if (widget.mouvementsData['data']?['produits'] != null) {
      return widget.mouvementsData['data']['produits'];
    }

    // Deuxième possibilité: les produits sont à la racine
    if (widget.mouvementsData['produits'] != null) {
      return widget.mouvementsData['produits'];
    }

    // Aucun produit trouvé
    return [];
  }

  int _getSafeValue(dynamic map, String key) {
    if (map == null) return 0;

    final value = map[key];
    if (value == null) return 0;

    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      try {
        return int.parse(value);
      } catch (_) {
        return 0;
      }
    }

    return 0;
  }

  // Graphique de quantité
  // Graphique de quantité
  Widget _buildQuantityChart(List<dynamic> produits) {
    // Transformer les données pour le graphique
    final chartData = produits.map((produit) {
      final mouvements = produit['mouvements'] ?? {};
      final ventes = _getSafeValue(mouvements, 'ventes');
      final entrees = _getSafeValue(mouvements, 'entrees');

      return {
        'nom': produit['nom'] ?? 'Inconnu',
        'ventes': ventes,
        'entrees': entrees
      };
    }).toList();

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      primaryXAxis: CategoryAxis(
        labelStyle: TextStyle(fontSize: 12),
        labelRotation: -45,
        maximumLabels: 15,
        majorGridLines: MajorGridLines(width: 0),
      ),
      primaryYAxis: NumericAxis(
        title: AxisTitle(text: 'Quantité', textStyle: TextStyle(fontSize: 14)),
        labelFormat: '{value}',
        axisLine: AxisLine(width: 0),
        majorTickLines: MajorTickLines(size: 0),
      ),
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: TextStyle(fontSize: 14),
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        header: '',
        format: 'point.x : point.y',
        textStyle: TextStyle(fontSize: 14),
      ),
      series: <CartesianSeries>[
        BarSeries<dynamic, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (dynamic data, _) => data['nom'],
          yValueMapper: (dynamic data, _) => data['ventes'],
          color: AppColors.vert,
          width: 0.8,
          spacing: 0.2,
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.top,
            textStyle: TextStyle(fontSize: 12),
          ),
        ),
        BarSeries<dynamic, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (dynamic data, _) => data['nom'],
          yValueMapper: (dynamic data, _) => data['entrees'],
          color: Colors.orange,
          width: 0.8,
          spacing: 0.2,
        ),
      ],
    );
  }

// Graphique de comparaison
  Widget _buildComparisonChart(List<dynamic> produits) {
    // Préparer les données pour le graphique
    List<_MovementData> chartData = [];

    for (var produit in produits.take(8)) {
      // Prendre 8 produits pour tablette
      final mouvements = produit['mouvements'] ?? {};

      chartData.add(_MovementData(
        produit: produit['nom'] ?? 'Inconnu',
        ventes: _getSafeValue(mouvements, 'ventes'),
        entrees: _getSafeValue(mouvements, 'entrees'),
        ajustPlus: _getSafeValue(mouvements, 'ajustPlus'),
        ajustMoins: _getSafeValue(mouvements, 'ajustMoins'),
        transfertsPlus: _getSafeValue(mouvements, 'transfertsPlus'),
        transfertsMoins: _getSafeValue(mouvements, 'transfertsMoins'),
      ));
    }

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      primaryXAxis: CategoryAxis(
        labelStyle: TextStyle(fontSize: 12),
        majorGridLines: MajorGridLines(width: 0),
      ),
      primaryYAxis: NumericAxis(
        axisLine: AxisLine(width: 0),
        majorTickLines: MajorTickLines(size: 0),
      ),
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: TextStyle(fontSize: 14),
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        textStyle: TextStyle(fontSize: 14),
      ),
      series: <CartesianSeries>[
        StackedColumnSeries<_MovementData, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ventes,
          color: Colors.blue,
          width: 0.6,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.entrees,
          color: Colors.green,
          width: 0.6,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Ajust. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustPlus,
          color: Colors.amber,
          width: 0.6,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Ajust. -',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustMoins,
          color: Colors.red,
          width: 0.6,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Transf. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.transfertsPlus,
          color: Colors.purple,
          width: 0.6,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Transf. -',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.transfertsMoins,
          color: Colors.orange,
          width: 0.6,
        ),
      ],
    );
  }

// Graphique linéaire (remplace le radar qui n'est pas disponible)
  Widget _buildLinearChart(List<dynamic> produits) {
    // Préparer les données pour le graphique
    List<_MovementData> chartData = [];

    for (var produit in produits.take(5)) {
      // Limiter à 5 pour la lisibilité
      final mouvements = produit['mouvements'] ?? {};

      chartData.add(_MovementData(
        produit: produit['nom'] ?? 'Inconnu',
        ventes: _getSafeValue(mouvements, 'ventes'),
        entrees: _getSafeValue(mouvements, 'entrees'),
        ajustPlus: _getSafeValue(mouvements, 'ajustPlus'),
        ajustMoins: _getSafeValue(mouvements, 'ajustMoins'),
        transfertsPlus: _getSafeValue(mouvements, 'transfertsPlus'),
        transfertsMoins: _getSafeValue(mouvements, 'transfertsMoins'),
      ));
    }

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      title: ChartTitle(text: 'Comparaison des mouvements'),
      primaryXAxis: CategoryAxis(
        labelStyle: TextStyle(fontSize: 12),
      ),
      primaryYAxis: NumericAxis(
        title: AxisTitle(text: 'Valeurs', textStyle: TextStyle(fontSize: 14)),
        axisLine: AxisLine(width: 0),
        majorTickLines: MajorTickLines(size: 0),
      ),
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: TextStyle(fontSize: 14),
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        textStyle: TextStyle(fontSize: 14),
      ),
      series: <CartesianSeries>[
        LineSeries<_MovementData, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ventes,
          color: Colors.blue,
          markerSettings: MarkerSettings(isVisible: true),
          dataLabelSettings: DataLabelSettings(isVisible: true),
        ),
        LineSeries<_MovementData, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.entrees,
          color: Colors.green,
          markerSettings: MarkerSettings(isVisible: true),
          dataLabelSettings: DataLabelSettings(isVisible: true),
        ),
        LineSeries<_MovementData, String>(
          name: 'Ajust. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustPlus,
          color: Colors.amber,
          markerSettings: MarkerSettings(isVisible: true),
        ),
        LineSeries<_MovementData, String>(
          name: 'Ajust. -',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustMoins,
          color: Colors.red,
          markerSettings: MarkerSettings(isVisible: true),
        ),
      ],
    );
  }

  // Méthode pour trier les produits
  void _sortProduits(List<dynamic> produits) {
    produits.sort((a, b) {
      dynamic aValue, bValue;

      switch (_sortColumnIndex) {
        case 0: // Nom du produit
          aValue = a['nom'];
          bValue = b['nom'];
          break;
        case 1: // Stock - Nouvelle colonne
          int aStock = 0, bStock = 0;
          if (widget.stockData != null &&
              widget.stockData!['produits'] != null) {
            final stockProduits =
                widget.stockData!['produits'] as List<dynamic>;

            final aStockProduct = stockProduits.firstWhere(
              (p) => p['id'] == a['id'],
              orElse: () => {'stockActuel': 0},
            );
            aStock = aStockProduct['stockActuel'] ?? 0;

            final bStockProduct = stockProduits.firstWhere(
              (p) => p['id'] == b['id'],
              orElse: () => {'stockActuel': 0},
            );
            bStock = bStockProduct['stockActuel'] ?? 0;
          }
          aValue = aStock;
          bValue = bStock;
          break;
        case 2: // Ventes
          aValue = a['mouvements']['ventes'];
          bValue = b['mouvements']['ventes'];
          break;
        case 3: // Entrées
          aValue = a['mouvements']['entrees'];
          bValue = b['mouvements']['entrees'];
          break;
        case 4: // Ajustements +
          aValue = a['mouvements']['ajustPlus'];
          bValue = b['mouvements']['ajustPlus'];
          break;
        case 5: // Ajustements -
          aValue = a['mouvements']['ajustMoins'];
          bValue = b['mouvements']['ajustMoins'];
          break;
        case 6: // Transferts +
          aValue = a['mouvements']['transfertsPlus'];
          bValue = b['mouvements']['transfertsPlus'];
          break;
        case 7: // Transferts -
          aValue = a['mouvements']['transfertsMoins'];
          bValue = b['mouvements']['transfertsMoins'];
          break;
        default:
          aValue = a['nom'];
          bValue = b['nom'];
      }

      // Gestion spéciale pour les chaînes de caractères
      if (aValue is String && bValue is String) {
        return _sortAscending
            ? aValue.compareTo(bValue)
            : bValue.compareTo(aValue);
      }

      // Pour les nombres
      return _sortAscending
          ? aValue.compareTo(bValue)
          : bValue.compareTo(aValue);
    });
  }

  // Méthode appelée lors du clic sur l'en-tête de colonne
  void _onSort(int columnIndex, bool ascending, List<dynamic> produits) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _sortAscending = ascending;
      _sortProduits(produits);
    });
  }

  // Afficher les détails d'un produit
  void _showProductDetails(dynamic produit) {
    num stockQuantity = 0;
    if (widget.stockData != null && widget.stockData!['produits'] != null) {
      final stockProduits = widget.stockData!['produits'] as List<dynamic>;
      final stockProduit = stockProduits.firstWhere(
        (p) => p['id'] == produit['id'],
        orElse: () => {'stockActuel': 0},
      );
      stockQuantity = stockProduit['stockActuel'] ?? 0;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.inventory_2_outlined, color: AppColors.vert),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                produit['nom'] ?? 'Détails du produit',
                style: const TextStyle(fontSize: 18),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Catégorie: ${produit['categorie'] ?? 'Non catégorisé'}'),
              const SizedBox(height: 8),
              Text(
                'Stock actuel: $stockQuantity',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: stockQuantity > 0
                      ? Colors.teal
                      : (stockQuantity == 0 ? Colors.red : Colors.grey),
                ),
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              const Text('Mouvements:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildMovementDetailItem(
                  'Ventes', produit['mouvements']['ventes'], Colors.blue),
              _buildMovementDetailItem(
                  'Entrées', produit['mouvements']['entrees'], Colors.green),
              _buildMovementDetailItem('Ajustements +',
                  produit['mouvements']['ajustPlus'], Colors.amber),
              _buildMovementDetailItem('Ajustements -',
                  produit['mouvements']['ajustMoins'], Colors.red),
              _buildMovementDetailItem('Transferts entrants',
                  produit['mouvements']['transfertsPlus'], Colors.purple),
              _buildMovementDetailItem('Transferts sortants',
                  produit['mouvements']['transfertsMoins'], Colors.orange),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.vert,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Voir en détail'),
          ),
        ],
      ),
    );
  }

  // Construire un élément de détail de mouvement
  Widget _buildMovementDetailItem(String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value.toString(),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: value > 0 ? color : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

// Classe pour les données de mouvement
class _MovementData {
  final String produit;
  final int ventes;
  final int entrees;
  final int ajustPlus;
  final int ajustMoins;
  final int transfertsPlus;
  final int transfertsMoins;

  _MovementData({
    required this.produit,
    required this.ventes,
    required this.entrees,
    required this.ajustPlus,
    required this.ajustMoins,
    required this.transfertsPlus,
    required this.transfertsMoins,
  });
}
