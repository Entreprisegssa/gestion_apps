import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:gestion_apps/com%20un/functions/safe_access_utils.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class MouvementsProduitsWidget extends StatefulWidget {
  final Map<String, dynamic> mouvementsData;
  final Map<String, dynamic>? stockData;
  final bool isLoading;
  final Function() onRefresh;
  final String? productId;

  const MouvementsProduitsWidget({
    Key? key,
    required this.mouvementsData,
    this.isLoading = false,
    required this.onRefresh,
    this.productId,
    this.stockData,
  }) : super(key: key);

  @override
  State<MouvementsProduitsWidget> createState() =>
      _MouvementsProduitsWidgetState();
}

class _MouvementsProduitsWidgetState extends State<MouvementsProduitsWidget>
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

    // Log les données reçues
    print('Données des mouvements reçues: ${widget.mouvementsData}');
    if (widget.stockData != null) {
      print('Données de stock reçues: ${widget.stockData}');
    }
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
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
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
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: AppColors.vert),
                    onPressed: widget.onRefresh,
                    tooltip: 'Rafraîchir les données',
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // TabBar pour basculer entre tableau et graphique
              TabBar(
                controller: _tabController,
                indicatorColor: AppColors.vert,
                labelColor: AppColors.vert,
                unselectedLabelColor: Colors.grey,
                tabs: const [
                  Tab(text: 'Tableau'),
                  Tab(text: 'Graphique'),
                ],
              ),

              const SizedBox(height: 16),

              // TabBarView pour afficher le contenu correspondant
              SizedBox(
                height: 400, // Hauteur fixe pour le contenu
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
      return const Center(child: CircularProgressIndicator());
    }

    // Vérifier la structure des données reçues
    final produits = _getProduitsFromData();

    if (produits.isEmpty) {
      return const Center(child: Text('Aucun produit trouvé'));
    }

    // Trier la liste selon la colonne sélectionnée
    _sortProduits(produits);

    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _scrollController,
        child: AnimationLimiter(
          child: DataTable(
            sortColumnIndex: _sortColumnIndex,
            sortAscending: _sortAscending,
            columnSpacing: 16,
            dataRowMinHeight: 48,
            dataRowMaxHeight: 64,
            columns: [
              DataColumn(
                label: const Text('Produit',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: const Text('Stock',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: const Text('Ventes',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: const Text('Entrées',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: const Text('Ajust. +',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: const Text('Ajust. -',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: const Text('Transf. +',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                numeric: true,
                onSort: (columnIndex, ascending) =>
                    _onSort(columnIndex, ascending, produits),
              ),
              DataColumn(
                label: const Text('Transf. -',
                    style: TextStyle(fontWeight: FontWeight.bold)),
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

  // Extraire les produits des données reçues de manière sécurisée
  List<dynamic> _getProduitsFromData() {
    // Déboguer en affichant la structure complète
    print('Structure complète des mouvements: ${widget.mouvementsData.keys}');

    if (widget.mouvementsData.isEmpty) {
      print('Données de mouvements vides');
      return [];
    }

    // Utiliser safeAccess pour extraire les produits
    final List<dynamic>? produits =
        safeAccess<List>(widget.mouvementsData, ['data', 'produits']);
    if (produits != null) {
      print('Produits trouvés dans data.produits: ${produits.length}');
      return produits;
    }

    // Alternative si les produits sont à la racine
    final List<dynamic>? produitsRoot =
        safeAccess<List>(widget.mouvementsData, ['produits']);
    if (produitsRoot != null) {
      print('Produits trouvés dans la racine: ${produitsRoot.length}');
      return produitsRoot;
    }

    // Débogage des données de stock
    if (widget.stockData != null) {
      print('Structure des données stock: ${widget.stockData!.keys}');
      final List<dynamic>? stockProduits =
          safeAccess<List>(widget.stockData!, ['produits']);
      if (stockProduits != null) {
        print('Nombre de produits dans stock: ${stockProduits.length}');
      }
    }

    print(
        '⚠️ Aucun produit trouvé dans les données. Structure: ${widget.mouvementsData}');
    return [];
  }

  // Construire une ligne de données pour le tableau
  DataRow _buildDataRow(dynamic produit, int index) {
    num stockQuantity = 0;
    final String produitId = safeAccess<String>(produit, ['id']) ?? '';

    // Déboguer les données de stock
    if (widget.stockData != null) {
      final List<dynamic>? stockProduits =
          safeAccess<List>(widget.stockData!, ['produits']);
      if (stockProduits != null) {
        print(
            'Recherche du produit $produitId dans ${stockProduits.length} produits en stock');

        // Recherche avec plus de logs
        bool found = false;
        for (var p in stockProduits) {
          if (safeAccess<String>(p, ['id']) == produitId) {
            stockQuantity = safeAccess<num>(p, ['stockActuel']) ?? 0;
            print('Trouvé! Stock actuel: $stockQuantity');
            found = true;
            break;
          }
        }

        if (!found) {
          print('Produit $produitId non trouvé dans les données de stock');
        }
      } else {
        print('Données de stock non disponibles ou structure incorrecte');
      }
    }

    // Récupérer les mouvements en vérifiant chaque propriété
    final Map<String, dynamic>? mouvements =
        safeAccess<Map<String, dynamic>>(produit, ['mouvements']);

    // Récupérer chaque type de mouvement avec sécurité (valeur par défaut 0)
    final ventes = safeAccess<num>(mouvements, ['ventes'])?.toInt() ?? 0;
    final entrees = safeAccess<num>(mouvements, ['entrees'])?.toInt() ?? 0;
    final ajustPlus = safeAccess<num>(mouvements, ['ajustPlus'])?.toInt() ?? 0;
    final ajustMoins =
        safeAccess<num>(mouvements, ['ajustMoins'])?.toInt() ?? 0;
    final transfertsPlus =
        safeAccess<num>(mouvements, ['transfertsPlus'])?.toInt() ?? 0;
    final transfertsMoins =
        safeAccess<num>(mouvements, ['transfertsMoins'])?.toInt() ?? 0;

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
                  safeAccess<String>(produit, ['nom']) ?? 'Inconnu',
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
  Widget _buildChart() {
    if (widget.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final produits = _getProduitsFromData();

    if (produits.isEmpty) {
      return const Center(child: Text('Aucun produit trouvé'));
    }

    // Limiter à 10 produits pour le graphique
    final topProduits = List<dynamic>.from(produits)
      ..sort((a, b) {
        final mouvementsA =
            safeAccess<Map<String, dynamic>>(a, ['mouvements']) ?? {};
        final mouvementsB =
            safeAccess<Map<String, dynamic>>(b, ['mouvements']) ?? {};

        final ventesA = safeAccess<num>(mouvementsA, ['ventes'])?.toInt() ?? 0;
        final ventesB = safeAccess<num>(mouvementsB, ['ventes'])?.toInt() ?? 0;

        return ventesB - ventesA;
      })
      ..take(10).toList();

    return Column(
      children: [
        // Options du graphique
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ChoiceChip(
              label: const Text('Quantité'),
              selected: _selectedChartType == 'quantite',
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedChartType = 'quantite';
                  });
                }
              },
              selectedColor: AppColors.vert.withOpacity(0.2),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Comparaison'),
              selected: _selectedChartType == 'comparaison',
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedChartType = 'comparaison';
                  });
                }
              },
              selectedColor: AppColors.vert.withOpacity(0.2),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Graphique
        Expanded(
          child: _selectedChartType == 'quantite'
              ? _buildQuantityChart(topProduits)
              : _buildComparisonChart(topProduits),
        ),
      ],
    );
  }

  // Graphique de quantité
  Widget _buildQuantityChart(List<dynamic> produits) {
    // Transformer les données pour le graphique
    final chartData = produits.map((produit) {
      final mouvements =
          safeAccess<Map<String, dynamic>>(produit, ['mouvements']) ?? {};
      final ventes = safeAccess<num>(mouvements, ['ventes'])?.toInt() ?? 0;
      final entrees = safeAccess<num>(mouvements, ['entrees'])?.toInt() ?? 0;

      return {
        'nom': safeAccess<String>(produit, ['nom']) ?? 'Inconnu',
        'ventes': ventes,
        'entrees': entrees
      };
    }).toList();

    return SfCartesianChart(
      primaryXAxis: CategoryAxis(
        labelStyle: const TextStyle(fontSize: 10),
        labelRotation: -45,
        maximumLabels: 10,
      ),
      primaryYAxis: NumericAxis(
        title: AxisTitle(text: 'Quantité'),
        labelFormat: '{value}',
      ),
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        overflowMode: LegendItemOverflowMode.wrap,
      ),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CartesianSeries>[
        ColumnSeries<dynamic, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (dynamic data, _) =>
              safeAccess<String>(data, ['nom']) ?? '',
          yValueMapper: (dynamic data, _) =>
              safeAccess<int>(data, ['ventes']) ?? 0,
          color: AppColors.vert,
          dataLabelSettings: const DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.top,
          ),
        ),
        ColumnSeries<dynamic, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (dynamic data, _) =>
              safeAccess<String>(data, ['nom']) ?? '',
          yValueMapper: (dynamic data, _) =>
              safeAccess<int>(data, ['entrees']) ?? 0,
          color: Colors.orange,
        ),
      ],
    );
  }

  // Graphique de comparaison
  Widget _buildComparisonChart(List<dynamic> produits) {
    // Préparer les données pour le graphique
    List<_MovementData> chartData = [];

    for (var produit in produits.take(5)) {
      // Limiter à 5 produits pour la lisibilité
      final mouvements =
          safeAccess<Map<String, dynamic>>(produit, ['mouvements']) ?? {};

      chartData.add(_MovementData(
        produit: safeAccess<String>(produit, ['nom']) ?? 'Inconnu',
        ventes: safeAccess<num>(mouvements, ['ventes'])?.toInt() ?? 0,
        entrees: safeAccess<num>(mouvements, ['entrees'])?.toInt() ?? 0,
        ajustPlus: safeAccess<num>(mouvements, ['ajustPlus'])?.toInt() ?? 0,
        ajustMoins: safeAccess<num>(mouvements, ['ajustMoins'])?.toInt() ?? 0,
        transfertsPlus:
            safeAccess<num>(mouvements, ['transfertsPlus'])?.toInt() ?? 0,
        transfertsMoins:
            safeAccess<num>(mouvements, ['transfertsMoins'])?.toInt() ?? 0,
      ));
    }

    return SfCartesianChart(
      primaryXAxis: CategoryAxis(),
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
      ),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CartesianSeries>[
        StackedColumnSeries<_MovementData, String>(
          name: 'Ventes',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ventes,
          color: Colors.blue,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Entrées',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.entrees,
          color: Colors.green,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Ajust. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustPlus,
          color: Colors.amber,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Ajust. -',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.ajustMoins,
          color: Colors.red,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Transf. +',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.transfertsPlus,
          color: Colors.purple,
        ),
        StackedColumnSeries<_MovementData, String>(
          name: 'Transf. -',
          dataSource: chartData,
          xValueMapper: (_MovementData data, _) => data.produit,
          yValueMapper: (_MovementData data, _) => data.transfertsMoins,
          color: Colors.orange,
        ),
      ],
    );
  }

  // Méthode pour trier les produits
  void _sortProduits(List<dynamic> produits) {
    produits.sort((a, b) {
      dynamic aValue, bValue;

      // Récupérer les mouvements
      final mouvementsA =
          safeAccess<Map<String, dynamic>>(a, ['mouvements']) ?? {};
      final mouvementsB =
          safeAccess<Map<String, dynamic>>(b, ['mouvements']) ?? {};

      switch (_sortColumnIndex) {
        case 0: // Nom du produit
          aValue = safeAccess<String>(a, ['nom']);
          bValue = safeAccess<String>(b, ['nom']);
          break;
        case 1: // Stock - Nouvelle colonne
          int aStock = 0, bStock = 0;
          if (widget.stockData != null) {
            final List<dynamic>? stockProduits =
                safeAccess<List>(widget.stockData!, ['produits']);
            if (stockProduits != null) {
              // Chercher le produit A dans les données de stock
              for (var p in stockProduits) {
                if (safeAccess<String>(p, ['id']) ==
                    safeAccess<String>(a, ['id'])) {
                  aStock = safeAccess<num>(p, ['stockActuel'])?.toInt() ?? 0;
                  break;
                }
              }

              // Chercher le produit B dans les données de stock
              for (var p in stockProduits) {
                if (safeAccess<String>(p, ['id']) ==
                    safeAccess<String>(b, ['id'])) {
                  bStock = safeAccess<num>(p, ['stockActuel'])?.toInt() ?? 0;
                  break;
                }
              }
            }
          }
          aValue = aStock;
          bValue = bStock;
          break;
        case 2: // Ventes
          aValue = safeAccess<num>(mouvementsA, ['ventes'])?.toInt() ?? 0;
          bValue = safeAccess<num>(mouvementsB, ['ventes'])?.toInt() ?? 0;
          break;
        case 3: // Entrées
          aValue = safeAccess<num>(mouvementsA, ['entrees'])?.toInt() ?? 0;
          bValue = safeAccess<num>(mouvementsB, ['entrees'])?.toInt() ?? 0;
          break;
        case 4: // Ajustements +
          aValue = safeAccess<num>(mouvementsA, ['ajustPlus'])?.toInt() ?? 0;
          bValue = safeAccess<num>(mouvementsB, ['ajustPlus'])?.toInt() ?? 0;
          break;
        case 5: // Ajustements -
          aValue = safeAccess<num>(mouvementsA, ['ajustMoins'])?.toInt() ?? 0;
          bValue = safeAccess<num>(mouvementsB, ['ajustMoins'])?.toInt() ?? 0;
          break;
        case 6: // Transferts +
          aValue =
              safeAccess<num>(mouvementsA, ['transfertsPlus'])?.toInt() ?? 0;
          bValue =
              safeAccess<num>(mouvementsB, ['transfertsPlus'])?.toInt() ?? 0;
          break;
        case 7: // Transferts -
          aValue =
              safeAccess<num>(mouvementsA, ['transfertsMoins'])?.toInt() ?? 0;
          bValue =
              safeAccess<num>(mouvementsB, ['transfertsMoins'])?.toInt() ?? 0;
          break;
        default:
          aValue = safeAccess<String>(a, ['nom']);
          bValue = safeAccess<String>(b, ['nom']);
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
    if (widget.stockData != null) {
      final List<dynamic>? stockProduits =
          safeAccess<List>(widget.stockData!, ['produits']);
      if (stockProduits != null) {
        final String produitId = safeAccess<String>(produit, ['id']) ?? '';

        for (var p in stockProduits) {
          if (safeAccess<String>(p, ['id']) == produitId) {
            stockQuantity = safeAccess<num>(p, ['stockActuel']) ?? 0;
            break;
          }
        }
      }
    }

    // Récupérer les mouvements avec sécurité
    final mouvements =
        safeAccess<Map<String, dynamic>>(produit, ['mouvements']) ?? {};
    final ventes = safeAccess<num>(mouvements, ['ventes'])?.toInt() ?? 0;
    final entrees = safeAccess<num>(mouvements, ['entrees'])?.toInt() ?? 0;
    final ajustPlus = safeAccess<num>(mouvements, ['ajustPlus'])?.toInt() ?? 0;
    final ajustMoins =
        safeAccess<num>(mouvements, ['ajustMoins'])?.toInt() ?? 0;
    final transfertsPlus =
        safeAccess<num>(mouvements, ['transfertsPlus'])?.toInt() ?? 0;
    final transfertsMoins =
        safeAccess<num>(mouvements, ['transfertsMoins'])?.toInt() ?? 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.inventory_2_outlined, color: AppColors.vert),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                safeAccess<String>(produit, ['nom']) ?? 'Détails du produit',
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
              Text('Catégorie: ${safeAccess<String>(produit, [
                        'categorie'
                      ]) ?? 'Non catégorisé'}'),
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
              _buildMovementDetailItem('Ventes', ventes, Colors.blue),
              _buildMovementDetailItem('Entrées', entrees, Colors.green),
              _buildMovementDetailItem(
                  'Ajustements +', ajustPlus, Colors.amber),
              _buildMovementDetailItem('Ajustements -', ajustMoins, Colors.red),
              _buildMovementDetailItem(
                  'Transferts entrants', transfertsPlus, Colors.purple),
              _buildMovementDetailItem(
                  'Transferts sortants', transfertsMoins, Colors.orange),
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
