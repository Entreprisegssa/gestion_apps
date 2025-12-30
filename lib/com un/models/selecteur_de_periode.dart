import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SelecteurDePeriode extends StatefulWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final Function(DateTime, DateTime) onPeriodSelected;
  final Color selectedColor;
  final Color unselectedColor;
  final Color selectedTextColor;
  final Color unselectedTextColor;
  final double height;
  final double borderRadius;
  final EdgeInsets padding;
  final String dateFormat;
  final String hintTextStart;
  final String hintTextEnd;
  final String separatorText;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String cancelText;
  final String confirmText;
  final String saveText;
  final bool compact; // Nouvelle propriété pour le mode compact

  const SelecteurDePeriode({
    Key? key,
    required this.onPeriodSelected,
    this.startDate,
    this.endDate,
    this.selectedColor = const Color(0xFFFF6600),
    this.unselectedColor = Colors.white,
    this.selectedTextColor = Colors.white,
    this.unselectedTextColor = Colors.black87,
    this.height = 36,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.dateFormat = 'dd/MM/yyyy',
    this.hintTextStart = 'Début',
    this.hintTextEnd = 'Fin',
    this.separatorText = 'au',
    this.firstDate,
    this.lastDate,
    this.cancelText = 'Annuler',
    this.confirmText = 'Confirmer',
    this.saveText = 'Enregistrer',
    this.compact = false, // Par défaut, mode non-compact
  }) : super(key: key);

  @override
  State<SelecteurDePeriode> createState() => _SelecteurDePeriodeState();
}

class _SelecteurDePeriodeState extends State<SelecteurDePeriode> {
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    _endDate = widget.endDate;
  }

  @override
  void didUpdateWidget(SelecteurDePeriode oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Mettre à jour les dates si elles changent en externe
    if (widget.startDate != oldWidget.startDate) {
      _startDate = widget.startDate;
    }
    if (widget.endDate != oldWidget.endDate) {
      _endDate = widget.endDate;
    }
  }

  // Sélectionner la plage de dates en une seule fois
  Future<void> _selectDateRange(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime minDate = widget.firstDate ?? DateTime(now.year - 10);
    final DateTime maxDate = widget.lastDate ?? DateTime(now.year + 10);
    
    // Définir la plage initiale si elle existe déjà
    DateTimeRange? initialRange;
    if (_startDate != null && _endDate != null) {
      initialRange = DateTimeRange(start: _startDate!, end: _endDate!);
    }

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: minDate,
      lastDate: maxDate,
      initialDateRange: initialRange,
      cancelText: widget.cancelText,
      confirmText: widget.confirmText,
      saveText: widget.saveText,
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: widget.selectedColor,
            appBarTheme: AppBarTheme(
              backgroundColor: widget.selectedColor,
              foregroundColor: widget.selectedTextColor,
            ),
            scaffoldBackgroundColor: Colors.white,
            colorScheme: ColorScheme.light(
              primary: widget.selectedColor,
              onPrimary: widget.selectedTextColor,
              surface: Colors.white,
              onSurface: Colors.black,
              background: Colors.white,
              onBackground: Colors.black,
              secondary: widget.selectedColor.withOpacity(0.7),
            ),
            dialogBackgroundColor: Colors.white,
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: widget.selectedColor,
              dayBackgroundColor: MaterialStateProperty.all(widget.selectedColor),
              headerForegroundColor: widget.selectedTextColor,
              rangeSelectionBackgroundColor: widget.selectedColor.withOpacity(0.1),
              rangePickerHeaderBackgroundColor: widget.selectedColor,
              rangePickerHeaderForegroundColor: widget.selectedTextColor,
              rangeSelectionOverlayColor: MaterialStateProperty.all(
                widget.selectedColor.withOpacity(0.2)
              ),
              surfaceTintColor: Colors.white,
              dividerColor: Colors.grey.shade300,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      
      // Notifier le widget parent du changement
      widget.onPeriodSelected(picked.start, picked.end);
    }
  }

  // Vérifier si une période est sélectionnée
  bool get hasPeriod => _startDate != null && _endDate != null;

  @override
  Widget build(BuildContext context) {
    // Format de date adapté selon le mode (compact ou normal)
    final String compactDateFormat = 'dd/MM/yy'; // Format court pour le mode compact
    final String dateFormat = widget.compact ? compactDateFormat : widget.dateFormat;
    
    final String startText = _startDate != null 
        ? DateFormat(dateFormat).format(_startDate!)
        : widget.hintTextStart;
    
    final String endText = _endDate != null 
        ? DateFormat(dateFormat).format(_endDate!)
        : widget.hintTextEnd;

    return InkWell(
      onTap: () => _selectDateRange(context),
      child: Container(
        height: widget.height,
        padding: widget.compact 
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6) 
            : widget.padding,
        decoration: BoxDecoration(
          color: hasPeriod ? widget.selectedColor : widget.unselectedColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: hasPeriod
              ? null
              : Border.all(color: Colors.grey.shade300),
          boxShadow: hasPeriod 
              ? [
                  BoxShadow(
                    color: widget.selectedColor.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ] 
              : null,
        ),
        child: widget.compact ? _buildCompactLayout(startText, endText) : _buildStandardLayout(startText, endText),
      ),
    );
  }

  // Layout pour l'affichage standard
  Widget _buildStandardLayout(String startText, String endText) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Icône de calendrier
        Icon(
          Icons.date_range_outlined,
          size: 18,
          color: hasPeriod ? widget.selectedTextColor : Colors.grey,
        ),
        const SizedBox(width: 8),
        
        // Date de début
        Text(
          startText,
          style: TextStyle(
            color: _startDate != null 
                ? (hasPeriod ? widget.selectedTextColor : widget.unselectedTextColor)
                : Colors.grey,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        
        // Séparateur
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            widget.separatorText,
            style: TextStyle(
              color: hasPeriod ? widget.selectedTextColor : Colors.grey,
              fontSize: 14,
            ),
          ),
        ),
        
        // Date de fin
        Text(
          endText,
          style: TextStyle(
            color: _endDate != null 
                ? (hasPeriod ? widget.selectedTextColor : widget.unselectedTextColor)
                : Colors.grey,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  // Layout pour l'affichage compact (optimisé pour mobile)
  Widget _buildCompactLayout(String startText, String endText) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.calendar_today,
          size: 16,
          color: hasPeriod ? widget.selectedTextColor : Colors.grey,
        ),
        const SizedBox(width: 4),
        
        Flexible(
          child: Text(
            "$startText ${widget.separatorText} $endText",
            style: TextStyle(
              color: hasPeriod ? widget.selectedTextColor : Colors.grey,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}