import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ChampsSelectionAvecRecherche extends StatelessWidget {
  final List<String> availableOptions;
  final String? selectedOption;
  final Function(String?) onOptionSelected;
  final VoidCallback? onAddNewOption;

  // Nouveau paramètre pour afficher/masquer le suffixe
  final bool showSuffixIcon;

  // Style similaire à ModelChampsAvecSuffixe
  final String hint;
  final String searchHint;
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
  final String dialogTitle;

  const ChampsSelectionAvecRecherche({
    Key? key,
    required this.availableOptions,
    required this.selectedOption,
    required this.onOptionSelected,
    this.onAddNewOption,
    this.showSuffixIcon = true, // Par défaut, le suffixe est visible
    this.hint = 'Sélectionner une option',
    this.searchHint = 'Rechercher...',
    this.dialogTitle = 'Sélectionner une option',
    this.fillColor = Colors.white,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.borderWidth = 1.0,
    this.borderColor = const Color(0xFFEEEEEE),
    this.focusedBorderColor,
    this.prefixIcon = Icons.list,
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
        _showSelectionDialog(context);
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
            suffixIcon: showSuffixIcon && onAddNewOption != null
              ? IconButton(
                  icon: Icon(
                    suffixIcon,
                    color: suffixIconColor ?? AppColors.orange,
                    size: suffixIconSize,
                  ),
                  onPressed: onAddNewOption,
                )
              : null,
          ),
          child: Text(
            selectedOption != null ? selectedOption! : hint,
            style: selectedOption != null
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

  // Méthode pour afficher la boîte de dialogue de sélection avec recherche
  Future<void> _showSelectionDialog(BuildContext context) async {
    String? tempSelectedOption = selectedOption;
    
    return showDialog(
      context: context,
      builder: (context) {
        // Contrôleur pour le champ de recherche
        final TextEditingController searchController = TextEditingController();
        
        // Liste filtrée des options
        List<String> filteredOptions = List.from(availableOptions);
        
        return StatefulBuilder(
          builder: (context, setState) {
            // Fonction pour filtrer les options
            void filterOptions(String query) {
              setState(() {
                if (query.isEmpty) {
                  filteredOptions = List.from(availableOptions);
                } else {
                  filteredOptions = availableOptions
                      .where((option) => option.toLowerCase().contains(query.toLowerCase()))
                      .toList();
                }
              });
            }
            
            return AlertDialog(
              backgroundColor: AppColors.blanc,
              title: Text(
                dialogTitle,
                style: const TextStyle(fontWeight: FontWeight.bold)
              ),
              content: Container(
                width: MediaQuery.of(context).size.width * 0.9,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.7,
                  maxWidth: 500,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Champ de recherche
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: TextField(
                        controller: searchController,
                        decoration: InputDecoration(
                          hintText: searchHint,
                          border: InputBorder.none,
                          prefixIcon: const Icon(Icons.search, size: 20),
                          suffixIcon: searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 20),
                                  onPressed: () {
                                    searchController.clear();
                                    filterOptions('');
                                  },
                                )
                              : null,
                        ),
                        onChanged: filterOptions,
                      ),
                    ),
                    
                    // Liste des options filtrées
                    Flexible(
                      child: filteredOptions.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'Aucun résultat trouvé',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filteredOptions.length,
                              itemBuilder: (context, index) {
                                final option = filteredOptions[index];
                                final isSelected = tempSelectedOption == option;
                                
                                return RadioListTile<String>(
                                  title: Text(option),
                                  value: option,
                                  groupValue: tempSelectedOption,
                                  activeColor: Colors.deepOrange,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16.0, vertical: 8.0),
                                  dense: true,
                                  onChanged: (selectedValue) {
                                    setState(() {
                                      tempSelectedOption = selectedValue;
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                  ],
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
                        onOptionSelected(tempSelectedOption);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 10.0),
                      ),
                      child: const Text(
                        'Confirmer',
                        style: TextStyle(color: Colors.white)
                      ),
                    ),
                  ],
                ),
              ],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20.0, 
                vertical: 24.0
              ),
            );
          },
        );
      },
    ).then((_) {
      // Nettoyer les ressources après la fermeture du dialogue
    });
  }
}