import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class GlobalVenteEvolutionWidget extends StatefulWidget {
  final List<dynamic> ventesParJour;
  final bool isLoading;
  final double? totalPreviousPeriod; // Pour afficher la comparaison avec période précédente
  final String periodType; // Type de période (today, last_7_days, last_30_days, etc.)

  const GlobalVenteEvolutionWidget({
    Key? key,
    required this.ventesParJour,
    this.isLoading = false,
    this.totalPreviousPeriod,
    this.periodType = 'last_30_days',
  }) : super(key: key);

  @override
  State<GlobalVenteEvolutionWidget> createState() =>
      _GlobalVenteEvolutionWidgetState();
}

class _GlobalVenteEvolutionWidgetState
    extends State<GlobalVenteEvolutionWidget> {
  late List<FlSpot> _dataPoints;
  late double _minY;
  late double _maxY;
  late List<String> _xAxisLabels;
  late String _aggregationMode; // 'jour', 'semaine', ou 'mois'

  final formatCurrency =
      NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
  final formatDate = DateFormat('dd/MM');
  final formatMonthYear = DateFormat('MMM yyyy', 'fr_FR');
  final formatDayMonth = DateFormat('dd MMM', 'fr_FR');
  final formatWeek = DateFormat("'S'w", 'fr_FR');

  @override
  void initState() {
    super.initState();
    _processData();
  }

  @override
  void didUpdateWidget(GlobalVenteEvolutionWidget oldWidget) {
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

    // Choisir automatiquement le mode d'agrégation en fonction de la période
    _chooseAggregationMode();

    // Initialiser les données selon le mode d'agrégation choisi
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
    // Déterminer le nombre de jours dans la période
    int dayCount = widget.ventesParJour.length;

    // D'abord, appliquer une règle par défaut basée sur le nombre de jours
    if (dayCount <= 1) {
      // Très court - pas d'agrégation nécessaire
      _aggregationMode = 'jour';
    } else if (dayCount <= 31) {
      // Période courte (jusqu'à un mois) - afficher par jour
      _aggregationMode = 'jour';
    } else if (dayCount <= 90) {
      // Période moyenne (jusqu'à 3 mois) - afficher par semaine
      _aggregationMode = 'semaine';
    } else {
      // Période longue (plus de 3 mois) - afficher par mois
      _aggregationMode = 'mois';
    }

    // Ensuite, appliquer des règles spécifiques selon le type de période
    switch (widget.periodType) {
      // Périodes journalières - vue par jour
      case 'today':
      case 'yesterday':
      case 'day_before_yesterday':
      case 'last_3_days':
      case 'last_5_days':
      case 'last_7_days':
      case 'last_15_days':
        _aggregationMode = 'jour';
        break;
      
      // Périodes mensuelles - vue par jour
      case 'current_month':
      case 'previous_month':
        _aggregationMode = 'jour';
        break;
      
      // Périodes moyennes - vue par semaine ou jour selon le nombre
      case 'last_30_days':
        _aggregationMode = dayCount > 15 ? 'semaine' : 'jour';
        break;
      
      // Périodes trimestrielles - vue par semaine
      case 'last_90_days':
      case 'current_quarter':
      case 'previous_quarter':
        _aggregationMode = 'semaine';
        break;
      
      // Périodes longues - vue par mois
      case 'last_180_days':
      case 'last_365_days':
      case 'current_year':
      case 'previous_year':
        _aggregationMode = 'mois';
        break;
      
      // Périodes personnalisées - déterminer selon le nombre de jours
      default:
        if (widget.periodType.startsWith('custom_')) {
          // Utiliser la règle basée sur le nombre de jours, déjà appliquée
          // Pas besoin de réaffecter _aggregationMode car déjà fait
        }
        // Pour toute autre période non reconnue, conserver le mode d'affichage par défaut
        break;
    }
  }

  void _processDataPerDay() {
    _dataPoints = [];
    _xAxisLabels = [];

    // Trier les données par date
    final sortedData = List<dynamic>.from(widget.ventesParJour);
    sortedData
        .sort((a, b) => a['date'].toString().compareTo(b['date'].toString()));

    // Transformation des données pour le graphique
    for (int i = 0; i < sortedData.length; i++) {
      final dayData = sortedData[i];
      final double montant = (dayData['montant'] ?? 0).toDouble();
      _dataPoints.add(FlSpot(i.toDouble(), montant));

      // Formater la date pour l'axe des X
      final String dateStr = dayData['date'] as String;
      final DateTime date = DateTime.parse(dateStr);
      _xAxisLabels.add(formatDate.format(date));
    }

    // Calculer min et max pour l'axe Y
    _calculateYAxisRange();
  }

  void _processDataPerWeek() {
    // Map pour stocker les totaux par semaine
    final Map<String, double> weeklyTotals = {};
    final Map<String, DateTime> weekDates = {};

    // Parcourir les données pour les agréger par semaine
    for (final dayData in widget.ventesParJour) {
      final String dateStr = dayData['date'] as String;
      final DateTime date = DateTime.parse(dateStr);

      // Déterminer le numéro de semaine
      final int weekNumber = _getWeekNumber(date);
      final String weekKey = '${date.year}-W$weekNumber';

      // Ajouter le montant à la semaine correspondante
      weeklyTotals[weekKey] =
          (weeklyTotals[weekKey] ?? 0) + (dayData['montant'] ?? 0).toDouble();

      // Garder trace de la date pour l'affichage (première rencontre)
      if (!weekDates.containsKey(weekKey)) {
        weekDates[weekKey] = date;
      }
    }

    // Trier les semaines chronologiquement
    final List<String> sortedWeeks = weeklyTotals.keys.toList()..sort();

    _dataPoints = [];
    _xAxisLabels = [];

    // Créer les points de données pour le graphique
    for (int i = 0; i < sortedWeeks.length; i++) {
      final String weekKey = sortedWeeks[i];
      final double montant = weeklyTotals[weekKey] ?? 0;
      _dataPoints.add(FlSpot(i.toDouble(), montant));

      // Formater l'étiquette de la semaine
      final DateTime weekDate = weekDates[weekKey] ?? DateTime.now();
      _xAxisLabels.add(formatWeek.format(weekDate));
    }

    // Calculer min et max pour l'axe Y
    _calculateYAxisRange();
  }

  void _processDataPerMonth() {
    // Map pour stocker les totaux par mois
    final Map<String, double> monthlyTotals = {};
    final Map<String, DateTime> monthDates = {};

    // Parcourir les données pour les agréger par mois
    for (final dayData in widget.ventesParJour) {
      final String dateStr = dayData['date'] as String;
      final DateTime date = DateTime.parse(dateStr);

      // Clé pour le mois (format YYYY-MM)
      final String monthKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}';

      // Ajouter le montant au mois correspondant
      monthlyTotals[monthKey] =
          (monthlyTotals[monthKey] ?? 0) + (dayData['montant'] ?? 0).toDouble();

      // Garder trace de la date pour l'affichage (première rencontre)
      if (!monthDates.containsKey(monthKey)) {
        monthDates[monthKey] = date;
      }
    }

    // Trier les mois chronologiquement
    final List<String> sortedMonths = monthlyTotals.keys.toList()..sort();

    _dataPoints = [];
    _xAxisLabels = [];

    // Créer les points de données pour le graphique
    for (int i = 0; i < sortedMonths.length; i++) {
      final String monthKey = sortedMonths[i];
      final double montant = monthlyTotals[monthKey] ?? 0;
      _dataPoints.add(FlSpot(i.toDouble(), montant));

      // Formater l'étiquette du mois
      final DateTime monthDate = monthDates[monthKey] ?? DateTime.now();
      _xAxisLabels.add(formatMonthYear.format(monthDate));
    }

    // Calculer min et max pour l'axe Y
    _calculateYAxisRange();
  }

  int _getWeekNumber(DateTime date) {
    // Calcul du numéro de semaine selon ISO-8601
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
    // Le nombre de semaines dans une année peut être 52 ou 53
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

    // Trouver min et max
    double min = _dataPoints.first.y;
    double max = _dataPoints.first.y;

    for (final point in _dataPoints) {
      if (point.y < min) min = point.y;
      if (point.y > max) max = point.y;
    }

    // Ajouter une marge pour la lisibilité
    double margin = (max - min) * 0.1;
    _minY = min > 0 ? (min * 0.9 < 0 ? 0 : min * 0.9) : min * 1.1;
    _maxY = max * 1.1;

    // Si min et max sont égaux ou très proches, créer un range arbitraire
    if ((_maxY - _minY) < 1) {
      _minY = _minY > 0 ? _minY * 0.5 : 0;
      _maxY = _maxY > 0 ? _maxY * 1.5 : 100;
    }
  }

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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Évolution des Ventes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              // Afficher le mode d'agrégation actuel sous forme de chip
              Chip(
                label: Text(
                  _getAggregationLabel(),
                  style: TextStyle(
                    fontSize: 11,
                    color: _getAggregationColor(),
                  ),
                ),
                backgroundColor: _getAggregationColor().withOpacity(0.1),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Cartes de résumé de la période
          _buildSummaryCards(),

          const SizedBox(height: 16),

          // Graphique d'évolution
          if (widget.isLoading)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (_dataPoints.isEmpty)
            _buildEmptyState()
          else
            _buildChart(),
        ],
      ),
    );
  }

  String _getAggregationLabel() {
    switch (_aggregationMode) {
      case 'jour':
        return 'Vue journalière';
      case 'semaine':
        return 'Vue hebdomadaire';
      case 'mois':
        return 'Vue mensuelle';
      default:
        return 'Vue journalière';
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

  Widget _buildSummaryCards() {
    // Calculer le total des ventes sur la période
    double totalSales = 0;
    for (final day in widget.ventesParJour) {
      totalSales += (day['montant'] ?? 0).toDouble();
    }

    // Calculer la variation par rapport à la période précédente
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

    // Calculer la moyenne par jour
    double averagePerDay = widget.ventesParJour.isNotEmpty
        ? totalSales / widget.ventesParJour.length
        : 0;

    return Row(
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
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatCurrency.format(totalSales)} F',
                    style: const TextStyle(
                      fontSize: 18,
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
                          size: 14,
                          color: isPositive ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          variationText,
                          style: TextStyle(
                            fontSize: 12,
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
        const SizedBox(width: 12),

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
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Moyenne journalière',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatCurrency.format(averagePerDay)} F',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${widget.ventesParJour.length} jours',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Carte Période
        Expanded(
          child: Card(
            elevation: 0,
            color: Colors.grey[50],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Période',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getPeriodLabel(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _getDateRangeLabel(),
                    style: TextStyle(
                      fontSize: 12,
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

  // MÉTHODE CORRIGÉE: Retourne le label à afficher pour la période actuelle
  String _getPeriodLabel() {
    switch (widget.periodType) {
      case 'today':
        return "Aujourd'hui";
      case 'yesterday':
        return "Hier";
      case 'day_before_yesterday':
        return "Avant-hier";
      case 'last_3_days':
        return "3 derniers jours";
      case 'last_5_days':
        return "5 derniers jours";
      case 'last_7_days':
        return "7 derniers jours";
      case 'last_15_days':
        return "15 derniers jours";
      case 'last_30_days':
        return "30 derniers jours";
      case 'last_90_days':
        return "90 derniers jours";
      case 'last_180_days':
        return "180 derniers jours";
      case 'last_365_days':
        return "365 derniers jours";
      case 'current_month':
        return "Mois en cours";
      case 'previous_month':
        return "Mois précédent";
      case 'current_quarter':
        return "Trimestre en cours";
      case 'previous_quarter':
        return "Trimestre précédent";
      case 'current_year':
        return "Année en cours";
      case 'previous_year':
        return "Année précédente";
      default:
        // Traitement pour les périodes personnalisées
        if (widget.periodType.startsWith('custom_')) {
          return "Période personnalisée";
        }
        return "Période définie";
    }
  }

  String _getDateRangeLabel() {
    if (widget.ventesParJour.isEmpty) {
      return '';
    }

    // Trouver la date de début et de fin dans les données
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

  Widget _buildChart() {
    return Container(
      height: 350,
      padding: const EdgeInsets.only(right: 16, top: 16, bottom: 16),
      child: LineChart(
        LineChartData(
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (value) => Colors.deepOrange,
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
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: Colors.grey[200],
                strokeWidth: 1,
              );
            },
          ),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() >= 0 &&
                      value.toInt() < _xAxisLabels.length) {
                    // N'afficher que certaines étiquettes pour éviter l'encombrement
                    final shouldShow = _shouldShowLabel(value.toInt());
                    if (shouldShow) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          _xAxisLabels[value.toInt()],
                          style: const TextStyle(
                            color: Color(0xFF333333),
                            fontSize: 10,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                  }
                  return const SizedBox();
                },
                reservedSize: 30,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 60,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Text(
                      formatCurrency.format(value),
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
          minX: 0,
          maxX: _dataPoints.length - 1.0,
          minY: _minY,
          maxY: _maxY,
          lineBarsData: [
            LineChartBarData(
              spots: _dataPoints,
              isCurved: true,
              color: _getAggregationColor(),
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, barData, index) {
                  return FlDotCirclePainter(
                    radius: 4,
                    color: _getAggregationColor(),
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                color: _getAggregationColor().withOpacity(0.2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _shouldShowLabel(int index) {
    // Cette logique détermine quelles étiquettes afficher sur l'axe X
    // pour éviter l'encombrement
    int stepSize;

    if (_dataPoints.length <= 5) {
      return true; // Afficher toutes les étiquettes si peu de points
    } else if (_dataPoints.length <= 10) {
      stepSize = 2; // Afficher une étiquette sur deux
    } else if (_dataPoints.length <= 20) {
      stepSize = 3; // Afficher une étiquette sur trois
    } else if (_dataPoints.length <= 40) {
      stepSize = 5; // Afficher une étiquette sur cinq
    } else {
      stepSize = 7; // Afficher une étiquette sur sept pour les grands ensembles
    }

    return index % stepSize == 0 || index == _dataPoints.length - 1;
  }

  Widget _buildEmptyState() {
    return Container(
      height: 350,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.show_chart,
            size: 56,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Aucune donnée de vente disponible pour la période sélectionnée',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}