import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class MagasinsPerformanceWidget extends StatefulWidget {
  final List<dynamic> magasinsData;
  final bool isLoading;
  final Function(String)? onMagasinSelected;

  const MagasinsPerformanceWidget({
    Key? key,
    required this.magasinsData,
    this.isLoading = false,
    this.onMagasinSelected,
  }) : super(key: key);

  @override
  State<MagasinsPerformanceWidget> createState() =>
      _MagasinsPerformanceWidgetState();
}

class _MagasinsPerformanceWidgetState extends State<MagasinsPerformanceWidget> {
  String _sortCriteria = 'ventes'; // Par défaut tri par chiffre d'affaires
  bool _ascending = false; // Par défaut ordre décroissant

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return _buildLoadingState();
    }

    if (widget.magasinsData.isEmpty) {
      return _buildEmptyState();
    }

    // Formateurs pour les nombres
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final formatNumber = NumberFormat.compact(locale: 'fr_FR');

    // Trier les magasins selon le critère sélectionné
    final sortedMagasins = _sortMagasins();

    return Container(
      padding: const EdgeInsets.all(4),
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
                'Perfor. Magasins',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              _buildSortDropdown(),
            ],
          ),
          const SizedBox(height: 16),

          // Graphique à barres horizontales
          if (sortedMagasins.length > 0)
            Container(
              height: 250,
              padding: const EdgeInsets.only(right: 8),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _getMaxValue() * 1.1, // 10% d'espace en plus
                  titlesData: FlTitlesData(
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
                          // Limiter le nombre de magasins affichés à 7 pour éviter l'encombrement
                          if (value.toInt() >= 0 &&
                              value.toInt() < sortedMagasins.length &&
                              sortedMagasins.length <= 58) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                _shortenMagasinName(
                                    sortedMagasins[value.toInt()]
                                            ['magasinNom'] ??
                                        'Inconnu'),
                                style: const TextStyle(
                                  color: Color(0xFF333333),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 60,
                        getTitlesWidget: (value, meta) {
                          String formattedValue;
                          if (_sortCriteria == 'ventes' ||
                              _sortCriteria == 'valeurStock') {
                            formattedValue = formatCurrency.format(value);
                          } else {
                            formattedValue = formatNumber.format(value);
                          }
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Text(
                              formattedValue,
                              style: const TextStyle(
                                color: Color(0xFF555555),
                                fontSize: 10,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: _getGridInterval(),
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey[200],
                        strokeWidth: 1,
                      );
                    },
                  ),
                  barGroups: _generateBarGroups(sortedMagasins),
                  // Configuration du tooltip avec texte blanc
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      // Définir le style du texte de tooltip en blanc
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        String tooltipText = '';
                        if (groupIndex < sortedMagasins.length) {
                          final magasin = sortedMagasins[groupIndex];
                          final String magasinName =
                              magasin['magasinNom'] ?? 'Inconnu';

                          double value = 0;
                          String formattedValue = '';

                          switch (_sortCriteria) {
                            case 'ventes':
                              value = (magasin['ventes'] ?? 0).toDouble();
                              formattedValue =
                                  formatCurrency.format(value) + ' F';
                              tooltipText = '$magasinName\nCA: $formattedValue';
                              break;
                            case 'nombreVentes':
                              value = (magasin['nombreVentes'] ?? 0).toDouble();
                              formattedValue = formatNumber.format(value);
                              tooltipText =
                                  '$magasinName\nVentes: $formattedValue';
                              break;
                            case 'panierMoyen':
                              value = (magasin['panierMoyen'] ?? 0).toDouble();
                              formattedValue =
                                  formatCurrency.format(value) + ' F';
                              tooltipText =
                                  '$magasinName\nPanier Moyen: $formattedValue';
                              break;
                            case 'valeurStock':
                              value = (magasin['valeurStock'] ?? 0).toDouble();
                              formattedValue =
                                  formatCurrency.format(value) + ' F';
                              tooltipText =
                                  '$magasinName\nStock: $formattedValue';
                              break;
                          }
                        }
                        return BarTooltipItem(
                          tooltipText,
                          // Style du texte en blanc
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 20),

          // Tableau des performances
          _buildPerformanceTable(sortedMagasins, formatCurrency, formatNumber),
        ],
      ),
    );
  }

  Widget _buildSortDropdown() {
    return DropdownButton<String>(
      value: _sortCriteria,
      underline: Container(
        height: 2,
        color: Color(0xFF4B39EF),
      ),
      icon: const Icon(Icons.sort, size: 16),
      isDense: true,
      items: const [
        DropdownMenuItem(
          value: 'ventes',
          child: Text('Par CA'),
        ),
        DropdownMenuItem(
          value: 'nombreVentes',
          child: Text('Par nombre de ventes'),
        ),
        DropdownMenuItem(
          value: 'panierMoyen',
          child: Text('Par panier moyen'),
        ),
        DropdownMenuItem(
          value: 'valeurStock',
          child: Text('Par valeur de stock'),
        ),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _sortCriteria = value;
          });
        }
      },
    );
  }

  Widget _buildPerformanceTable(List<dynamic> sortedMagasins,
      NumberFormat formatCurrency, NumberFormat formatNumber) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // En-tête du tableau
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: GestureDetector(
                    onTap: () => _changeSortOrder('magasinNom'),
                    child: const Text(
                      'Magasin',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _changeSortOrder('ventes'),
                    child: const Text(
                      'CA',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _changeSortOrder('nombreVentes'),
                    child: const Text(
                      'Ventes',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _changeSortOrder('panierMoyen'),
                    child: const Text(
                      'Panier',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Corps du tableau
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sortedMagasins.length,
            itemBuilder: (context, index) {
              final magasin = sortedMagasins[index];
              return InkWell(
                onTap: () {
                  if (widget.onMagasinSelected != null) {
                    widget.onMagasinSelected!(magasin['magasinId']);
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Colors.grey[200]!),
                    ),
                    color: index % 2 == 0 ? Colors.white : Colors.grey[50],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          magasin['magasinNom'] ?? 'Inconnu',
                          style: const TextStyle(fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          formatCurrency.format(magasin['ventes'] ?? 0) + ' F',
                          style: const TextStyle(fontSize: 13),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          formatNumber.format(magasin['nombreVentes'] ?? 0),
                          style: const TextStyle(fontSize: 13),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          formatCurrency.format(magasin['panierMoyen'] ?? 0) +
                              ' F',
                          style: const TextStyle(fontSize: 13),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  List<BarChartGroupData> _generateBarGroups(List<dynamic> magasins) {
    // Limiter le nombre de magasins affichés dans le graphique
    final visibleMagasins = magasins.length <= 7
        ? magasins
        : magasins.sublist(
            0, 7); // Limiter à 7 magasins pour éviter l'encombrement

    return List.generate(visibleMagasins.length, (index) {
      final magasin = visibleMagasins[index];
      double value = 0;

      // Sélectionner la valeur appropriée selon le critère de tri
      switch (_sortCriteria) {
        case 'ventes':
          value = (magasin['ventes'] ?? 0).toDouble();
          break;
        case 'nombreVentes':
          value = (magasin['nombreVentes'] ?? 0).toDouble();
          break;
        case 'panierMoyen':
          value = (magasin['panierMoyen'] ?? 0).toDouble();
          break;
        case 'valeurStock':
          value = (magasin['valeurStock'] ?? 0).toDouble();
          break;
      }

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: value,
            color: _getBarColor(index),
            width: 20,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ],
      );
    });
  }

  Color _getBarColor(int index) {
    List<Color> colors = [
      Color(0xFF4B39EF),
      Color(0xFF2EC947),
      Color(0xFF3F51B5),
      Color(0xFFFFA000),
      Color(0xFF9C27B0),
      Color(0xFF795548),
      Color(0xFF00796B),
    ];

    return colors[index % colors.length];
  }

  List<dynamic> _sortMagasins() {
    final sortedList = List<dynamic>.from(widget.magasinsData);

    sortedList.sort((a, b) {
      dynamic valueA, valueB;

      // Extraire les valeurs pour la comparaison
      switch (_sortCriteria) {
        case 'magasinNom':
          valueA = a['magasinNom'] ?? '';
          valueB = b['magasinNom'] ?? '';
          break;
        case 'ventes':
          valueA = a['ventes'] ?? 0;
          valueB = b['ventes'] ?? 0;
          break;
        case 'nombreVentes':
          valueA = a['nombreVentes'] ?? 0;
          valueB = b['nombreVentes'] ?? 0;
          break;
        case 'panierMoyen':
          valueA = a['panierMoyen'] ?? 0;
          valueB = b['panierMoyen'] ?? 0;
          break;
        case 'valeurStock':
          valueA = a['valeurStock'] ?? 0;
          valueB = b['valeurStock'] ?? 0;
          break;
        default:
          valueA = a['ventes'] ?? 0;
          valueB = b['ventes'] ?? 0;
      }

      // Comparaison pour le tri
      if (_sortCriteria == 'magasinNom') {
        return _ascending
            ? valueA.toString().compareTo(valueB.toString())
            : valueB.toString().compareTo(valueA.toString());
      } else {
        return _ascending ? valueA.compareTo(valueB) : valueB.compareTo(valueA);
      }
    });

    return sortedList;
  }

  void _changeSortOrder(String criteria) {
    setState(() {
      if (_sortCriteria == criteria) {
        // Si on clique sur le même critère, inverser l'ordre
        _ascending = !_ascending;
      } else {
        // Nouveau critère, tri par défaut (décroissant pour les chiffres, croissant pour les noms)
        _sortCriteria = criteria;
        _ascending = (criteria == 'magasinNom');
      }
    });
  }

  double _getMaxValue() {
    double maxValue = 0;

    for (var magasin in widget.magasinsData) {
      double value = 0;

      switch (_sortCriteria) {
        case 'ventes':
          value = (magasin['ventes'] ?? 0).toDouble();
          break;
        case 'nombreVentes':
          value = (magasin['nombreVentes'] ?? 0).toDouble();
          break;
        case 'panierMoyen':
          value = (magasin['panierMoyen'] ?? 0).toDouble();
          break;
        case 'valeurStock':
          value = (magasin['valeurStock'] ?? 0).toDouble();
          break;
      }

      if (value > maxValue) {
        maxValue = value;
      }
    }

    return maxValue;
  }

  double _getGridInterval() {
    final maxValue = _getMaxValue();

    // Déterminer un intervalle approprié pour la grille
    if (maxValue <= 10) {
      return 1;
    } else if (maxValue <= 100) {
      return 10;
    } else if (maxValue <= 1000) {
      return 100;
    } else if (maxValue <= 10000) {
      return 1000;
    } else if (maxValue <= 100000) {
      return 10000;
    } else if (maxValue <= 1000000) {
      return 100000;
    } else {
      return 1000000;
    }
  }

  String _shortenMagasinName(String name) {
    if (name.length <= 10) return name;

    // Abréger les noms longs
    final words = name.split(' ');
    if (words.length == 1) {
      return name.substring(0, 10) + '...';
    }

    String shortened = '';
    for (var word in words) {
      if (word.length > 3) {
        shortened += word.substring(0, 3) + '. ';
      } else {
        shortened += word + ' ';
      }
    }

    return shortened.trim();
  }

  Widget _buildLoadingState() {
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Performance des Magasins',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              Container(
                width: 80,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          const Center(
            child: CircularProgressIndicator(),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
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
        children: [
          const Text(
            'Performance des Magasins',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 30),
          Icon(
            Icons.store_mall_directory_outlined,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune donnée de magasin disponible pour la période sélectionnée',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
