import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'dart:async';

class OptimiziPeriodeSelector extends StatefulWidget {
  final String initialPeriodType;
  final Function(String periodType) onPeriodChanged;
  final bool compactMode;

  const OptimiziPeriodeSelector({
    Key? key,
    required this.initialPeriodType,
    required this.onPeriodChanged,
    this.compactMode = false,
  }) : super(key: key);

  @override
  _OptimiziPeriodeSelectorState createState() => _OptimiziPeriodeSelectorState();
}

class _OptimiziPeriodeSelectorState extends State<OptimiziPeriodeSelector> {
  String _selectedPeriodType = 'last_30_days';
  List<Map<String, String>> _availablePeriods = [];
  bool _isLoading = true;
  final ServiceReportingOptimiseNew _reportingService = ServiceReportingOptimiseNew();

  @override
  void initState() {
    super.initState();
    _selectedPeriodType = widget.initialPeriodType;
    _loadAvailablePeriods();
  }

  Future<void> _loadAvailablePeriods() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Récupérer les périodes disponibles depuis le service
      final periods = await _reportingService.getPeriodesDisponibles();
      setState(() {
        _availablePeriods = periods;
        _isLoading = false;
      });
    } catch (e) {
      // En cas d'erreur, utiliser les périodes par défaut
      setState(() {
        _availablePeriods = _getDefaultPeriods();
        _isLoading = false;
      });
    }
  }

  List<Map<String, String>> _getDefaultPeriods() {
    return [
      {'type': 'today', 'label': "Aujourd'hui"},
      {'type': 'yesterday', 'label': 'Hier'},
      {'type': 'day_before_yesterday', 'label': 'Avant-hier'},
      {'type': 'last_3_days', 'label': '3 jours'},
      {'type': 'last_5_days', 'label': '5 jours'},
      {'type': 'last_7_days', 'label': '7 jours'},
      {'type': 'last_15_days', 'label': '15 jours'},
      {'type': 'last_30_days', 'label': '30 jours'},
      {'type': 'last_90_days', 'label': '90 jours'},
      {'type': 'last_180_days', 'label': '180 jours'},
      {'type': 'last_365_days', 'label': '1 an'},
      {'type': 'last_730_days', 'label': '2 ans'},
      {'type': 'last_1095_days', 'label': '3 ans'},
      {'type': 'current_month', 'label': 'Mois en cours'},
      {'type': 'previous_month', 'label': 'Mois précédent'},
      {'type': 'current_quarter', 'label': 'Trimestre actuel'},
      {'type': 'previous_quarter', 'label': 'Trimestre précédent'},
      {'type': 'current_year', 'label': 'Année en cours'},
      {'type': 'previous_year', 'label': 'Année précédente'},
    ];
  }

  void _selectPeriod(String periodType) {
    setState(() {
      _selectedPeriodType = periodType;
    });
    widget.onPeriodChanged(periodType);
  }

  String _getPeriodLabel(String periodType) {
    final period = _availablePeriods.firstWhere(
      (p) => p['type'] == periodType,
      orElse: () => {'type': periodType, 'label': periodType},
    );
    return period['label'] ?? periodType;
  }

  @override
  Widget build(BuildContext context) {
    return widget.compactMode 
      ? _buildCompactLayout() 
      : _buildStandardLayout();
  }

  Widget _buildStandardLayout() {
    if (_isLoading) {
      return _buildLoadingWidget();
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Période d\'analyse',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              // Bouton pour afficher toutes les périodes
              TextButton(
                onPressed: () => _showPeriodSelectionModal(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  backgroundColor: Colors.grey[100],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Voir toutes',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.view_list_rounded, 
                      size: 14, 
                      color: AppColors.orange,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Affichage des périodes couramment utilisées
          _buildCommonPeriodsGrid(),
        ],
      ),
    );
  }

  Widget _buildCommonPeriodsGrid() {
    // Sélection de périodes courantes à afficher sur l'écran principal
    final commonPeriodTypes = [
      'today', 'yesterday', 'last_7_days', 
      'last_30_days', 'last_90_days', 'current_month', 
      'current_year', 'previous_month'
    ];
    
    final commonPeriods = commonPeriodTypes
      .map((type) => _availablePeriods.firstWhere(
        (p) => p['type'] == type, 
        orElse: () => {'type': type, 'label': type}
      ))
      .toList();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: commonPeriods.map((period) {
        final periodType = period['type']!;
        final label = period['label']!;
        final isSelected = _selectedPeriodType == periodType;
        
        return ChoiceChip(
          label: Text(label),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              _selectPeriod(periodType);
            }
          },
          backgroundColor: Colors.grey[100],
          selectedColor: AppColors.orange,
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCompactLayout() {
    if (_isLoading) {
      return _buildLoadingWidget(compact: true);
    }

    // Sélection de périodes pour l'affichage compact
    final quickPeriodTypes = ['today', 'last_7_days', 'last_30_days'];

    return GestureDetector(
      onTap: () => _showPeriodSelectionModal(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Indicateur de période sélectionnée
            Expanded(
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.orange),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _getPeriodLabel(_selectedPeriodType),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                        overflow: TextOverflow.ellipsis,
                      ),
                      maxLines: 1,
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, size: 16),
                ],
              ),
            ),
            
            // Sélection rapide
            Row(
              mainAxisSize: MainAxisSize.min,
              children: quickPeriodTypes.map((periodType) {
                String shortLabel;
                switch (periodType) {
                  case 'today':
                    shortLabel = "Auj.";
                    break;
                  case 'last_7_days':
                    shortLabel = "7j";
                    break;
                  case 'last_30_days':
                    shortLabel = "30j";
                    break;
                  default:
                    shortLabel = periodType;
                }
                
                return Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: _buildQuickPeriodChip(periodType, shortLabel),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingWidget({bool compact = false}) {
    return Container(
      padding: compact 
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(compact ? 8 : 12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: compact ? 3 : 5,
            offset: Offset(0, compact ? 1 : 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Chargement...',
            style: TextStyle(
              fontSize: compact ? 12 : 14,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPeriodChip(String periodType, String shortLabel) {
    final bool isSelected = _selectedPeriodType == periodType;

    return InkWell(
      onTap: () => _selectPeriod(periodType),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.orange : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          shortLabel,
          style: TextStyle(
            fontSize: 10,
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  void _showPeriodSelectionModal(BuildContext context) {
    // Organiser les périodes par catégorie
    final dailyPeriods = _availablePeriods.where((p) => 
      ['today', 'yesterday', 'day_before_yesterday'].contains(p['type'])
    ).toList();
    
    final shortRangePeriods = _availablePeriods.where((p) => 
      p['type']!.startsWith('last_') && 
      int.tryParse(p['type']!.split('_')[1]) != null && 
      int.parse(p['type']!.split('_')[1]) <= 90
    ).toList();
    
    final longRangePeriods = _availablePeriods.where((p) => 
      p['type']!.startsWith('last_') && 
      int.tryParse(p['type']!.split('_')[1]) != null && 
      int.parse(p['type']!.split('_')[1]) > 90
    ).toList();
    
    final calendarPeriods = _availablePeriods.where((p) => 
      p['type']!.contains('month') || 
      p['type']!.contains('quarter') || 
      p['type']!.contains('year')
    ).toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Sélectionner une période',
              style: TextStyle(
                fontSize: 16, // Reduced from 18
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 18), // Reduced icon size
              onPressed: () => Navigator.of(context).pop(),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8), // Reduced padding
        content: Container(
          width: double.maxFinite,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Jours
                if (dailyPeriods.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 8, bottom: 4),
                    child: Text(
                      'Jours spécifiques',
                      style: TextStyle(
                        fontSize: 12, // Reduced from 14
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  _buildImprovedPeriodGrid(dailyPeriods),
                  const Divider(height: 16), // Reduced height
                ],
                
                // Courtes périodes
                if (shortRangePeriods.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 4, bottom: 2), // Reduced padding
                    child: Text(
                      'Périodes courtes',
                      style: TextStyle(
                        fontSize: 12, // Reduced from 14
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  _buildImprovedPeriodGrid(shortRangePeriods),
                  const Divider(height: 16), // Reduced height
                ],
                
                // Longues périodes
                if (longRangePeriods.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 4, bottom: 2), // Reduced padding
                    child: Text(
                      'Périodes longues',
                      style: TextStyle(
                        fontSize: 12, // Reduced from 14
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  _buildImprovedPeriodGrid(longRangePeriods),
                  const Divider(height: 16), // Reduced height
                ],
                
                // Périodes calendaires
                if (calendarPeriods.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 4, bottom: 2), // Reduced padding
                    child: Text(
                      'Périodes calendaires',
                      style: TextStyle(
                        fontSize: 12, // Reduced from 14
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  _buildImprovedPeriodGrid(calendarPeriods),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: Colors.grey[700],
              minimumSize: const Size(60, 30), // Smaller button size
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), // Reduced padding
            ),
            child: const Text('Annuler', style: TextStyle(fontSize: 12)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.orange,
              foregroundColor: Colors.white,
              minimumSize: const Size(70, 30), // Smaller button size
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), // Reduced padding
            ),
            child: const Text('Confirmer', style: TextStyle(fontSize: 12)),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12), // Reduced from 16
        ),
      ),
    );
  }

  // New improved grid method with more items per row and more compact styling
  Widget _buildImprovedPeriodGrid(List<Map<String, String>> periods) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4, // Increased from 3 to show more items per row
        childAspectRatio: 2.2, // Adjusted for better proportions
        crossAxisSpacing: 6, // Reduced from 8
        mainAxisSpacing: 6, // Reduced from 8
      ),
      itemCount: periods.length,
      itemBuilder: (context, index) {
        final period = periods[index];
        final periodType = period['type']!;
        final label = period['label']!;
        final isSelected = _selectedPeriodType == periodType;
        
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              _selectPeriod(periodType);
              Navigator.of(context).pop();
            },
            borderRadius: BorderRadius.circular(6), // Reduced from 8
            child: Ink(
              decoration: BoxDecoration(
                color: isSelected ? AppColors.orange : Colors.grey[50], // Lighter background
                borderRadius: BorderRadius.circular(6), // Reduced from 8
                border: Border.all(
                  color: isSelected ? AppColors.orange : Colors.grey[300]!,
                  width: 1, // Thinner border
                ),
                // Add subtle shadow for depth
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: AppColors.orange.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  )
                ] : null,
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11, // Reduced from 12
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1, // Limit to one line
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Keep the old method for backward compatibility
  Widget _buildPeriodGrid(List<Map<String, String>> periods) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 2.5,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: periods.length,
      itemBuilder: (context, index) {
        final period = periods[index];
        final periodType = period['type']!;
        final label = period['label']!;
        final isSelected = _selectedPeriodType == periodType;
        
        return InkWell(
          onTap: () {
            _selectPeriod(periodType);
            Navigator.of(context).pop();
          },
          child: Container(
            decoration: BoxDecoration(
              color: isSelected ? AppColors.orange : Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
              border: isSelected 
                ? null 
                : Border.all(color: Colors.grey[300]!),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }
}