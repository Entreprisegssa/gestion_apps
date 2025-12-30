import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class PeriodSelectorWidget extends StatefulWidget {
  final DateTime initialStartDate;
  final DateTime initialEndDate;
  final Function(DateTime startDate, DateTime endDate) onPeriodChanged;
  final List<String> presetPeriods;
  final bool compactMode; // Nouveau paramètre pour le mode compact (mobile)

  const PeriodSelectorWidget({
    Key? key,
    required this.initialStartDate,
    required this.initialEndDate,
    required this.onPeriodChanged,
    this.presetPeriods = const [
      'Aujourd\'hui',
      '7 jours',
      '30 jours',
      '90 jours',
      'Cette année'
    ],
    this.compactMode = false, // Par défaut, utiliser le mode standard
  }) : super(key: key);

  @override
  _PeriodSelectorWidgetState createState() => _PeriodSelectorWidgetState();
}

class _PeriodSelectorWidgetState extends State<PeriodSelectorWidget> {
  late DateTime _startDate;
  late DateTime _endDate;
  String _selectedPreset = '';
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  // Format plus court pour le mode compact
  final DateFormat _shortDateFormat = DateFormat('dd/MM');

  @override
  void initState() {
    super.initState();
    _startDate = widget.initialStartDate;
    _endDate = widget.initialEndDate;

    // Identifier automatiquement le preset correspondant aux dates initiales
    _identifyInitialPreset();
  }

  // Remplacez la méthode _identifyInitialPreset() par cette version corrigée
  void _identifyInitialPreset() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Fonction pour vérifier si deux dates sont au même jour (ignorer l'heure)
    bool isSameDay(DateTime date1, DateTime date2) {
      return date1.year == date2.year &&
          date1.month == date2.month &&
          date1.day == date2.day;
    }

    // Vérifier "Aujourd'hui"
    if (isSameDay(_startDate, today) && isSameDay(_endDate, today)) {
      _selectedPreset = 'Aujourd\'hui';
      return;
    }

    // Vérifier "7 jours"
    DateTime sevenDaysAgo = now.subtract(const Duration(days: 6));
    sevenDaysAgo =
        DateTime(sevenDaysAgo.year, sevenDaysAgo.month, sevenDaysAgo.day);
    if (isSameDay(_startDate, sevenDaysAgo) && isSameDay(_endDate, today)) {
      _selectedPreset = '7 jours';
      return;
    }

    // Vérifier "30 jours"
    DateTime thirtyDaysAgo = now.subtract(const Duration(days: 29));
    thirtyDaysAgo =
        DateTime(thirtyDaysAgo.year, thirtyDaysAgo.month, thirtyDaysAgo.day);
    if (isSameDay(_startDate, thirtyDaysAgo) && isSameDay(_endDate, today)) {
      _selectedPreset = '30 jours';
      return;
    }

    // Vérifier "90 jours"
    DateTime ninetyDaysAgo = now.subtract(const Duration(days: 89));
    ninetyDaysAgo =
        DateTime(ninetyDaysAgo.year, ninetyDaysAgo.month, ninetyDaysAgo.day);
    if (isSameDay(_startDate, ninetyDaysAgo) && isSameDay(_endDate, today)) {
      _selectedPreset = '90 jours';
      return;
    }

    // Vérifier "Cette année"
    DateTime startOfYear = DateTime(now.year, 1, 1);
    if (isSameDay(_startDate, startOfYear) && isSameDay(_endDate, today)) {
      _selectedPreset = 'Cette année';
      return;
    }

    // Si aucun préréglage ne correspond
    _selectedPreset = '';
  }

// Correction de la méthode _selectPresetPeriod
  void _selectPresetPeriod(String preset) {
    final now = DateTime.now();
    late DateTime newStartDate;
    final DateTime newEndDate =
        DateTime(now.year, now.month, now.day, 23, 59, 59);

    switch (preset) {
      case 'Aujourd\'hui':
        newStartDate = DateTime(now.year, now.month, now.day);
        break;
      case '7 jours':
        // Pour couvrir 7 jours complets, on recule de 6 jours (aujourd'hui + 6 jours précédents = 7 jours)
        newStartDate = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 6));
        break;
      case '30 jours':
        // Pour couvrir 30 jours complets, on recule de 29 jours
        newStartDate = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 29));
        break;
      case '90 jours':
        // Pour couvrir 90 jours complets, on recule de 89 jours
        newStartDate = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 89));
        break;
      case 'Cette année':
        newStartDate = DateTime(now.year, 1, 1);
        break;
      default:
        return;
    }

    setState(() {
      _startDate = newStartDate;
      _endDate = newEndDate;
      _selectedPreset = preset;
    });

    widget.onPeriodChanged(_startDate, _endDate);
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.orangeAccent, // Couleur principale
              onPrimary: Colors.white, // Texte sur couleur principale
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          // Si la date de début est après la date de fin, ajuster la date de fin
          if (_startDate.isAfter(_endDate)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = picked;
          // Si la date de fin est avant la date de début, ajuster la date de début
          if (_endDate.isBefore(_startDate)) {
            _startDate = _endDate;
          }
        }
        _selectedPreset = ''; // Réinitialiser le preset sélectionné
        _identifyInitialPreset(); // Vérifier si la nouvelle sélection correspond à un preset
      });

      widget.onPeriodChanged(_startDate, _endDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Vérifier si on utilise le mode compact (mobile) ou le mode standard
    return widget.compactMode ? _buildCompactLayout() : _buildStandardLayout();
  }

  // Layout standard pour tablette/desktop
  Widget _buildStandardLayout() {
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
            'Période d\'analyse',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),
          // Préréglages de période
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: widget.presetPeriods.map((preset) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(preset),
                    selected: _selectedPreset == preset,
                    onSelected: (selected) {
                      if (selected) {
                        _selectPresetPeriod(preset);
                      }
                    },
                    backgroundColor: Colors.grey[100],
                    selectedColor: AppColors.orange,
                    labelStyle: TextStyle(
                      color: _selectedPreset == preset
                          ? Colors.white
                          : Colors.black87,
                      fontWeight: _selectedPreset == preset
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          // Sélecteurs de date personnalisés
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _selectDate(context, true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 16, color: AppColors.orange),
                        const SizedBox(width: 8),
                        Text(
                          _dateFormat.format(_startDate),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('à', style: TextStyle(fontSize: 14)),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => _selectDate(context, false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 16, color: AppColors.orange),
                        const SizedBox(width: 8),
                        Text(
                          _dateFormat.format(_endDate),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Layout compact pour mobile
  Widget _buildCompactLayout() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec les dates sélectionnées
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Titre et période sélectionnée
              Expanded(
                child: Row(
                  children: [
                    Text(
                      _selectedPreset.isNotEmpty
                          ? _selectedPreset
                          : "${_shortDateFormat.format(_startDate)} - ${_shortDateFormat.format(_endDate)}",
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        // Afficher un dialogue pour sélectionner les dates
                        _showDateSelectionDialog(context);
                      },
                    ),
                  ],
                ),
              ),

              // Chips de période rapide
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildQuickPeriodChip('7j', '7 jours'),
                  const SizedBox(width: 4),
                  _buildQuickPeriodChip('30j', '30 jours'),
                  const SizedBox(width: 4),
                  _buildQuickPeriodChip('90j', '90 jours'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Widget pour les chips de période rapide en mode compact
  Widget _buildQuickPeriodChip(String label, String period) {
    bool isSelected = _selectedPreset == period;

    return InkWell(
      onTap: () => _selectPresetPeriod(period),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.orange : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  // Afficher un dialogue pour sélectionner les dates
  void _showDateSelectionDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.0)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Titre du dialogue
              const Text(
                'Sélectionner une période',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Périodes prédéfinies
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.presetPeriods.map((preset) {
                  return ChoiceChip(
                    label: Text(preset, style: const TextStyle(fontSize: 12)),
                    selected: _selectedPreset == preset,
                    onSelected: (selected) {
                      if (selected) {
                        _selectPresetPeriod(preset);
                        Navigator.pop(context);
                      }
                    },
                    backgroundColor: Colors.grey[100],
                    selectedColor: AppColors.orange,
                    labelStyle: TextStyle(
                      color: _selectedPreset == preset
                          ? Colors.white
                          : Colors.black87,
                      fontWeight: _selectedPreset == preset
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Sélection de dates personnalisée
              const Text(
                'Période personnalisée',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Sélecteurs de date
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        _selectDate(context, true);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today,
                                size: 14, color: AppColors.orange),
                            const SizedBox(width: 6),
                            Text(
                              _dateFormat.format(_startDate),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('à', style: TextStyle(fontSize: 12)),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(context);
                        _selectDate(context, false);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today,
                                size: 14, color: AppColors.orange),
                            const SizedBox(width: 6),
                            Text(
                              _dateFormat.format(_endDate),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Bouton d'application
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onPeriodChanged(_startDate, _endDate);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Appliquer'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
