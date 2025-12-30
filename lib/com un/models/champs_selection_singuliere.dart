import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ChampsSelectionSinguliere extends StatelessWidget {
  final List<String> availableUnits;
  final String? selectedUnit;
  final Function(String?) onUnitSelected;
  final VoidCallback onAddNewUnit;

  // Nouveau paramètre pour afficher/masquer le suffixe
  final bool showSuffixIcon;

  // Style similaire à ModelChampsAvecSuffixe
  final String hint;
  final Color fillColor;
  final BorderRadius borderRadius;
  final double borderWidth;
  final Color borderColor;
  final Color? focusedBorderColor;
  final IconData prefixIcon;
  final Color? prefixIconColor;
  final IconData suffixIcon;
  final Color? suffixIconColor;
  final double? prefixIconSize;
  final double? suffixIconSize;
  final TextStyle? hintStyle;
  final bool readOnly;
  final EdgeInsetsGeometry contentPadding;

  const ChampsSelectionSinguliere({
    Key? key,
    required this.availableUnits,
    required this.selectedUnit,
    required this.onUnitSelected,
    required this.onAddNewUnit,
    this.showSuffixIcon = true, // Par défaut, le suffixe est visible
    this.hint = 'Sélectionner une unité',
    this.fillColor = Colors.white,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.borderWidth = 1.0,
    this.borderColor = const Color(0xFFEEEEEE),
    this.focusedBorderColor,
    this.prefixIcon = Icons.straighten,
    this.prefixIconColor,
    this.suffixIcon = Icons.add,
    this.suffixIconColor = Colors.deepOrange,
    this.prefixIconSize = 20,
    this.suffixIconSize = 20,
    this.hintStyle,
    this.readOnly = true,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final defaultHintStyle = TextStyle(
      fontSize: 16,
      color: Colors.black38,
      fontWeight: FontWeight.normal,
    );

    final defaultIconColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white70
        : Colors.black54;

    return GestureDetector(
      onTap: () {
        _showUnitSelectionDialog(context);
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(color: borderColor, width: borderWidth),
          color: fillColor,
        ),
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: fillColor,
            contentPadding: contentPadding,
            border: InputBorder.none,
            isDense: true,
            prefixIcon: Icon(
              prefixIcon,
              color: prefixIconColor ?? defaultIconColor,
              size: prefixIconSize,
            ),
            // Affichage conditionnel du suffixe
            suffixIcon: showSuffixIcon 
              ? IconButton(
                  icon: Icon(
                    suffixIcon,
                    color: suffixIconColor ?? AppColors.orange,
                    size: suffixIconSize,
                  ),
                  onPressed: onAddNewUnit,
                )
              : null,
          ),
          child: Text(
            selectedUnit != null ? selectedUnit! : hint,
            style: selectedUnit != null
                ? TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontWeight: FontWeight.normal,
                  )
                : hintStyle ?? defaultHintStyle,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );

  }

  // Méthode interne pour afficher la boîte de dialogue de sélection d'unité
  Future<void> _showUnitSelectionDialog(BuildContext context) async {
    String? tempSelectedUnit = selectedUnit;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: AppColors.blanc,
            title: const Text('Sélectionner une unité',
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: Container(
              width: MediaQuery.of(context).size.width * 0.9,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
                maxWidth: 500,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: availableUnits.length,
                itemBuilder: (context, index) {
                  final unit = availableUnits[index];
                  final isSelected = tempSelectedUnit == unit;

                  return RadioListTile<String>(
                    title: Text(unit),
                    value: unit,
                    groupValue: tempSelectedUnit,
                    activeColor: Colors.deepOrange,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 8.0),
                    dense: true,
                    onChanged: (selectedValue) {
                      setState(() {
                        tempSelectedUnit = selectedValue;
                      });
                    },
                  );
                },
              ),
            ),
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 10.0),
                      backgroundColor: Colors.black,
                    ),
                    child: const Text(
                      'Annuler',
                      style: TextStyle(color: AppColors.blanc),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      onUnitSelected(tempSelectedUnit);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 10.0),
                    ),
                    child: const Text('Confirmer',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          );
        },
      ),
    );
  }
}