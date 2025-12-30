import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class MagasinsPerformanceWidgetPhone extends StatefulWidget {
  final List<dynamic> magasinsData;
  final bool isLoading;
  final Function(String)? onMagasinSelected;

  const MagasinsPerformanceWidgetPhone({
    Key? key,
    required this.magasinsData,
    this.isLoading = false,
    this.onMagasinSelected,
  }) : super(key: key);

  @override
  State<MagasinsPerformanceWidgetPhone> createState() =>
      _MagasinsPerformanceWidgetPhoneState();
}

class _MagasinsPerformanceWidgetPhoneState extends State<MagasinsPerformanceWidgetPhone> {
  String _sortCriteria = 'ventes'; // Par défaut tri par chiffre d'affaires
  bool _ascending = false; // Par défaut ordre décroissant
  int _expandedTableItems = 3; // Nombre initial d'éléments affichés dans le tableau

  @override
  Widget build(BuildContext context) {
    // Détection si l'appareil est en mode portrait
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
    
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
      padding: const EdgeInsets.all(12), // Padding réduit pour mobile
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Texte plus compact
              const Text(
                'Perfor. Magasins',
                style: TextStyle(
                  fontSize: 14, // Taille réduite
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              _buildSortDropdown(),
            ],
          ),
          const SizedBox(height: 12), // Espacement réduit

          // Graphique à barres horizontales
          if (sortedMagasins.isNotEmpty)
            Container(
              height: isPortrait ? 200 : 230, // Hauteur réduite en mode portrait
              padding: const EdgeInsets.only(right: 4),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _getMaxValue() * 1.1, // 10% d'espace en plus
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          // Calculer le nombre de magasins à afficher en fonction de l'orientation
                          final maxVisibleMagasins = isPortrait ? 5 : 7;
                          
                          if (value.toInt() >= 0 &&
                              value.toInt() < sortedMagasins.length &&
                              sortedMagasins.length <= maxVisibleMagasins) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6.0),
                              child: Text(
                                _shortenMagasinName(
                                    sortedMagasins[value.toInt()]
                                            ['magasinNom'] ??
                                        'Inconnu',
                                    maxLength: isPortrait ? 6 : 8), // Nom encore plus court en portrait
                                style: const TextStyle(
                                  color: Color(0xFF333333),
                                  fontSize: 9, // Taille encore plus réduite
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
                        reservedSize: 50, // Réduit un peu
                        interval: isPortrait ? _getGridInterval() * 2 : _getGridInterval(), // Moins d'étiquettes en mode portrait
                        getTitlesWidget: (value, meta) {
                          String formattedValue;
                          if (_sortCriteria == 'ventes' ||
                              _sortCriteria == 'valeurStock' ||
                              _sortCriteria == 'panierMoyen') {
                            formattedValue = formatCurrency.format(value);
                          } else {
                            formattedValue = formatNumber.format(value);
                          }
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              formattedValue,
                              style: const TextStyle(
                                color: Color(0xFF555555),
                                fontSize: 9, // Taille réduite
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
                    horizontalInterval: isPortrait ? _getGridInterval() * 2 : _getGridInterval(), // Moins de lignes en mode portrait
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey[200],
                        strokeWidth: 0.8, // Ligne plus fine
                      );
                    },
                  ),
                  barGroups: _generateBarGroups(sortedMagasins, isPortrait),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      tooltipPadding: const EdgeInsets.all(8),
                      tooltipMargin: 8,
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
                                  '$magasinName\nPanier: $formattedValue';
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
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11, // Taille réduite
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 12), // Espacement réduit

          // Tableau des performances avec option d'expansion
          _buildPerformanceTable(sortedMagasins, formatCurrency, formatNumber, isPortrait),
        ],
      ),
    );
  }

  Widget _buildSortDropdown() {
    return Container(
      height: 32, // Hauteur fixe plus petite
      child: DropdownButton<String>(
        value: _sortCriteria,
        underline: Container(
          height: 1.5, // Ligne plus fine
          color: Color(0xFF4B39EF),
        ),
        icon: const Icon(Icons.sort, size: 14), // Icône plus petite
        isDense: true, // Plus compact
        // La valeur minimale de itemHeight doit être kMinInteractiveDimension (48.0)
        itemHeight: 48.0,
        style: const TextStyle(
          fontSize: 12, // Police plus petite
          color: Color(0xFF333333),
        ),
        items: const [
          DropdownMenuItem(
            value: 'ventes',
            child: Text('Par CA'),
          ),
          DropdownMenuItem(
            value: 'nombreVentes',
            child: Text('Par nb ventes'),
          ),
          DropdownMenuItem(
            value: 'panierMoyen',
            child: Text('Par panier'),
          ),
          DropdownMenuItem(
            value: 'valeurStock',
            child: Text('Par stock'),
          ),
        ],
        onChanged: (value) {
          if (value != null) {
            setState(() {
              _sortCriteria = value;
            });
          }
        },
      ),
    );
  }

  Widget _buildPerformanceTable(List<dynamic> sortedMagasins,
      NumberFormat formatCurrency, NumberFormat formatNumber, bool isPortrait) {
    
    // Détermine le nombre d'éléments à afficher
    final itemCount = _expandedTableItems < sortedMagasins.length
        ? _expandedTableItems
        : sortedMagasins.length;
    
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[200]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              // En-tête du tableau
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), // Padding réduit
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
                      flex: isPortrait ? 2 : 3, // Plus petit en portrait
                      child: GestureDetector(
                        onTap: () => _changeSortOrder('magasinNom'),
                        child: const Text(
                          'Magasin',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11, // Taille réduite
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: isPortrait ? 1 : 2, // Plus petit en portrait
                      child: GestureDetector(
                        onTap: () => _changeSortOrder('ventes'),
                        child: const Text(
                          'CA',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11, // Taille réduite
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: isPortrait ? 1 : 2, // Plus petit en portrait
                      child: GestureDetector(
                        onTap: () => _changeSortOrder('nombreVentes'),
                        child: const Text(
                          'Ventes',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11, // Taille réduite
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: isPortrait ? 1 : 2, // Plus petit en portrait
                      child: GestureDetector(
                        onTap: () => _changeSortOrder('panierMoyen'),
                        child: const Text(
                          'Panier',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11, // Taille réduite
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
                itemCount: itemCount,
                itemBuilder: (context, index) {
                  final magasin = sortedMagasins[index];
                  return InkWell(
                    onTap: () {
                      if (widget.onMagasinSelected != null) {
                        widget.onMagasinSelected!(magasin['magasinId']);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), // Padding réduit
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey[200]!),
                        ),
                        color: index % 2 == 0 ? Colors.white : Colors.grey[50],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: isPortrait ? 2 : 3, // Plus petit en portrait
                            child: Text(
                              // En mode portrait, abréger le nom du magasin
                              isPortrait 
                                  ? _shortenMagasinName(magasin['magasinNom'] ?? 'Inconnu', maxLength: 10)
                                  : magasin['magasinNom'] ?? 'Inconnu',
                              style: const TextStyle(fontSize: 11), // Taille réduite
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Expanded(
                            flex: isPortrait ? 1 : 2, // Plus petit en portrait
                            child: Text(
                              formatCurrency.format(magasin['ventes'] ?? 0) + ' F',
                              style: const TextStyle(fontSize: 11), // Taille réduite
                              textAlign: TextAlign.right,
                            ),
                          ),
                          Expanded(
                            flex: isPortrait ? 1 : 2, // Plus petit en portrait
                            child: Text(
                              formatNumber.format(magasin['nombreVentes'] ?? 0),
                              style: const TextStyle(fontSize: 11), // Taille réduite
                              textAlign: TextAlign.right,
                            ),
                          ),
                          Expanded(
                            flex: isPortrait ? 1 : 2, // Plus petit en portrait
                            child: Text(
                              formatCurrency.format(magasin['panierMoyen'] ?? 0) + ' F',
                              style: const TextStyle(fontSize: 11), // Taille réduite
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
        ),
        
        // Bouton "Voir plus" si nécessaire
        if (sortedMagasins.length > _expandedTableItems)
          TextButton(
            onPressed: () {
              setState(() {
                // Augmenter le nombre d'éléments affichés
                _expandedTableItems = sortedMagasins.length;
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Voir tous (${sortedMagasins.length})',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF4B39EF),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFF4B39EF)),
              ],
            ),
          ),
        
        // Bouton "Voir moins" si tableau déjà étendu
        if (_expandedTableItems > 3 && _expandedTableItems == sortedMagasins.length)
          TextButton(
            onPressed: () {
              setState(() {
                // Réduire à 3 éléments
                _expandedTableItems = 3;
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Réduire',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF4B39EF),
                  ),
                ),
                Icon(Icons.keyboard_arrow_up, size: 16, color: Color(0xFF4B39EF)),
              ],
            ),
          ),
      ],
    );
  }

  List<BarChartGroupData> _generateBarGroups(List<dynamic> magasins, bool isPortrait) {
    // Adapter le nombre de magasins visibles selon l'orientation
    final visibleCount = isPortrait ? 5 : 7;
    final visibleMagasins = magasins.length <= visibleCount 
        ? magasins 
        : magasins.sublist(0, visibleCount);

    return List.generate(visibleMagasins.length, (index) {
      final magasin = visibleMagasins[index];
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

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: value,
            color: _getBarColor(index),
            width: isPortrait ? 14 : 18, // Barres plus fines en mode portrait
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(3),
              topRight: Radius.circular(3),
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
        _ascending = !_ascending;
      } else {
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

  String _shortenMagasinName(String name, {int maxLength = 10}) {
    if (name.length <= maxLength) return name;

    // Abréger les noms longs
    final words = name.split(' ');
    if (words.length == 1) {
      // Si un seul mot, couper avec ...
      return name.substring(0, maxLength) + '...';
    }

    // Si plusieurs mots, prendre la première lettre de chaque mot + premier mot
    if (words.length > 1) {
      String firstWord = words[0];
      String initials = '';
      
      // Pour les mots suivants, prendre juste l'initiale
      for (int i = 1; i < words.length; i++) {
        if (words[i].isNotEmpty) {
          initials += words[i][0];
        }
      }
      
      // Si le premier mot est long, le raccourcir
      if (firstWord.length > maxLength - initials.length - 1) {
        firstWord = firstWord.substring(0, maxLength - initials.length - 1);
      }
      
      return '$firstWord $initials';
    }

    // Fallback - simplement couper
    return name.substring(0, maxLength) + '...';
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.all(12), // Padding réduit
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Perfor. Magasins',
                style: TextStyle(
                  fontSize: 14, // Taille réduite
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              Container(
                width: 70, // Plus petit
                height: 22, // Plus petit
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20), // Espace réduit
          const Center(
            child: CircularProgressIndicator(),
          ),
          const SizedBox(height: 20), // Espace réduit
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(12), // Padding réduit
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Perfor. Magasins',
            style: TextStyle(
              fontSize: 14, // Taille réduite
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 20), // Espace réduit
          Icon(
            Icons.store_mall_directory_outlined,
            size: 40, // Taille réduite
            color: Colors.grey[400],
          ),
          const SizedBox(height: 12), // Espace réduit
          Text(
            'Aucune donnée disponible',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13, // Taille réduite
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20), // Espace réduit
        ],
      ),
    );
  }
}