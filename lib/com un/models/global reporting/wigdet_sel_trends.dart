import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';

class SalesTrendWidget extends StatefulWidget {
  final Map<String, dynamic> tableauBordData;

  const SalesTrendWidget({
    Key? key,
    required this.tableauBordData,
  }) : super(key: key);

  @override
  State<SalesTrendWidget> createState() => _SalesTrendWidgetState();
}

class _SalesTrendWidgetState extends State<SalesTrendWidget> {
  String _periodeAffichage = 'jours'; // 'jours', 'semaines', 'mois'
  bool _showPrediction = true;
  
  @override
  Widget build(BuildContext context) {
    // Vérifier si les données sont disponibles
    if (!widget.tableauBordData.containsKey('donnees') ||
        !widget.tableauBordData['donnees'].containsKey('graphiques') ||
        !widget.tableauBordData['donnees']['graphiques'].containsKey('evolutionVentes')) {
      return _buildNoDataWidget();
    }

    // Récupérer les données d'évolution des ventes
    final List<dynamic> evolutionVentes = 
        widget.tableauBordData['donnees']['graphiques']['evolutionVentes'];
    
    if (evolutionVentes.isEmpty) {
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
                'Tendances & Prévisions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              Row(
                children: [
                  // Sélecteur de période
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: Colors.grey[100],
                    ),
                    child: Row(
                      children: [
                        _buildPeriodeButton('jours', 'Jours'),
                        _buildPeriodeButton('semaines', 'Semaines'),
                        _buildPeriodeButton('mois', 'Mois'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  // Toggle pour afficher/masquer les prévisions
                  Row(
                    children: [
                      const Text('Prévisions', 
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      Switch(
                        value: _showPrediction,
                        onChanged: (value) {
                          setState(() {
                            _showPrediction = value;
                          });
                        },
                        activeColor: AppColors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Graphique de tendance
          SizedBox(
            height: 350,
            child: _buildTrendChart(evolutionVentes),
          ),
          
          // Statistiques au bas du graphique
          const SizedBox(height: 16),
          _buildStatsSummary(evolutionVentes),
        ],
      ),
    );
  }
  
  Widget _buildPeriodeButton(String value, String label) {
    bool isSelected = _periodeAffichage == value;
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _periodeAffichage = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.orange : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : Colors.grey[800],
          ),
        ),
      ),
    );
  }

  Widget _buildTrendChart(List<dynamic> ventesData) {
    // Formatter pour les dates et montants
    final formatCurrency = NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    final formatDate = DateFormat('dd/MM');
    final formatDateComplet = DateFormat('EEEE d MMMM yyyy', 'fr_FR');
    
    // Agréger les données selon la période sélectionnée
    List<Map<String, dynamic>> donneesPeriode = _aggregateDataByPeriod(ventesData);
    
    // Calculer les tendances et prévisions
    List<Map<String, dynamic>> donneesPrevision = _calculatePredictions(donneesPeriode);
    
    // Préparer les points pour le graphique
    List<FlSpot> spotsTendance = [];
    List<FlSpot> spotsPrevision = [];
    List<String> labels = [];
    
    // Nombre de points pour la tendance (données réelles)
    final int nbPointsTendance = donneesPeriode.length;
    
    // Créer les points pour les données réelles
    for (int i = 0; i < nbPointsTendance; i++) {
      spotsTendance.add(FlSpot(i.toDouble(), donneesPeriode[i]['montant'].toDouble()));
      
      // Formater la date pour l'affichage
      try {
        final String dateStr = donneesPeriode[i]['date'];
        final parsedDate = DateFormat('yyyy-MM-dd').parse(dateStr);
        labels.add(formatDate.format(parsedDate));
      } catch (e) {
        labels.add('');
      }
    }
    
    // Ajouter les points de prévision
    for (int i = 0; i < donneesPrevision.length; i++) {
      int index = nbPointsTendance + i;
      spotsPrevision.add(FlSpot(index.toDouble(), donneesPrevision[i]['montant'].toDouble()));
      
      // Formater la date pour l'affichage
      try {
        final String dateStr = donneesPrevision[i]['date'];
        final parsedDate = DateFormat('yyyy-MM-dd').parse(dateStr);
        labels.add(formatDate.format(parsedDate));
      } catch (e) {
        labels.add('');
      }
    }
    
    // Trouver les valeurs min et max pour l'échelle
    double minY = 0;
    double maxY = 0;
    
    if (spotsTendance.isNotEmpty) {
      maxY = spotsTendance.map((spot) => spot.y).reduce((a, b) => a > b ? a : b);
    }
    
    if (_showPrediction && spotsPrevision.isNotEmpty) {
      final maxPrediction = spotsPrevision.map((spot) => spot.y).reduce((a, b) => a > b ? a : b);
      maxY = maxY > maxPrediction ? maxY : maxPrediction;
    }
    
    // Ajouter une marge de 20% au-dessus du maximum
    maxY = maxY * 1.2;
    
    // Calculer l'intervalle pour l'axe Y
    final double yInterval = maxY / 5;
    
    // Calculer l'intervalle pour les labels sur l'axe X
    final int nbTotalPoints = spotsTendance.length + (_showPrediction ? spotsPrevision.length : 0);
    double xInterval = 1;
    if (nbTotalPoints > 10) {
      xInterval = (nbTotalPoints / 10).ceil().toDouble();
    }
    
    // Variable pour stocker le point sélectionné
    Map<String, dynamic>? selectedPoint;
    int? selectedIndex;
    
    // Zone colorée pour la prévision
    LinearGradient predictionGradient = LinearGradient(
      colors: [
        Colors.blue.shade300,
        Colors.blue.shade300.withOpacity(0.5),
      ],
    );
    
    // Gradient pour la courbe principale
    LinearGradient mainGradient = LinearGradient(
      colors: [
        AppColors.orange,
        AppColors.orange.withOpacity(0.5),
      ],
    );
    
    return StatefulBuilder(
      builder: (context, setState) {
        return Stack(
          children: [
            LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: yInterval,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: const Color(0xffe7e8ec),
                      strokeWidth: 1,
                    );
                  },
                  getDrawingVerticalLine: (value) {
                    return FlLine(
                      color: const Color(0xffe7e8ec),
                      strokeWidth: 1,
                    );
                  },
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
                      reservedSize: 30,
                      interval: xInterval,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index >= labels.length || index < 0) {
                          return const SizedBox.shrink();
                        }
                        
                        // Si on est dans la zone de prévision, afficher différemment
                        final bool isPrediction = index >= nbPointsTendance;
                        
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            labels[index],
                            style: TextStyle(
                              color: isPrediction ? Colors.blue.shade600 : const Color(0xff68737d),
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: yInterval,
                      reservedSize: 42,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          formatCurrency.format(value),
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
                  show: true,
                  border: Border.all(color: const Color(0xffe7e8ec)),
                ),
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchSpotThreshold: 50,
                  touchCallback: (FlTouchEvent event, LineTouchResponse? touchResponse) {
                    if (event is FlPanDownEvent || event is FlLongPressStart || event is FlTapDownEvent) {
                      if (touchResponse != null && touchResponse.lineBarSpots != null && touchResponse.lineBarSpots!.isNotEmpty) {
                        final touched = touchResponse.lineBarSpots!.first;
                        final index = touched.spotIndex;
                        final barIndex = touched.barIndex;
                        
                        // Déterminer quel point est touché (tendance ou prévision)
                        if (barIndex == 0 && index < nbPointsTendance) {
                          setState(() {
                            selectedPoint = donneesPeriode[index];
                            selectedIndex = index;
                          });
                        } else if (barIndex == 1 && _showPrediction) {
                          setState(() {
                            selectedPoint = donneesPrevision[index - nbPointsTendance];
                            selectedIndex = index;
                          });
                        }
                      }
                    } else if (event is FlPanEndEvent || event is FlLongPressEnd || event is FlTapUpEvent || event is FlTapCancelEvent) {
                      // Décommenter pour effacer la sélection
                      // setState(() {
                      //   selectedPoint = null;
                      //   selectedIndex = null;
                      // });
                    }
                  },
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) => [],
                  ),
                  getTouchedSpotIndicator: (LineChartBarData barData, List<int> spotIndexes) {
                    return spotIndexes.map((spotIndex) {
                      return TouchedSpotIndicatorData(
                        FlLine(
                          color: barData.gradient?.colors.first ?? Colors.blue,
                          strokeWidth: 2,
                          dashArray: [3, 3],
                        ),
                        FlDotData(
                          getDotPainter: (spot, percent, barData, index) {
                            return FlDotCirclePainter(
                              radius: 8,
                              color: Colors.white,
                              strokeWidth: 4,
                              strokeColor: barData.gradient?.colors.first ?? Colors.blue,
                            );
                          },
                        ),
                      );
                    }).toList();
                  },
                ),
                minX: 0,
                maxX: nbPointsTendance - 1 + (_showPrediction ? spotsPrevision.length : 0).toDouble(),
                minY: minY,
                maxY: maxY,
                lineBarsData: [
                  // Ligne de tendance (données réelles)
                  LineChartBarData(
                    spots: spotsTendance,
                    isCurved: true,
                    gradient: mainGradient,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: spotsTendance.length < 20,
                      getDotPainter: (spot, percent, barData, index) {
                        if (spot.y > 0) {
                          return FlDotCirclePainter(
                            radius: 4,
                            color: AppColors.orange,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          );
                        }
                        return FlDotCirclePainter(
                          radius: 2,
                          color: AppColors.orange.withOpacity(0.5),
                          strokeWidth: 0,
                          strokeColor: Colors.transparent,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.orange.withOpacity(0.2),
                          AppColors.orange.withOpacity(0.05),
                        ],
                      ),
                    ),
                  ),
                  
                  // Ligne de prévision (si activée)
                  if (_showPrediction && spotsPrevision.isNotEmpty)
                    LineChartBarData(
                      spots: spotsPrevision,
                      isCurved: true,
                      gradient: predictionGradient,
                      barWidth: 2,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          return FlDotCirclePainter(
                            radius: 3,
                            color: Colors.blue.shade400,
                            strokeWidth: 1,
                            strokeColor: Colors.white,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.shade300.withOpacity(0.1),
                            Colors.blue.shade300.withOpacity(0.01),
                          ],
                        ),
                      ),
                      dashArray: [4, 4], // Ligne pointillée pour la prévision
                    ),
                ],
                // Ligne de séparation entre données réelles et prévisions
                extraLinesData: _showPrediction ? ExtraLinesData(
                  verticalLines: [
                    VerticalLine(
                      x: nbPointsTendance - 0.5,
                      color: Colors.blue.withOpacity(0.5),
                      strokeWidth: 1,
                      dashArray: [5, 5],
                      label: VerticalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        padding: const EdgeInsets.only(left: 10, bottom: 5),
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                        labelResolver: (line) => 'Prévisions',
                      ),
                    ),
                  ],
                ) : null,
              ),
            ),
            
            // Tooltip personnalisé
            if (selectedPoint != null && selectedIndex != null)
              Positioned(
                left: selectedIndex! / (nbPointsTendance + (_showPrediction ? spotsPrevision.length : 0) - 1) * (MediaQuery.of(context).size.width - 120),
                top: 20,
                child: Container(
                  width: 200,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: selectedIndex! >= nbPointsTendance ? Colors.blue.shade800 : Colors.grey.shade800,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 5,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Date
                      Text(
                        _formatDateTooltip(selectedPoint!['date']),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      
                      // Montant
                      Row(
                        children: [
                          Text(
                            selectedIndex! >= nbPointsTendance ? 'Prévision: ' : 'CA: ',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${formatCurrency.format(selectedPoint!['montant'])} F',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      
                      // Si c'est une prévision, afficher une note
                      if (selectedIndex! >= nbPointsTendance) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.info_outline, size: 12, color: Colors.blue.shade300),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Valeur estimée basée sur les tendances',
                                style: TextStyle(
                                  color: Colors.blue.shade300,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
  
  String _formatDateTooltip(String dateStr) {
    try {
      final parsedDate = DateFormat('yyyy-MM-dd').parse(dateStr);
      String formattedDate = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(parsedDate);
      // Première lettre en majuscule
      return formattedDate[0].toUpperCase() + formattedDate.substring(1);
    } catch (e) {
      return dateStr;
    }
  }
  
  List<Map<String, dynamic>> _aggregateDataByPeriod(List<dynamic> ventesData) {
    // Trier les données par date
    List<dynamic> sortedData = List.from(ventesData);
    sortedData.sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
    
    // Si affichage par jour, retourner les données telles quelles
    if (_periodeAffichage == 'jours') {
      return sortedData.map((data) => Map<String, dynamic>.from(data)).toList();
    }
    
    // Pour regrouper par semaine ou mois
    Map<String, Map<String, dynamic>> groupedData = {};
    
    for (var data in sortedData) {
      final String dateStr = data['date'] as String;
      final num montant = data['montant'] as num;
      
      try {
        final DateTime date = DateFormat('yyyy-MM-dd').parse(dateStr);
        String periodKey;
        
        if (_periodeAffichage == 'semaines') {
          // Calculer le début de la semaine (lundi)
          final int weekday = date.weekday;
          final DateTime startOfWeek = date.subtract(Duration(days: weekday - 1));
          periodKey = DateFormat('yyyy-MM-dd').format(startOfWeek);
        } else {
          // Par mois - premier jour du mois
          periodKey = DateFormat('yyyy-MM-01').format(date);
        }
        
        if (!groupedData.containsKey(periodKey)) {
          groupedData[periodKey] = {
            'date': periodKey,
            'montant': 0,
            'compteur': 0,
          };
        }
        
        groupedData[periodKey]!['montant'] = (groupedData[periodKey]!['montant'] as num) + montant;
        groupedData[periodKey]!['compteur'] = (groupedData[periodKey]!['compteur'] as int) + 1;
      } catch (e) {
        print('Erreur lors du parsing de la date: $e');
      }
    }
    
    // Convertir la Map en Liste et trier
    List<Map<String, dynamic>> result = groupedData.values.toList();
    result.sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
    
    return result;
  }
  
  List<Map<String, dynamic>> _calculatePredictions(List<Map<String, dynamic>> donneesPeriode) {
    if (donneesPeriode.isEmpty) {
      return [];
    }
    
    // Nombre de périodes à prédire
    final int nbPredictions = 5;
    
    // Calculer une tendance simple basée sur les dernières périodes
    List<num> derniersMontants = [];
    
    // Utiliser jusqu'à 8 dernières périodes pour la tendance
    final int nbPeriodesAnalyse = donneesPeriode.length > 8 ? 8 : donneesPeriode.length;
    for (int i = donneesPeriode.length - nbPeriodesAnalyse; i < donneesPeriode.length; i++) {
      derniersMontants.add(donneesPeriode[i]['montant'] as num);
    }
    
    // Calculer la tendance moyenne (évolution en pourcentage)
    double tendanceMoyenne = 0;
    int nbTendances = 0;
    
    for (int i = 1; i < derniersMontants.length; i++) {
      if (derniersMontants[i - 1] > 0) {
        double tendance = (derniersMontants[i] - derniersMontants[i - 1]) / derniersMontants[i - 1];
        tendanceMoyenne += tendance;
        nbTendances++;
      }
    }
    
    if (nbTendances > 0) {
      tendanceMoyenne /= nbTendances;
    }
    
    // Si la tendance est trop négative, limiter à -30%
    if (tendanceMoyenne < -0.3) tendanceMoyenne = -0.3;
    
    // Si la tendance est trop positive, limiter à +30%
    if (tendanceMoyenne > 0.3) tendanceMoyenne = 0.3;
    
    // Dernière valeur connue
    num dernierMontant = donneesPeriode.last['montant'] as num;
    String derniereDateStr = donneesPeriode.last['date'] as String;
    
    // Générer les prédictions
    List<Map<String, dynamic>> predictions = [];
    
    try {
      DateTime derniereDate = DateFormat('yyyy-MM-dd').parse(derniereDateStr);
      
      for (int i = 0; i < nbPredictions; i++) {
        // Calculer la date de la prochaine période
        DateTime nouvelleDate;
        
        if (_periodeAffichage == 'jours') {
          nouvelleDate = derniereDate.add(const Duration(days: 1));
        } else if (_periodeAffichage == 'semaines') {
          nouvelleDate = derniereDate.add(const Duration(days: 7));
        } else {
          // Passer au mois suivant
          if (derniereDate.month == 12) {
            nouvelleDate = DateTime(derniereDate.year + 1, 1, 1);
          } else {
            nouvelleDate = DateTime(derniereDate.year, derniereDate.month + 1, 1);
          }
        }
        
        // Calculer le nouveau montant avec la tendance
        num nouveauMontant = dernierMontant * (1 + tendanceMoyenne);
        
        // Ajouter un peu de variation aléatoire (+/- 5%)
        final double variation = 0.95 + (0.1 * (i % 3) / 3); // 0.95, 0.98, 1.01, 1.05
        nouveauMontant = nouveauMontant * variation;
        
        // Arrondir le montant
        nouveauMontant = nouveauMontant.round();
        
        // Ajouter à la liste des prédictions
        predictions.add({
          'date': DateFormat('yyyy-MM-dd').format(nouvelleDate),
          'montant': nouveauMontant,
          'estPrevision': true,
        });
        
        // Mettre à jour pour la prochaine itération
        derniereDate = nouvelleDate;
        dernierMontant = nouveauMontant;
      }
    } catch (e) {
      print('Erreur lors du calcul des prédictions: $e');
    }
    
    return predictions;
  }
  
  Widget _buildStatsSummary(List<dynamic> ventesData) {
    // Agréger les données selon la période sélectionnée
    List<Map<String, dynamic>> donneesPeriode = _aggregateDataByPeriod(ventesData);
    
    // Formatter pour les montants
    final formatCurrency = NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    
    // Calculer les statistiques
    num totalVentes = 0;
    num moyenneVentes = 0;
    num maxVentes = 0;
    num minVentes = double.infinity;
    String periodeMax = '';
    String periodeMin = '';
    double tendancePourcentage = 0;
    bool tendancePositive = false;
    
    if (donneesPeriode.isNotEmpty) {
      // Total et moyenne
      for (var periode in donneesPeriode) {
        final num montant = periode['montant'] as num;
        totalVentes += montant;
        
        if (montant > maxVentes) {
          maxVentes = montant;
          periodeMax = periode['date'] as String;
        }
        
        if (montant < minVentes && montant > 0) {
          minVentes = montant;
          periodeMin = periode['date'] as String;
        }
      }
      
      moyenneVentes = totalVentes / donneesPeriode.length;
      
      // Calculer la tendance (comparer la dernière période aux précédentes)
      if (donneesPeriode.length > 1) {
        final num dernierMontant = donneesPeriode.last['montant'] as num;
        
        // Calculer la moyenne des périodes précédentes (sauf la dernière)
        num totalPrecedent = 0;
        for (int i = 0; i < donneesPeriode.length - 1; i++) {
          totalPrecedent += donneesPeriode[i]['montant'] as num;
        }
        final num moyennePrecedente = totalPrecedent / (donneesPeriode.length - 1);
        
        // Calculer la tendance en pourcentage
        if (moyennePrecedente > 0) {
          tendancePourcentage = ((dernierMontant - moyennePrecedente) / moyennePrecedente * 100);
          tendancePositive = tendancePourcentage >= 0;
        }
      }
    }
    
    if (minVentes == double.infinity) {
      minVentes = 0;
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statistiques de la période',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          
          Row(
            children: [
              // Total des ventes
              Expanded(
                child: _buildStatCard(
                  title: 'Total',
                  value: formatCurrency.format(totalVentes) + ' F',
                  icon: Icons.monetization_on,
                  color: AppColors.orange,
                ),
              ),
              const SizedBox(width: 12),
              
              // Moyenne des ventes
              Expanded(
                child: _buildStatCard(
                  title: 'Moyenne',
                  value: formatCurrency.format(moyenneVentes) + ' F',
                  icon: Icons.calculate,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              
              // Valeur maximale
              Expanded(
                child: _buildStatCard(
                  title: 'Maximum',
                  value: formatCurrency.format(maxVentes) + ' F',
                  subvalue: _formatSimpleDate(periodeMax),
                  icon: Icons.arrow_upward,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              
              // Tendance
              Expanded(
                child: _buildStatCard(
                  title: 'Tendance',
                  value: tendancePourcentage.toStringAsFixed(1) + '%',
                  icon: tendancePositive ? Icons.trending_up : Icons.trending_down,
                  color: tendancePositive ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  String _formatSimpleDate(String dateStr) {
    try {
      final parsedDate = DateFormat('yyyy-MM-dd').parse(dateStr);
      return DateFormat('dd/MM').format(parsedDate);
    } catch (e) {
      return '';
    }
  }
  
  Widget _buildStatCard({
    required String title,
    required String value,
    String? subvalue,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: color.withOpacity(0.8),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          if (subvalue != null)
            Text(
              subvalue,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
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
          Icon(Icons.show_chart, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Aucune donnée disponible pour l\'analyse des tendances',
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