import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';

class MagasinPerformanceWidget extends StatefulWidget {
  final Map<String, dynamic> tableauBordData;

  const MagasinPerformanceWidget({
    Key? key,
    required this.tableauBordData,
  }) : super(key: key);

  @override
  State<MagasinPerformanceWidget> createState() =>
      _MagasinPerformanceWidgetState();
}

class _MagasinPerformanceWidgetState extends State<MagasinPerformanceWidget>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _triCritere = 'montant'; // Par défaut: tri par montant (CA)
  bool _orderAsc = false; // Par défaut: tri descendant

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Vérifier si les données sont disponibles
    if (!widget.tableauBordData.containsKey('donnees') ||
        !widget.tableauBordData['donnees'].containsKey('detailsParMagasin')) {
      return _buildNoDataWidget();
    }

    final List<dynamic> detailsMagasins =
        widget.tableauBordData['donnees']['detailsParMagasin'];

    if (detailsMagasins.isEmpty) {
      return _buildNoDataWidget();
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
          // En-tête du widget
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Performances des Magasins',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              _buildSortMenu(),
            ],
          ),
          const SizedBox(height: 16),

          // TabBar pour différentes vues
          TabBar(
            controller: _tabController,
            labelColor: AppColors.orange,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppColors.orange,
            tabs: const [
              Tab(icon: Icon(Icons.table_chart), text: 'Tableau'),
              Tab(icon: Icon(Icons.bar_chart), text: 'Graphique'),
              Tab(icon: Icon(Icons.radar), text: 'Radar'),
            ],
          ),
          const SizedBox(height: 16),

          // Contenu selon l'onglet sélectionné
          SizedBox(
            height: 250, // Hauteur fixe pour le contenu
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTableauMagasins(detailsMagasins),
                _buildGraphiqueMagasins(detailsMagasins),
                _buildRadarChart(detailsMagasins),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortMenu() {
    return Row(
      children: [
        const Text('Trier par: ', style: TextStyle(fontSize: 12)),
        DropdownButton<String>(
          value: _triCritere,
          underline: Container(height: 1, color: Colors.grey[300]),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _triCritere = newValue;
              });
            }
          },
          items: const [
            DropdownMenuItem(
                value: 'montant', child: Text('Chiffre d\'affaires')),
            DropdownMenuItem(value: 'panier', child: Text('Panier moyen')),
            DropdownMenuItem(value: 'ventes', child: Text('Nombre de ventes')),
            DropdownMenuItem(
                value: 'rotation', child: Text('Taux de rotation')),
          ],
        ),
        IconButton(
          icon: Icon(_orderAsc ? Icons.arrow_upward : Icons.arrow_downward),
          onPressed: () {
            setState(() {
              _orderAsc = !_orderAsc;
            });
          },
          tooltip: _orderAsc ? 'Tri croissant' : 'Tri décroissant',
          iconSize: 18,
        ),
      ],
    );
  }

  Widget _buildTableauMagasins(List<dynamic> detailsMagasins) {
    // Tri des magasins selon le critère et l'ordre sélectionnés
    List<dynamic> magasinsTries = List.from(detailsMagasins);
    magasinsTries.sort((a, b) {
      dynamic valA, valB;

      switch (_triCritere) {
        case 'montant':
          valA = a['montantTotal'] as num;
          valB = b['montantTotal'] as num;
          break;
        case 'panier':
          valA = a['panierMoyen'] as num? ?? 0;
          valB = b['panierMoyen'] as num? ?? 0;
          break;
        case 'ventes':
          valA = a['nombreVentes'] as num;
          valB = b['nombreVentes'] as num;
          break;
        case 'rotation':
          // Si le taux de rotation n'est pas disponible directement, on peut le calculer
          valA = a['moyenneVentesQuotidienne'] as num? ?? 0;
          valB = b['moyenneVentesQuotidienne'] as num? ?? 0;
          break;
        default:
          valA = a['montantTotal'] as num;
          valB = b['montantTotal'] as num;
      }

      return _orderAsc ? valA.compareTo(valB) : valB.compareTo(valA);
    });

    // Formatters pour les montants et pourcentages
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    // Calculer le total pour les pourcentages
    num totalCA = detailsMagasins.fold(
        0, (sum, magasin) => sum + (magasin['montantTotal'] as num));

    return SingleChildScrollView(
      child: DataTable(
        headingRowColor: MaterialStateProperty.all(Colors.grey[100]),
        columns: const [
          DataColumn(
              label: Text('Magasin',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('CA', style: TextStyle(fontWeight: FontWeight.bold)),
              numeric: true),
          DataColumn(
              label: Text('%', style: TextStyle(fontWeight: FontWeight.bold)),
              numeric: true),
          DataColumn(
              label:
                  Text('Ventes', style: TextStyle(fontWeight: FontWeight.bold)),
              numeric: true),
          DataColumn(
              label:
                  Text('Panier', style: TextStyle(fontWeight: FontWeight.bold)),
              numeric: true),
          DataColumn(
              label: Text('Tendance',
                  style: TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: magasinsTries.map((magasin) {
          // Calcul du pourcentage de contribution
          num pourcentage = totalCA > 0
              ? (magasin['montantTotal'] as num) / totalCA * 100
              : 0;

          // Déterminer la tendance
          bool tendancePositive = magasin['tendancePositive'] ?? false;
          String tendanceValeur = magasin['tendance'] ?? '0%';

          return DataRow(
            cells: [
              DataCell(Text(magasin['magasinNom'] ?? 'Inconnu')),
              DataCell(
                  Text(formatCurrency.format(magasin['montantTotal']) + ' F')),
              DataCell(Text('${pourcentage.toStringAsFixed(1)}%')),
              DataCell(Text('${magasin['nombreVentes']}')),
              DataCell(Text(
                  formatCurrency.format(magasin['panierMoyen'] ?? 0) + ' F')),
              DataCell(
                Row(
                  children: [
                    Icon(
                      tendancePositive
                          ? Icons.arrow_upward
                          : Icons.arrow_downward,
                      color: tendancePositive ? Colors.green : Colors.red,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tendanceValeur,
                      style: TextStyle(
                        color: tendancePositive ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGraphiqueMagasins(List<dynamic> detailsMagasins) {
    // Tri des magasins selon le critère et l'ordre sélectionnés
    List<dynamic> magasinsTries = List.from(detailsMagasins);
    magasinsTries.sort((a, b) {
      dynamic valA, valB;

      switch (_triCritere) {
        case 'montant':
          valA = a['montantTotal'] as num;
          valB = b['montantTotal'] as num;
          break;
        case 'panier':
          valA = a['panierMoyen'] as num? ?? 0;
          valB = b['panierMoyen'] as num? ?? 0;
          break;
        case 'ventes':
          valA = a['nombreVentes'] as num;
          valB = b['nombreVentes'] as num;
          break;
        case 'rotation':
          valA = a['moyenneVentesQuotidienne'] as num? ?? 0;
          valB = b['moyenneVentesQuotidienne'] as num? ?? 0;
          break;
        default:
          valA = a['montantTotal'] as num;
          valB = b['montantTotal'] as num;
      }

      return _orderAsc ? valA.compareTo(valB) : valB.compareTo(valA);
    });

    // Limiter à 10 magasins pour la lisibilité
    final magasinsAffiches = magasinsTries.take(10).toList();

    // Formatter pour les montants
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    // Définir la valeur maximale pour l'échelle du graphique
    num maxValue;
    switch (_triCritere) {
      case 'montant':
        maxValue = magasinsAffiches.isEmpty
            ? 100
            : magasinsAffiches
                    .map((m) => m['montantTotal'] as num)
                    .reduce((a, b) => a > b ? a : b) *
                1.1;
        break;
      case 'panier':
        maxValue = magasinsAffiches.isEmpty
            ? 100
            : magasinsAffiches
                    .map((m) => m['panierMoyen'] as num? ?? 0)
                    .reduce((a, b) => a > b ? a : b) *
                1.1;
        break;
      case 'ventes':
        maxValue = magasinsAffiches.isEmpty
            ? 100
            : magasinsAffiches
                    .map((m) => m['nombreVentes'] as num)
                    .reduce((a, b) => a > b ? a : b) *
                1.1;
        break;
      case 'rotation':
        maxValue = magasinsAffiches.isEmpty
            ? 100
            : magasinsAffiches
                    .map((m) => m['moyenneVentesQuotidienne'] as num? ?? 0)
                    .reduce((a, b) => a > b ? a : b) *
                1.1;
        break;
      default:
        maxValue = magasinsAffiches.isEmpty
            ? 100
            : magasinsAffiches
                    .map((m) => m['montantTotal'] as num)
                    .reduce((a, b) => a > b ? a : b) *
                1.1;
    }

    String getFormattedValue(dynamic magasin) {
      switch (_triCritere) {
        case 'montant':
          return formatCurrency.format(magasin['montantTotal']) + ' F';
        case 'panier':
          return formatCurrency.format(magasin['panierMoyen'] ?? 0) + ' F';
        case 'ventes':
          return magasin['nombreVentes'].toString();
        case 'rotation':
          return (magasin['moyenneVentesQuotidienne'] ?? 0).toString();
        default:
          return formatCurrency.format(magasin['montantTotal']) + ' F';
      }
    }

    num getValue(dynamic magasin) {
      switch (_triCritere) {
        case 'montant':
          return magasin['montantTotal'] as num;
        case 'panier':
          return magasin['panierMoyen'] as num? ?? 0;
        case 'ventes':
          return magasin['nombreVentes'] as num;
        case 'rotation':
          return magasin['moyenneVentesQuotidienne'] as num? ?? 0;
        default:
          return magasin['montantTotal'] as num;
      }
    }

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue.toDouble(),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (value) => Colors.grey.shade200,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final magasin = magasinsAffiches[groupIndex];
                return BarTooltipItem(
                  '${magasin['magasinNom']}\n',
                  const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    TextSpan(
                      text: getFormattedValue(magasin),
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
                  if (value.toInt() >= magasinsAffiches.length ||
                      value.toInt() < 0) {
                    return const SizedBox.shrink();
                  }

                  final magasin = magasinsAffiches[value.toInt()];
                  String nom = magasin['magasinNom'] as String? ?? 'Inconnu';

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
                  String formattedValue;
                  switch (_triCritere) {
                    case 'montant':
                    case 'panier':
                      formattedValue = formatCurrency.format(value);
                      break;
                    default:
                      formattedValue = value.toInt().toString();
                  }

                  return Text(
                    formattedValue,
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
            magasinsAffiches.length,
            (index) => BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: getValue(magasinsAffiches[index]).toDouble(),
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
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawHorizontalLine: true,
            drawVerticalLine: false,
          ),
        ),
      ),
    );
  }

  Widget _buildRadarChart(List<dynamic> detailsMagasins) {
    // On limite à 5 magasins pour la lisibilité du radar
    List<dynamic> topMagasins = List.from(detailsMagasins);
    topMagasins.sort((a, b) =>
        (b['montantTotal'] as num).compareTo(a['montantTotal'] as num));
    topMagasins = topMagasins.take(5).toList();

    if (topMagasins.isEmpty) {
      return Center(
        child: Text(
          'Pas assez de données pour générer un graphique radar',
          style: TextStyle(color: Colors.grey[600]),
        ),
      );
    }

    // Définir les métriques (dimensions) pour le radar
    final List<String> metriques = [
      'CA',
      'Ventes',
      'Panier',
      'Quotidien',
      'Rotation'
    ];

    // Trouver les valeurs maximales pour chaque métrique
    num maxCA = topMagasins
        .map((m) => m['montantTotal'] as num)
        .reduce((a, b) => a > b ? a : b);
    num maxVentes = topMagasins
        .map((m) => m['nombreVentes'] as num)
        .reduce((a, b) => a > b ? a : b);
    num maxPanier = topMagasins
        .map((m) => m['panierMoyen'] as num? ?? 0)
        .reduce((a, b) => a > b ? a : b);
    num maxQuotidien = topMagasins
        .map((m) => m['moyenneVentesQuotidienne'] as num? ?? 0)
        .reduce((a, b) => a > b ? a : b);
    // Pour le taux de rotation, on utilise généralement moyenneVentesQuotidienne divisé par la valeur du stock
    num maxRotation =
        10; // Valeur arbitraire, à ajuster selon vos données réelles

    // Couleurs pour chaque magasin
    final List<Color> magasinColors = [
      AppColors.orange,
      Colors.blue,
      Colors.green,
      Colors.purple,
      Colors.red,
    ];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Expanded(
            child: RadarChart(
              RadarChartData(
                dataSets: List.generate(
                  topMagasins.length,
                  (index) {
                    var magasin = topMagasins[index];
                    return RadarDataSet(
                      fillColor: magasinColors[index % magasinColors.length]
                          .withOpacity(0.2),
                      borderColor: magasinColors[index % magasinColors.length],
                      entryRadius: 3,
                      dataEntries: [
                        RadarEntry(
                            value: (magasin['montantTotal'] as num).toDouble() /
                                maxCA.toDouble() *
                                10),
                        RadarEntry(
                            value: (magasin['nombreVentes'] as num).toDouble() /
                                maxVentes.toDouble() *
                                10),
                        RadarEntry(
                            value: ((magasin['panierMoyen'] as num? ?? 0)
                                    .toDouble() /
                                maxPanier.toDouble() *
                                10)),
                        RadarEntry(
                            value:
                                ((magasin['moyenneVentesQuotidienne'] as num? ??
                                            0)
                                        .toDouble() /
                                    maxQuotidien.toDouble() *
                                    10)),
                        RadarEntry(
                            value:
                                ((magasin['moyenneVentesQuotidienne'] as num? ??
                                                0)
                                            .toDouble() /
                                        (magasin['valeurStock'] as num? ?? 1)
                                            .toDouble()) /
                                    maxRotation.toDouble() *
                                    10),
                      ],
                    );
                  },
                ),
                radarBorderData: const BorderSide(color: Colors.transparent),
                radarBackgroundColor: Colors.transparent,
                borderData: FlBorderData(show: false),
                tickCount: 5,
                ticksTextStyle: const TextStyle(color: Colors.transparent),
                tickBorderData:
                    const BorderSide(color: Colors.grey, width: 0.5),
                gridBorderData:
                    BorderSide(color: Colors.grey.shade300, width: 0.5),
                titlePositionPercentageOffset: 0.1,
                titleTextStyle:
                    const TextStyle(color: Color(0xff68737d), fontSize: 12),
                getTitle: (index, angle) => RadarChartTitle(
                  text: metriques[index],
                  angle: angle,
                  positionPercentageOffset: 0.15,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Légende
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: List.generate(
              topMagasins.length,
              (index) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: magasinColors[index % magasinColors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      topMagasins[index]['magasinNom'] as String? ?? 'Inconnu',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.store, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Aucune donnée de magasin disponible',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
