import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ModelSelecteurDateSimple extends StatelessWidget {
  final DateTime? selectedDate;
  final Function(DateTime) onDateSelected;
  final Color selectedColor;
  final Color unselectedColor;
  final Color selectedTextColor;
  final Color unselectedTextColor;
  final double height;
  final double borderRadius;
  final EdgeInsets padding;
  final String dateFormat;
  final String hintText;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const ModelSelecteurDateSimple({
    Key? key,
    required this.onDateSelected,
    this.selectedDate,
    this.selectedColor = const Color(0xFFFF6600),
    this.unselectedColor = Colors.white,
    this.selectedTextColor = Colors.white,
    this.unselectedTextColor = Colors.black87,
    this.height = 36,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.dateFormat = 'dd/MM/yyyy',
    this.hintText = 'Sélectionner une date',
    this.firstDate,
    this.lastDate,
  }) : super(key: key);

  Future<void> _selectDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime initialDate = selectedDate ?? now;
    final DateTime minDate = firstDate ?? DateTime(now.year - 10);
    final DateTime maxDate = lastDate ?? DateTime(now.year + 10);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: minDate,
      lastDate: maxDate,
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: selectedColor,
            colorScheme: ColorScheme.light(primary: selectedColor),
            buttonTheme: const ButtonThemeData(
              textTheme: ButtonTextTheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != selectedDate) {
      onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String displayText = selectedDate != null 
        ? DateFormat(dateFormat).format(selectedDate!)
        : hintText;
    
    final bool hasDate = selectedDate != null;

    return GestureDetector(
      onTap: () => _selectDate(context),
      child: Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: hasDate ? selectedColor : unselectedColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: hasDate
               ? null
               : Border.all(color: Colors.grey.shade300),
          boxShadow: hasDate 
              ? [
                  BoxShadow(
                    color: selectedColor.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ] 
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: hasDate ? selectedTextColor : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(
              displayText,
              style: TextStyle(
                color: hasDate ? selectedTextColor : unselectedTextColor,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}