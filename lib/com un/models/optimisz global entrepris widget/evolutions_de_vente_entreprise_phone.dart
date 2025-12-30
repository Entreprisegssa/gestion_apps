import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class GlobalVenteEvolutionWidgetPhone extends StatefulWidget {
  final List<dynamic> ventesParJour;
  final bool isLoading;
  final double? totalPreviousPeriod;
  final String periodType;

  const GlobalVenteEvolutionWidgetPhone({
    Key? key,
    required this.ventesParJour,
    this.isLoading = false,
    this.totalPreviousPeriod,
    this.periodType = 'last_30_days',
  }) : super(key: key);

  @override
  State<GlobalVenteEvolutionWidgetPhone> createState() =>
      _GlobalVenteEvolutionWidgetPhoneState();
}

class _GlobalVenteEvolutionWidgetPhoneState
    extends State<GlobalVenteEvolutionWidgetPhone> {
  late List<FlSpot> _dataPoints;
  late double _minY;
  late double _maxY;
  late List<String> _xAxisLabels;
  late String _aggregationMode;

  final formatCurrency =
      NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
  final formatDate = DateFormat('dd/MM');
  final formatMonthYear = DateFormat('MMM', 'fr_FR');
  final formatDayMonth = DateFormat('dd MMM', 'fr_FR');
  final formatWeek = DateFormat("'S'w", 'fr_FR');

  @override
  void initState() {
    super.initState();
    _processData();
  }

  @override
  void didUpdateWidget(GlobalVenteEvolutionWidgetPhone oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ventesParJour != widget.ventesParJour ||
        oldWidget.periodType != widget.periodType) {
      _processData();
    }
  }

  void _processData() {
    if (widget.ventesParJour.isEmpty) {
      _dataPoints = [];
      _minY = 0;
      _maxY = 100;
      _xAxisLabels = [];
      _aggregationMode = 'jour';
      return;
    }

    _chooseAggregationMode();

    switch (_aggregationMode) {
      case 'jour':
        _processDataPerDay();
        break;
      case 'semaine':
        _processDataPerWeek();
        break;
      case 'mois':
        _processDataPerMonth();
        break;
    }
  }

  void _chooseAggregationMode() {
    int dayCount = widget.ventesParJour.length;

    // Règle plus adaptée aux mobiles: privilégier des vues plus agrégées
    if (dayCount <= 1) {
      _aggregationMode = 'jour';
    } else if (dayCount <= 15) { // Seuil réduit pour les mobiles
      _aggregationMode = 'jour';
    } else if (dayCount <= 60) { // Plage étendue pour l'agrégation hebdomadaire
      _aggregationMode = 'semaine';
    } else {
      _aggregationMode = 'mois';
    }

    // Règles spécifiques selon le type de période
    switch (widget.periodType) {
      case 'today':
      case 'yesterday':
      case 'day_before_yesterday':
      case 'last_3_days':
      case 'last_5_days':
        _aggregationMode = 'jour';
        break;
      
      case 'last_7_days':
      case 'last_15_days':
      case 'current_month':
      case 'previous_month':
        _aggregationMode = dayCount > 10 ? 'semaine' : 'jour'; // Seuil abaissé pour mobile
        break;
      
      case 'last_30_days':
        _aggregationMode = 'semaine'; // Toujours par semaine sur mobile
        break;
      
      case 'last_90_days':
      case 'current_quarter':
      case 'previous_quarter':
        _aggregationMode = 'semaine';
        break;
      
      case 'last_180_days':
      case 'last_365_days':
      case 'current_year':
      case 'previous_year':
        _aggregationMode = 'mois';
        break;
      
      default:
        if (widget.periodType.startsWith('custom_')) {
          // Agrégation plus agressive sur mobile
          if (dayCount > 14) {
            _aggregationMode = dayCount > 60 ? 'mois' : 'semaine';
          }
        }
        break;
    }
  }

  void _processDataPerDay() {
    _dataPoints = [];
    _xAxisLabels = [];

    final sortedData = List<dynamic>.from(widget.ventesParJour);
    sortedData
        .sort((a, b) => a['date'].toString().compareTo(b['date'].toString()));

    for (int i = 0; i < sortedData.length; i++) {
      final dayData = sortedData[i];
      final double montant = (dayData['montant'] ?? 0).toDouble();
      _dataPoints.add(FlSpot(i.toDouble(), montant));

      final String dateStr = dayData['date'] as String;
      final DateTime date = DateTime.parse(dateStr);
      // Format plus compact pour mobile
      _xAxisLabels.add(formatDate.format(date));
    }

    _calculateYAxisRange();
  }

  void _processDataPerWeek() {
    final Map<String, double> weeklyTotals = {};
    final Map<String, DateTime> weekDates = {};

    for (final dayData in widget.ventesParJour) {
      final String dateStr = dayData['date'] as String;
      final DateTime date = DateTime.parse(dateStr);

      final int weekNumber = _getWeekNumber(date);
      final String weekKey = '${date.year}-W$weekNumber';

      weeklyTotals[weekKey] =
          (weeklyTotals[weekKey] ?? 0) + (dayData['montant'] ?? 0).toDouble();

      if (!weekDates.containsKey(weekKey)) {
        weekDates[weekKey] = date;
      }
    }

    final List<String> sortedWeeks = weeklyTotals.keys.toList()..sort();

    _dataPoints = [];
    _xAxisLabels = [];

    for (int i = 0; i < sortedWeeks.length; i++) {
      final String weekKey = sortedWeeks[i];
      final double montant = weeklyTotals[weekKey] ?? 0;
      _dataPoints.add(FlSpot(i.toDouble(), montant));

      final DateTime weekDate = weekDates[weekKey] ?? DateTime.now();
      // Format plus concis pour mobile, juste S+numéro
      _xAxisLabels.add('S${_getWeekNumber(weekDate)}');
    }

    _calculateYAxisRange();
  }

  void _processDataPerMonth() {
    final Map<String, double> monthlyTotals = {};
    final Map<String, DateTime> monthDates = {};

    for (final dayData in widget.ventesParJour) {
      final String dateStr = dayData['date'] as String;
      final DateTime date = DateTime.parse(dateStr);

      final String monthKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}';

      monthlyTotals[monthKey] =
          (monthlyTotals[monthKey] ?? 0) + (dayData['montant'] ?? 0).toDouble();

      if (!monthDates.containsKey(monthKey)) {
        monthDates[monthKey] = date;
      }
    }

    final List<String> sortedMonths = monthlyTotals.keys.toList()..sort();

    _dataPoints = [];
    _xAxisLabels = [];

    for (int i = 0; i < sortedMonths.length; i++) {
      final String monthKey = sortedMonths[i];
      final double montant = monthlyTotals[monthKey] ?? 0;
      _dataPoints.add(FlSpot(i.toDouble(), montant));

      final DateTime monthDate = monthDates[monthKey] ?? DateTime.now();
      // Format plus concis pour mobile, juste le mois abrégé
      _xAxisLabels.add(formatMonthYear.format(monthDate));
    }

    _calculateYAxisRange();
  }

  int _getWeekNumber(DateTime date) {
    int dayOfYear = int.parse(DateFormat('D').format(date));
    int woy = ((dayOfYear - date.weekday + 10) / 7).floor();
    if (woy < 1) {
      woy = _getWeeksInYear(date.year - 1);
    } else if (woy > _getWeeksInYear(date.year)) {
      woy = 1;
    }
    return woy;
  }

  int _getWeeksInYear(int year) {
    DateTime dec28 = DateTime(year, 12, 28);
    int dayOfDec28 = int.parse(DateFormat('D').format(dec28));
    return ((dayOfDec28 - dec28.weekday + 10) / 7).floor();
  }

  void _calculateYAxisRange() {
    if (_dataPoints.isEmpty) {
      _minY = 0;
      _maxY = 100;
      return;
    }

    double min = _dataPoints.first.y;
    double max = _dataPoints.first.y;

    for (final point in _dataPoints) {
      if (point.y < min) min = point.y;
      if (point.y > max) max = point.y;
    }

    double margin = (max - min) * 0.1;
    _minY = min > 0 ? (min * 0.9 < 0 ? 0 : min * 0.9) : min * 1.1;
    _maxY = max * 1.1;

    if ((_maxY - _minY) < 1) {
      _minY = _minY > 0 ? _minY * 0.5 : 0;
      _maxY = _maxY > 0 ? _maxY * 1.5 : 100;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Détection si l'appareil est en mode portrait
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
    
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Texte plus petit pour mobile
              const Text(
                'Évolution des Ventes',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              Chip(
                label: Text(
                  _getAggregationLabel(),
                  style: TextStyle(
                    fontSize: 10, // Taille réduite
                    color: _getAggregationColor(),
                  ),
                ),
                backgroundColor: _getAggregationColor().withOpacity(0.1),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Affichage adaptatif selon l'orientation
          isPortrait
              ? _buildPortraitSummaryCards()
              : _buildSummaryCards(),

          const SizedBox(height: 12),

          if (widget.isLoading)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (_dataPoints.isEmpty)
            _buildEmptyState()
          else
            // Hauteur adaptative selon l'orientation
            Container(
              height: isPortrait ? 250 : 300,
              child: _buildChart(isPortrait),
            ),
        ],
      ),
    );
  }

  // Nouveau widget pour affichage portrait (cartes empilées)
  Widget _buildPortraitSummaryCards() {
    // Calculs identiques à _buildSummaryCards
    double totalSales = 0;
    for (final day in widget.ventesParJour) {
      totalSales += (day['montant'] ?? 0).toDouble();
    }

    double variation = 0;
    String variationText = 'N/A';
    bool isPositive = true;

    if (widget.totalPreviousPeriod != null && widget.totalPreviousPeriod! > 0) {
      variation = ((totalSales - widget.totalPreviousPeriod!) /
              widget.totalPreviousPeriod!) *
          100;
      isPositive = variation >= 0;
      variationText = '${variation.abs().toStringAsFixed(1)}%';
    }

    double averagePerDay = widget.ventesParJour.isNotEmpty
        ? totalSales / widget.ventesParJour.length
        : 0;

    // Version empilée pour portrait
    return Column(
      children: [
        // Rangée avec Total et Moyenne
        Row(
          children: [
            // Total de la période
            Expanded(
              child: Card(
                elevation: 0,
                color: Colors.grey[50],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.grey[200]!),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatCurrency.format(totalSales)} F',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (widget.totalPreviousPeriod != null)
                        Row(
                          children: [
                            Icon(
                              isPositive
                                  ? Icons.arrow_upward
                                  : Icons.arrow_downward,
                              size: 12,
                              color: isPositive ? Colors.green : Colors.red,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              variationText,
                              style: TextStyle(
                                fontSize: 11,
                                color: isPositive ? Colors.green : Colors.red,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Moyenne par jour
            Expanded(
              child: Card(
                elevation: 0,
                color: Colors.grey[50],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.grey[200]!),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Moyenne/jour',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatCurrency.format(averagePerDay)} F',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${widget.ventesParJour.length} jours',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 8),
        
        // Période en pleine largeur
        Card(
          elevation: 0,
          color: Colors.grey[50],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Période',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getPeriodLabel(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  _getDateRangeLabel(),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    // Version horizontale (identique à l'original mais avec des tailles réduites)
    double totalSales = 0;
    for (final day in widget.ventesParJour) {
      totalSales += (day['montant'] ?? 0).toDouble();
    }

    double variation = 0;
    String variationText = 'N/A';
    bool isPositive = true;

    if (widget.totalPreviousPeriod != null && widget.totalPreviousPeriod! > 0) {
      variation = ((totalSales - widget.totalPreviousPeriod!) /
              widget.totalPreviousPeriod!) *
          100;
      isPositive = variation >= 0;
      variationText = '${variation.abs().toStringAsFixed(1)}%';
    }

    double averagePerDay = widget.ventesParJour.isNotEmpty
        ? totalSales / widget.ventesParJour.length
        : 0;

    return Row(
      children: [
        Expanded(
          child: Card(
            elevation: 0,
            color: Colors.grey[50],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatCurrency.format(totalSales)} F',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (widget.totalPreviousPeriod != null)
                    Row(
                      children: [
                        Icon(
                          isPositive
                              ? Icons.arrow_upward
                              : Icons.arrow_downward,
                          size: 12,
                          color: isPositive ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          variationText,
                          style: TextStyle(
                            fontSize: 11,
                            color: isPositive ? Colors.green : Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        Expanded(
          child: Card(
            elevation: 0,
            color: Colors.grey[50],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Moyenne/jour',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatCurrency.format(averagePerDay)} F',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${widget.ventesParJour.length} j',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Card(
            elevation: 0,
            color: Colors.grey[50],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Période',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _getPeriodLabel(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _getDateRangeLabel(),
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _getAggregationLabel() {
    switch (_aggregationMode) {
      case 'jour':
        return "Vue jour";
      case 'semaine':
        return "Vue semaine";
      case 'mois':
        return "Vue mois";
      default:
        return "Vue jour";
    }
  }

  Color _getAggregationColor() {
    switch (_aggregationMode) {
      case 'jour':
        return const Color(0xFF4B39EF);
      case 'semaine':
        return const Color(0xFF2EC947);
      case 'mois':
        return const Color(0xFFFFA000);
      default:
        return const Color(0xFF4B39EF);
    }
  }

  String _getPeriodLabel() {
    switch (widget.periodType) {
      case 'today':
        return "Aujourd'hui";
      case 'yesterday':
        return "Hier";
      case 'day_before_yesterday':
        return "Avant-hier";
      case 'last_3_days':
        return "3 derniers j.";
      case 'last_5_days':
        return "5 derniers j.";
      case 'last_7_days':
        return "7 derniers j.";
      case 'last_15_days':
        return "15 derniers j.";
      case 'last_30_days':
        return "30 derniers j.";
      case 'last_90_days':
        return "90 derniers j.";
      case 'last_180_days':
        return "180 derniers j.";
      case 'last_365_days':
        return "365 derniers j.";
      case 'current_month':
        return "Mois en cours";
      case 'previous_month':
        return "Mois précédent";
      case 'current_quarter':
        return "Trim. en cours";
      case 'previous_quarter':
        return "Trim. précédent";
      case 'current_year':
        return "Année en cours";
      case 'previous_year':
        return "Année précéd.";
      default:
        if (widget.periodType.startsWith('custom_')) {
          return "Période perso.";
        }
        return "Période définie";
    }
  }

  String _getDateRangeLabel() {
    if (widget.ventesParJour.isEmpty) {
      return '';
    }

    String? minDateStr;
    String? maxDateStr;

    for (final day in widget.ventesParJour) {
      final String dateStr = day['date'] as String;
      if (minDateStr == null || dateStr.compareTo(minDateStr) < 0) {
        minDateStr = dateStr;
      }
      if (maxDateStr == null || dateStr.compareTo(maxDateStr) > 0) {
        maxDateStr = dateStr;
      }
    }

    if (minDateStr != null && maxDateStr != null) {
      final DateTime minDate = DateTime.parse(minDateStr);
      final DateTime maxDate = DateTime.parse(maxDateStr);
      return '${formatDayMonth.format(minDate)} - ${formatDayMonth.format(maxDate)}';
    }

    return '';
  }

  Widget _buildChart(bool isPortrait) {
    return LineChart(
      LineChartData(
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (value) => Colors.deepOrange,
            tooltipMargin: 16,
            getTooltipItems: (List<LineBarSpot> touchedSpots) {
              return touchedSpots.map((spot) {
                final int index = spot.x.toInt();
                String xLabel =
                    index < _xAxisLabels.length ? _xAxisLabels[index] : '';

                return LineTooltipItem(
                  '$xLabel\n${formatCurrency.format(spot.y)} F',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                );
              }).toList();
            },
          ),
        ),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: isPortrait ? null : 2, // Moins de lignes en portrait
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[200],
              strokeWidth: 0.8, // Lignes plus fines
            );
          },
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24, // Espace réduit
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 &&
                    value.toInt() < _xAxisLabels.length) {
                  // Écart augmenté entre les labels pour éviter l'encombrement sur mobile
                  final bool shouldShow = _shouldShowLabel(value.toInt(), isPortrait);
                  if (shouldShow) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        _xAxisLabels[value.toInt()],
                        style: const TextStyle(
                          color: Color(0xFF555555),
                          fontSize: 9, // Taille réduite
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                }
                return const SizedBox();
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 50, // Espace réduit
              getTitlesWidget: (value, meta) {
                // Réduire le nombre de labels sur l'axe Y en mode portrait
                if (isPortrait && value % 2 != 0 && value != _maxY) {
                  return const SizedBox();
                }
                
                return Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: Text(
                    formatCurrency.format(value),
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
        minX: 0,
        maxX: _dataPoints.length - 1.0,
        minY: _minY,
        maxY: _maxY,
        lineBarsData: [
          LineChartBarData(
            spots: _dataPoints,
            isCurved: true,
            color: _getAggregationColor(),
            barWidth: 2.5, // Ligne légèrement plus fine
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: !isPortrait || _dataPoints.length < 10, // Cacher les points en mode portrait sauf si peu de données
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 3, // Taille réduite des points
                  color: _getAggregationColor(),
                  strokeWidth: 1,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              color: _getAggregationColor().withOpacity(0.15), // Transparence augmentée
            ),
          ),
        ],
      ),
    );
  }

  bool _shouldShowLabel(int index, bool isPortrait) {
    // Logique adaptée selon l'orientation
    // En portrait, on montre moins d'étiquettes
    int stepSize;
    
    if (_dataPoints.length <= 3) {
      return true; // Tous afficher si très peu de points
    } else if (_dataPoints.length <= 7) {
      stepSize = isPortrait ? 2 : 1; // En portrait: un sur deux, en paysage: tous
    } else if (_dataPoints.length <= 14) {
      stepSize = isPortrait ? 3 : 2; // En portrait: un sur trois, en paysage: un sur deux
    } else if (_dataPoints.length <= 30) {
      stepSize = isPortrait ? 5 : 3; // En portrait: un sur cinq, en paysage: un sur trois
    } else {
      stepSize = isPortrait ? 7 : 5; // En portrait: un sur sept, en paysage: un sur cinq
    }

    // Toujours afficher le premier et le dernier point
    return index % stepSize == 0 || index == 0 || index == _dataPoints.length - 1;
  }

  Widget _buildEmptyState() {
    return Container(
      height: 250, // Hauteur réduite
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.show_chart,
            size: 48, // Taille réduite
            color: Colors.grey[400],
          ),
          const SizedBox(height: 12),
          Text(
            'Aucune donnée disponible',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}