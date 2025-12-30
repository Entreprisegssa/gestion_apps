import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';

class StockMovementWidget extends StatefulWidget {
  final Map<String, dynamic> tableauBordData;

  const StockMovementWidget({
    Key? key,
    required this.tableauBordData,
  }) : super(key: key);

  @override
  State<StockMovementWidget> createState() => _StockMovementWidgetState();
}

class _StockMovementWidgetState extends State<StockMovementWidget> {
  String _selectedTab = "Mouvements";
  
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
          const Text(
            'Mouvements de Stock',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),
          
          // Onglets
          Row(
            children: [
              _buildTabButton("Mouvements", Icons.swap_horiz),
              const SizedBox(width: 16),
              _buildTabButton("Top Produits", Icons.trending_up),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Contenu principal - cette fois, utilisant directement les données du tableau de bord
          _selectedTab == "Mouvements"
              ? _buildMovementsView()
              : _buildTopProductsView(),
        ],
      ),
    );
  }

  Widget _buildTabButton(String title, IconData icon) {
    final isSelected = _selectedTab == title;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = title;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.orange : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.grey[600],
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[600],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMovementsView() {
    // Vérifier si les données sont disponibles
    if (!widget.tableauBordData.containsKey('donnees') || 
        !widget.tableauBordData['donnees'].containsKey('stockMovements')) {
      return _buildNoDataWidget();
    }

    final stockMovements = widget.tableauBordData['donnees']['stockMovements'];
    if (stockMovements == null || !stockMovements.containsKey('mouvementsPendant')) {
      return _buildNoDataWidget();
    }

    final mouvements = stockMovements['mouvementsPendant'];
    if (mouvements == null) {
      return _buildNoDataWidget();
    }

    // Calculer le total des mouvements
    final totalMovements = (mouvements['entrees'] ?? 0) +
                          (mouvements['sorties'] ?? 0) +
                          (mouvements['ajustementsPositifs'] ?? 0) +
                          (mouvements['ajustementsNegatifs'] ?? 0) +
                          (mouvements['transfertsEntrants'] ?? 0) +
                          (mouvements['transfertsSortants'] ?? 0);

    if (totalMovements == 0) {
      return _buildNoDataWidget();
    }

    // Calculer le bilan net
    final netBalance = (mouvements['entrees'] ?? 0) + 
                       (mouvements['transfertsEntrants'] ?? 0) + 
                       (mouvements['ajustementsPositifs'] ?? 0) - 
                       (mouvements['sorties'] ?? 0) - 
                       (mouvements['transfertsSortants'] ?? 0) - 
                       (mouvements['ajustementsNegatifs'] ?? 0);

    return Column(
      children: [
        // Graphique des mouvements
        SizedBox(
          height: 300,
          child: _buildMovementsPieChart(mouvements, totalMovements),
        ),
        
        const SizedBox(height: 16),
        
        // Bilan net des mouvements
        _buildNetBalanceCard(netBalance),
      ],
    );
  }

  Widget _buildMovementsPieChart(Map<String, dynamic> mouvements, num totalMovements) {
    // Map des couleurs pour chaque type de mouvement
    final Map<String, Color> colors = {
      'entrees': Colors.green[400]!,
      'sorties': Colors.red[400]!,
      'ajustementsPositifs': Colors.blue[400]!,
      'ajustementsNegatifs': Colors.orange[400]!,
      'transfertsEntrants': Colors.purple[400]!,
      'transfertsSortants': Colors.teal[400]!,
    };
    
    // Map des libellés pour chaque type de mouvement
    final Map<String, String> labels = {
      'entrees': 'Entrées',
      'sorties': 'ventes',
      'ajustementsPositifs': 'Ajust+',
      'ajustementsNegatifs': 'Ajust-',
      'transfertsEntrants': 'Trans+',
      'transfertsSortants': 'Trans-',
    };
    
    // Créer les sections du graphique en camembert
    final List<PieChartSectionData> sections = [];
    
    // Ajouter chaque type de mouvement s'il a une valeur non nulle
    mouvements.forEach((key, value) {
      if (colors.containsKey(key) && (value ?? 0) > 0) {
        final percentage = (value / totalMovements * 100).toStringAsFixed(1);
        sections.add(
          PieChartSectionData(
            color: colors[key]!,
            value: value.toDouble(),
            title: '$percentage%',
            radius: 80,
            titleStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        );
      }
    });
    
    final formatter = NumberFormat('#,###');
    
    return Row(
      children: [
        // Graphique en camembert
        Expanded(
          flex: 2,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 40,
              sections: sections,
            ),
          ),
        ),
        
        // Légende du graphique
        Expanded(
          flex: 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: mouvements.entries.map((entry) {
              if (colors.containsKey(entry.key) && (entry.value ?? 0) > 0) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        color: colors[entry.key],
                      ),
                      const SizedBox(width: 8),
                      Text(
                        labels[entry.key] ?? entry.key,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatter.format(entry.value),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildNetBalanceCard(num netBalance) {
    final isPositive = netBalance >= 0;
    final formatter = NumberFormat('#,###');
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isPositive ? Colors.green[50] : Colors.red[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isPositive ? Colors.green[200]! : Colors.red[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isPositive ? Icons.trending_up : Icons.trending_down,
            color: isPositive ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bilan net des mouvements',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    isPositive ? '+' : '',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: isPositive ? Colors.green[700] : Colors.red[700],
                    ),
                  ),
                  Text(
                    formatter.format(netBalance.abs()),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: isPositive ? Colors.green[700] : Colors.red[700],
                    ),
                  ),
                  const Text(
                    ' unités',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopProductsView() {
    // Vérifier si les données des produits sont disponibles
    if (!widget.tableauBordData.containsKey('donnees') || 
        !widget.tableauBordData['donnees'].containsKey('stockMovements') ||
        !widget.tableauBordData['donnees']['stockMovements'].containsKey('produits')) {
      return _buildNoDataWidget();
    }

    final List<dynamic> products = widget.tableauBordData['donnees']['stockMovements']['produits'];
    if (products == null || products.isEmpty) {
      return _buildNoDataWidget();
    }

    // Trier les produits par le nombre de ventes (sorties)
    List<dynamic> sortedProducts = List<dynamic>.from(products);
    sortedProducts.sort((a, b) {
      final salesA = ((a['mouvementsPendant'] ?? {})['sorties'] ?? 0) as num;
      final salesB = ((b['mouvementsPendant'] ?? {})['sorties'] ?? 0) as num;
      return salesB.compareTo(salesA);
    });

    // Vérifier s'il y a des produits avec des ventes
    if (sortedProducts.isEmpty || sortedProducts.every((p) => ((p['mouvementsPendant'] ?? {})['sorties'] ?? 0) == 0)) {
      return _buildNoDataWidget();
    }

    // Limiter aux 10 premiers produits
    final topProducts = sortedProducts.take(10).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 300,
          child: _buildTopProductsChart(topProducts),
        ),
        const SizedBox(height: 16),
        _buildTopProductsInfo(),
      ],
    );
  }

  Widget _buildTopProductsChart(List<dynamic> products) {
    // Formatter pour les grands nombres
    final formatter = NumberFormat('#,###');
    
    // Trouver la valeur maximum pour l'échelle
    final maxValue = products.fold<num>(
      0, 
      (max, product) {
        final sales = ((product['mouvementsPendant'] ?? {})['sorties'] ?? 0) as num;
        return sales > max ? sales : max;
      }
    );

    if (maxValue == 0) {
      return _buildNoDataWidget();
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxValue * 1.2, // Ajouter un peu d'espace au-dessus
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (value) => Colors.grey.shade200,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final product = products[groupIndex];
              final sales = ((product['mouvementsPendant'] ?? {})['sorties'] ?? 0) as num;
              
              return BarTooltipItem(
                '${product['nom'] ?? "Inconnu"}\n',
                const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  TextSpan(
                    text: '${formatter.format(sales)} unités vendues',
                    style: TextStyle(
                      color: AppColors.orange,
                      fontWeight: FontWeight.w500,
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
                if (value.toInt() >= products.length || value.toInt() < 0) {
                  return const SizedBox.shrink();
                }

                final product = products[value.toInt()];
                String nom = product['nom'] as String? ?? 'Inconnu';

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
          products.length,
          (index) {
            final product = products[index];
            final sales = ((product['mouvementsPendant'] ?? {})['sorties'] ?? 0) as num;
            
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: sales.toDouble(),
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
            );
          },
        ),
        gridData: FlGridData(
          show: true,
          drawHorizontalLine: true,
          drawVerticalLine: false,
        ),
      ),
    );
  }

  Widget _buildTopProductsInfo() {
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
            'Ce graphique affiche les produits les plus vendus durant la période. Utilisez ces données pour optimiser votre gestion des stocks.',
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
    return SizedBox(
      height: 200,
      child: Center(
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
              'Aucune donnée disponible pour cette période',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}