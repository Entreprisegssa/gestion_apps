import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class MouvementsProduitsPhoneWidget extends StatefulWidget {
  final Map<String, dynamic> mouvementsData;
  final Map<String, dynamic>? stockData;
  final bool isLoading;
  final Function() onRefresh;
  final String? productId;

  const MouvementsProduitsPhoneWidget({
    Key? key,
    required this.mouvementsData,
    this.stockData,
    this.isLoading = false,
    required this.onRefresh,
    this.productId,
  }) : super(key: key);

  @override
  State<MouvementsProduitsPhoneWidget> createState() =>
      _MouvementsProduitsPhoneWidgetState();
}

class _MouvementsProduitsPhoneWidgetState
    extends State<MouvementsProduitsPhoneWidget>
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
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 360;

    final fontSize = isSmallScreen ? 12.0 : 14.0;
    final titleFontSize = isSmallScreen ? 14.0 : 16.0;
    final iconSize = isSmallScreen ? 14.0 : 16.0;
    final padding = isSmallScreen ? 8.0 : 12.0;
    final spacing = isSmallScreen ? 8.0 : 12.0;
    final borderRadius = isSmallScreen ? 8.0 : 12.0;

    return Card(
      color: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius)),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec titre et boutons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.productId != null
                        ? 'Mouvements du produit'
                        : 'Mouvements des produits',
                    style: TextStyle(
                      fontSize: titleFontSize,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.refresh, size: iconSize),
                  onPressed: widget.onRefresh,
                  tooltip: 'Rafraîchir',
                  padding: EdgeInsets.all(padding / 2),
                  constraints: BoxConstraints(
                    minWidth: iconSize * 2,
                    minHeight: iconSize * 2,
                  ),
                ),
              ],
            ),

            SizedBox(height: spacing),

            // TabBar pour basculer entre tableau et graphique
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius / 2),
                color: Colors.grey[100],
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius / 2),
                  color: AppColors.vert,
                ),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey[600],
                labelStyle: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                ),
                unselectedLabelStyle: TextStyle(
                  fontSize: fontSize,
                ),
                tabs: const [
                  Tab(text: 'Tableau'),
                  Tab(text: 'Graphique'),
                ],
              ),
            ),

            SizedBox(height: spacing),

            // TabBarView pour afficher le contenu correspondant
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Onglet Tableau
                  _buildDataTable(
                      context, fontSize, iconSize, padding, spacing),
                  // Onglet Graphique
                  _buildChart(context, fontSize, padding, spacing),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Méthodes utilitaires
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

  // Extraire les produits des données reçues
  List<dynamic> _getProduitsFromData() {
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

    return [];
  }

  Widget _buildDataTable(BuildContext context, double fontSize, double iconSize,
      double padding, double spacing) {
    if (widget.isLoading) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
        ),
      );
    }

    // Vérifier la structure des données reçues
    final produits = _getProduitsFromData();

    if (produits.isEmpty) {
      return Center(
        child: Text(
          'Aucun produit trouvé',
          style: TextStyle(fontSize: fontSize),
        ),
      );
    }

    // Trier la liste selon la colonne sélectionnée
    _sortProduits(produits);

    // On adapte le nombre d'éléments à afficher selon la hauteur disponible
    final screenHeight = MediaQuery.of(context).size.height;
    final maxItems = (screenHeight / 120).floor(); // Environ 120px par item
    final visibleProduits =
        produits.length > maxItems ? produits.sublist(0, maxItems) : produits;

    return Column(
      children: [
        // Indicateur du nombre total vs affichés
        if (produits.length > maxItems)
          Padding(
            padding: EdgeInsets.only(bottom: spacing),
            child: Text(
              'Affichage des $maxItems premiers produits sur ${produits.length}',
              style: TextStyle(
                fontSize: fontSize - 2,
                fontStyle: FontStyle.italic,
                color: Colors.grey[600],
              ),
            ),
          ),

        Expanded(
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            radius: Radius.circular(8),
            thickness: 6,
            child: ListView.builder(
              controller: _scrollController,
              itemCount: visibleProduits.length,
              itemBuilder: (context, index) {
                final produit = visibleProduits[index];

                // Récupération du stock pour ce produit
                int stockQuantity = 0;
                String produitId = produit['id'] ?? '';
                if (widget.stockData != null &&
                    widget.stockData!['produits'] != null) {
                  final stockProduits =
                      widget.stockData!['produits'] as List<dynamic>;
                  final stockProduit = stockProduits.firstWhere(
                    (p) => p['id'] == produitId,
                    orElse: () => {'stockActuel': 0},
                  );
                  stockQuantity = (stockProduit['stockActuel'] ?? 0).round();
                }

                // Récupérer les mouvements avec sécurité
                final mouvements = produit['mouvements'] ?? {};
                final ventes = _getSafeValue(mouvements, 'ventes');
                final entrees = _getSafeValue(mouvements, 'entrees');
                final ajustPlus = _getSafeValue(mouvements, 'ajustPlus');
                final ajustMoins = _getSafeValue(mouvements, 'ajustMoins');
                final transfertsPlus =
                    _getSafeValue(mouvements, 'transfertsPlus');
                final transfertsMoins =
                    _getSafeValue(mouvements, 'transfertsMoins');

                return Card(
                  elevation: 2,
                  margin: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  color: index % 2 == 0
                      ? Colors.grey.withOpacity(0.05)
                      : Colors.white,
                  child: InkWell(
                    onTap: () => _showProductDetails(context, produit),
                    child: Padding(
                      padding: EdgeInsets.all(padding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Section 1: Nom du produit et stock
                          Container(
                            width: double.infinity,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Nom du produit
                                Flexible(
                                  flex: 2,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.inventory_2_outlined,
                                          size: iconSize,
                                          color: AppColors.vert),
                                      SizedBox(width: spacing * 0.6),
                                      Flexible(
                                        child: Text(
                                          produit['nom'] ?? 'Inconnu',
                                          style: TextStyle(
                                            fontSize: fontSize,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Indicateur de stock
                                Container(
                                  constraints: BoxConstraints(maxWidth: 100),
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: stockQuantity > 0
                                        ? Colors.teal.withOpacity(0.1)
                                        : Colors.red.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Stock: ${stockQuantity.toStringAsFixed(1)}',
                                    style: TextStyle(
                                      fontSize: fontSize - 1,
                                      fontWeight: FontWeight.bold,
                                      color: stockQuantity > 0
                                          ? Colors.teal
                                          : Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: spacing * 0.6),
                          Divider(height: 4),
                          SizedBox(height: spacing * 0.6),

                          // Section 2: GridView des mouvements
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            childAspectRatio: 3.5,
                            mainAxisSpacing: spacing * 0.5,
                            crossAxisSpacing: spacing * 0.5,
                            children: [
                              _buildMobileValueItem(
                                  'Ventes', ventes, Colors.blue, fontSize),
                              _buildMobileValueItem(
                                  'Entrées', entrees, Colors.green, fontSize),
                              _buildMobileValueItem('Ajust. +', ajustPlus,
                                  Colors.amber.shade800, fontSize),
                              _buildMobileValueItem(
                                  'Ajust. -', ajustMoins, Colors.red, fontSize),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

// Widget pour afficher une valeur de mouvement
  Widget _buildMobileValueItem(
      String label, int value, Color color, double fontSize) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: Colors.white,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize - 2,
              color: Colors.black87,
            ),
          ),
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: value > 0 ? FontWeight.bold : FontWeight.normal,
              color: value > 0 ? color : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

// Méthode pour trier les produits
  void _sortProduits(List<dynamic> produits) {
    produits.sort((a, b) {
      dynamic aValue, bValue;

      // Récupérer les mouvements avec sécurité
      final mouvementsA = a['mouvements'] ?? {};
      final mouvementsB = b['mouvements'] ?? {};

      switch (_sortColumnIndex) {
        case 0: // Nom du produit
          aValue = a['nom'];
          bValue = b['nom'];
          break;
        case 1: // Stock (nouvelle colonne virtuelle)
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
          aValue = _getSafeValue(mouvementsA, 'ventes');
          bValue = _getSafeValue(mouvementsB, 'ventes');
          break;
        case 3: // Entrées
          aValue = _getSafeValue(mouvementsA, 'entrees');
          bValue = _getSafeValue(mouvementsB, 'entrees');
          break;
        case 4: // Ajustements +
          aValue = _getSafeValue(mouvementsA, 'ajustPlus');
          bValue = _getSafeValue(mouvementsB, 'ajustPlus');
          break;
        case 5: // Ajustements -
          aValue = _getSafeValue(mouvementsA, 'ajustMoins');
          bValue = _getSafeValue(mouvementsB, 'ajustMoins');
          break;
        case 6: // Transferts +
          aValue = _getSafeValue(mouvementsA, 'transfertsPlus');
          bValue = _getSafeValue(mouvementsB, 'transfertsPlus');
          break;
        case 7: // Transferts -
          aValue = _getSafeValue(mouvementsA, 'transfertsMoins');
          bValue = _getSafeValue(mouvementsB, 'transfertsMoins');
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
      if (aValue == null) aValue = 0;
      if (bValue == null) bValue = 0;

      return _sortAscending
          ? aValue.compareTo(bValue)
          : bValue.compareTo(aValue);
    });
  }

// Widget pour créer une ligne de mouvement
  Widget _buildMovementRow(
      String label, int value, Color color, double fontSize) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          // Indicateur de couleur
          Container(
            width: 8,
            height: 24,
            decoration: BoxDecoration(
              color: value > 0 ? color : Colors.grey[300],
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          SizedBox(width: 12),

          // Label
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                color: Colors.grey[800],
              ),
            ),
          ),

          // Valeur
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: value > 0 ? FontWeight.bold : FontWeight.normal,
              color: value > 0 ? color : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

// Graphique principal
  Widget _buildChart(
      BuildContext context, double fontSize, double padding, double spacing) {
    if (widget.isLoading) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 3,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
        ),
      );
    }

    // Vérifier la structure des données reçues
    final produits = _getProduitsFromData();

    if (produits.isEmpty) {
      return Center(
        child: Text(
          'Aucun produit trouvé',
          style: TextStyle(fontSize: fontSize),
        ),
      );
    }

    // Adapter dynamiquement le nombre de produits en fonction de la taille d'écran
    final screenWidth = MediaQuery.of(context).size.width;
    final maxProducts = screenWidth < 360 ? 3 : (screenWidth < 480 ? 4 : 5);

    final List<dynamic> sortedProduits = List<dynamic>.from(produits);
    sortedProduits.sort((a, b) {
      final mouvementsA = a['mouvements'] ?? {};
      final mouvementsB = b['mouvements'] ?? {};

      final ventesA = _getSafeValue(mouvementsA, 'ventes');
      final ventesB = _getSafeValue(mouvementsB, 'ventes');

      return ventesB - ventesA;
    });

    final topProduits = sortedProduits.take(maxProducts).toList();

    return OrientationBuilder(builder: (context, orientation) {
      final isPortrait = orientation == Orientation.portrait;

      return Column(
        children: [
          // Options du graphique - Layout adaptatif selon l'orientation
          Container(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: spacing * 0.6,
              runSpacing: spacing * 0.6,
              children: [
                ChoiceChip(
                  label: Text('Quantité',
                      style: TextStyle(fontSize: fontSize - 1)),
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
                ChoiceChip(
                  label: Text('Comparaison',
                      style: TextStyle(fontSize: fontSize - 1)),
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
                ChoiceChip(
                  label: Text('Linéaire',
                      style: TextStyle(fontSize: fontSize - 1)),
                  selected: _selectedChartType == 'radar',
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedChartType = 'radar';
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

          SizedBox(height: spacing * 0.8),

          // Graphique
          Expanded(
            child: _selectedChartType == 'quantite'
                ? _buildQuantityChart(topProduits, fontSize, isPortrait)
                : _selectedChartType == 'comparaison'
                    ? _buildComparisonChart(topProduits, fontSize, isPortrait)
                    : _buildLinearChart(topProduits, fontSize, isPortrait),
          ),
        ],
      );
    });
  }

// Graphique de quantité
  Widget _buildQuantityChart(
      List<dynamic> produits, double fontSize, bool isPortrait) {
    // Ajustements dynamiques selon l'orientation
    final labelRotation = isPortrait ? -60.0 : -30.0;
    final dataLabelFontSize = fontSize - 2;
    final axisFontSize = fontSize - 2;
    final legendFontSize = fontSize - 1;

    // Transformer les données pour le graphique avec _getSafeValue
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
      margin: EdgeInsets.all(5),
      plotAreaBorderWidth: 0,
      primaryXAxis: CategoryAxis(
        labelStyle: TextStyle(fontSize: axisFontSize),
        labelRotation: labelRotation.toInt(),
        maximumLabels: isPortrait ? 5 : 8,
        majorGridLines: MajorGridLines(width: 0),
        labelIntersectAction: AxisLabelIntersectAction.rotate45,
      ),
      primaryYAxis: NumericAxis(
        labelStyle: TextStyle(fontSize: axisFontSize),
        labelFormat: '{value}',
        axisLine: AxisLine(width: 0),
        majorTickLines: MajorTickLines(size: 0),
      ),
      legend: Legend(
        isVisible: true,
        position: isPortrait ? LegendPosition.bottom : LegendPosition.right,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: TextStyle(fontSize: legendFontSize),
        itemPadding: 8,
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        header: '',
        format: 'point.x : point.y',
        textStyle: TextStyle(fontSize: dataLabelFontSize),
      ),
      series: <CartesianSeries>[
        BarSeries<dynamic, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (dynamic data, _) => data['nom'],
          yValueMapper: (dynamic data, _) => data['ventes'],
          color: AppColors.vert,
          width: 0.7,
          spacing: 0.2,
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.top,
            textStyle: TextStyle(fontSize: dataLabelFontSize),
          ),
        ),
        BarSeries<dynamic, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (dynamic data, _) => data['nom'],
          yValueMapper: (dynamic data, _) => data['entrees'],
          color: Colors.orange,
          width: 0.7,
          spacing: 0.2,
        ),
      ],
    );
  }

// Graphique de comparaison
  Widget _buildComparisonChart(
      List<dynamic> produits, double fontSize, bool isPortrait) {
    // Ajustements dynamiques selon l'orientation
    final labelRotation = isPortrait ? -45.0 : -20.0;
    final dataLabelFontSize = fontSize - 2;

    final maxProducts = isPortrait ? 4 : 6;
    final visibleProduits = produits.length > maxProducts
        ? produits.sublist(0, maxProducts)
        : produits;

    List<_MovementData> chartData = [];

    for (var produit in visibleProduits) {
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
      margin: EdgeInsets.all(5),
      plotAreaBorderWidth: 0,
      primaryXAxis: CategoryAxis(
        labelStyle: TextStyle(fontSize: dataLabelFontSize),
        labelRotation: labelRotation.toInt(),
        majorGridLines: MajorGridLines(width: 0),
        labelIntersectAction: AxisLabelIntersectAction.rotate45,
      ),
      primaryYAxis: NumericAxis(
        labelStyle: TextStyle(fontSize: dataLabelFontSize),
        axisLine: AxisLine(width: 0),
        majorTickLines: MajorTickLines(size: 0),
      ),
      legend: Legend(
        isVisible: true,
        position: isPortrait ? LegendPosition.bottom : LegendPosition.right,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: TextStyle(fontSize: dataLabelFontSize),
        itemPadding: 8,
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        textStyle: TextStyle(fontSize: dataLabelFontSize),
      ),
      series: <CartesianSeries>[
        StackedColumnSeries<_MovementData, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ventes,
          color: Colors.blue,
          width: 0.5,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.entrees,
          color: Colors.green,
          width: 0.5,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Ajust. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustPlus,
          color: Colors.amber,
          width: 0.5,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Ajust. -',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustMoins,
          color: Colors.red,
          width: 0.5,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Transf. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.transfertsPlus,
          color: Colors.purple,
          width: 0.5,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Transf. -',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.transfertsMoins,
          color: Colors.orange,
          width: 0.5,
        ),
      ],
    );
  }

// Graphique linéaire
  Widget _buildLinearChart(
      List<dynamic> produits, double fontSize, bool isPortrait) {
    // Ajustements dynamiques selon l'orientation
    final maxProducts = isPortrait ? 3 : 5;
    final markerSize = isPortrait ? 6.0 : 8.0;
    final labelFontSize = fontSize - 2;

    final visibleProduits = produits.length > maxProducts
        ? produits.sublist(0, maxProducts)
        : produits;

    List<_MovementData> chartData = [];

    for (var produit in visibleProduits) {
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
      margin: EdgeInsets.all(5),
      plotAreaBorderWidth: 0,
      primaryXAxis: CategoryAxis(
        labelStyle: TextStyle(fontSize: labelFontSize),
        labelIntersectAction: AxisLabelIntersectAction.rotate45,
      ),
      primaryYAxis: NumericAxis(
        labelStyle: TextStyle(fontSize: labelFontSize),
        axisLine: AxisLine(width: 0),
        majorTickLines: MajorTickLines(size: 0),
      ),
      legend: Legend(
        isVisible: true,
        position: isPortrait ? LegendPosition.bottom : LegendPosition.right,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: TextStyle(fontSize: labelFontSize),
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        textStyle: TextStyle(fontSize: labelFontSize),
      ),
      series: <CartesianSeries>[
        LineSeries<_MovementData, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ventes,
          color: Colors.blue,
          markerSettings: MarkerSettings(
              isVisible: true, height: markerSize, width: markerSize),
          dataLabelSettings: DataLabelSettings(
            isVisible: !isPortrait,
            textStyle: TextStyle(fontSize: labelFontSize),
          ),
        ),
        LineSeries<_MovementData, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.entrees,
          color: Colors.green,
          markerSettings: MarkerSettings(
              isVisible: true, height: markerSize, width: markerSize),
          dataLabelSettings: DataLabelSettings(
            isVisible: !isPortrait,
            textStyle: TextStyle(fontSize: labelFontSize),
          ),
        ),
        LineSeries<_MovementData, String>(
          name: 'Ajust. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustPlus,
          color: Colors.amber,
          markerSettings: MarkerSettings(
              isVisible: true, height: markerSize, width: markerSize),
          dataLabelSettings: DataLabelSettings(
            isVisible: !isPortrait,
            textStyle: TextStyle(fontSize: labelFontSize),
          ),
        ),
        LineSeries<_MovementData, String>(
          name: 'Transf. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.transfertsPlus,
          color: Colors.purple,
          markerSettings: MarkerSettings(
              isVisible: true, height: markerSize, width: markerSize),
          dataLabelSettings: DataLabelSettings(
            isVisible: !isPortrait,
            textStyle: TextStyle(fontSize: labelFontSize),
          ),
        ),
      ],
    );
  }

// Afficher les détails d'un produit
  void _showProductDetails(BuildContext context, dynamic produit) {
    final isSmallScreen = MediaQuery.of(context).size.width < 360;
    final fontSize = isSmallScreen ? 14.0 : 15.0;
    final padding = isSmallScreen ? 16.0 : 20.0;

    // Récupération du stock pour ce produit
    num stockQuantity = 0;
    if (widget.stockData != null && widget.stockData!['produits'] != null) {
      final stockProduits = widget.stockData!['produits'] as List<dynamic>;
      final stockProduit = stockProduits.firstWhere(
        (p) => p['id'] == produit['id'],
        orElse: () => {'stockActuel': 0},
      );
      stockQuantity = stockProduit['stockActuel'] ?? 0;
    }

    // Récupérer les mouvements avec sécurité
    final mouvements = produit['mouvements'] ?? {};
    final ventes = _getSafeValue(mouvements, 'ventes');
    final entrees = _getSafeValue(mouvements, 'entrees');
    final ajustPlus = _getSafeValue(mouvements, 'ajustPlus');
    final ajustMoins = _getSafeValue(mouvements, 'ajustMoins');
    final transfertsPlus = _getSafeValue(mouvements, 'transfertsPlus');
    final transfertsMoins = _getSafeValue(mouvements, 'transfertsMoins');

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 3,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // En-tête élégant
            Container(
              padding: EdgeInsets.all(padding),
              decoration: BoxDecoration(
                color: AppColors.vert,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.inventory_2_outlined,
                      color: Colors.white, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      produit['nom'] ?? 'Détails du produit',
                      style: TextStyle(
                        fontSize: fontSize + 2,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Contenu principal
            Padding(
              padding: EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Catégorie du produit
                  Text(
                    'Catégorie: ${produit['categorie'] ?? 'Non catégorisé'}',
                    style: TextStyle(
                      fontSize: fontSize,
                      color: Colors.grey[700],
                    ),
                  ),
                  SizedBox(height: 10),

                  // Stock actuel
                  Row(
                    children: [
                      // Indicateur de couleur
                      Container(
                        width: 8,
                        height: 24,
                        decoration: BoxDecoration(
                          color: stockQuantity > 0 ? Colors.teal : Colors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Stock actuel: ${stockQuantity.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: fontSize,
                          fontWeight: FontWeight.bold,
                          color: stockQuantity > 0 ? Colors.teal : Colors.red,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 16),

                  // Mouvements
                  Text(
                    'Mouvements',
                    style: TextStyle(
                      fontSize: fontSize + 1,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 12),

                  // Liste des mouvements
                  _buildMovementRow('Ventes', ventes, Colors.blue, fontSize),
                  _buildMovementRow('Entrées', entrees, Colors.green, fontSize),
                  _buildMovementRow('Ajustements +', ajustPlus,
                      Colors.amber.shade800, fontSize),
                  _buildMovementRow(
                      'Ajustements -', ajustMoins, Colors.red, fontSize),
                  _buildMovementRow(
                      'Transferts +', transfertsPlus, Colors.purple, fontSize),
                  _buildMovementRow(
                      'Transferts -', transfertsMoins, Colors.orange, fontSize),
                ],
              ),
            ),

            // Boutons d'actions
            Padding(
              padding: EdgeInsets.fromLTRB(padding, 0, padding, padding),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Bouton Fermer
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Fermer',
                      style: TextStyle(
                        fontSize: fontSize,
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
} // Construction du tableau de données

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
