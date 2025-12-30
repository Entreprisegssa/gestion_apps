import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ChampsOnSelect extends StatelessWidget {
  final List<CategorieProduit> categories;
  final CategorieProduit? selectedCategory;
  final Function(CategorieProduit) onCategorySelected;
  final VoidCallback onAddNewCategory;
  final TextEditingController? searchController;
  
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

  const ChampsOnSelect({
    Key? key,
    required this.categories,
    required this.onCategorySelected,
    required this.onAddNewCategory,
    this.selectedCategory,
    this.searchController,
    this.hint = 'Sélectionner la catégorie',
    this.fillColor = Colors.white,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.borderWidth = 1.0,
    this.borderColor = const Color(0xFFEEEEEE),
    this.focusedBorderColor,
    this.prefixIcon = Icons.category,
    this.prefixIconColor,
    this.suffixIcon = Icons.add_circle_outline,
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
        _showCategorySelectionDialog(context);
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
            suffixIcon: IconButton(
              icon: Icon(
                suffixIcon,
                color: suffixIconColor ?? Colors.deepOrange,
                size: suffixIconSize,
              ),
              onPressed: onAddNewCategory,
            ),
          ),
          child: Text(
            selectedCategory?.nomCategorie ?? hint,
            style: selectedCategory != null
                ? TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontWeight: FontWeight.normal,
                  )
                : hintStyle ?? defaultHintStyle,
          ),
        ),
      ),
    );
  }

  // Affiche la boîte de dialogue de sélection de catégorie
Future<void> _showCategorySelectionDialog(BuildContext context) async {
  // Controller pour la recherche
  final TextEditingController searchController = this.searchController ?? TextEditingController();
  String searchQuery = '';
  
  await showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        // Filtrer les catégories en fonction de la recherche
        List<CategorieProduit> filteredCategories = categories;
        if (searchQuery.isNotEmpty) {
          filteredCategories = categories.where((cat) => 
            cat.nomCategorie.toLowerCase().contains(searchQuery.toLowerCase())
          ).toList();
        }
        
        return AlertDialog(
          backgroundColor: AppColors.blanc,
          title: const Text(
            'Sélectionner une catégorie',
            style: TextStyle(fontWeight: FontWeight.bold),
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
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Rechercher une catégorie',
                    prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: BorderSide(
                        color: const Color(0xFFEEEEEE),
                        width: 1.0,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16.0, 
                      vertical: 14.0
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: BorderSide(
                        color: Colors.deepOrange,
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                ),
                SizedBox(height: 16),
                
                // Message quand aucun résultat
                if (filteredCategories.isEmpty && searchQuery.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Aucune catégorie trouvée',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                
                // Liste des catégories
                Expanded(
                  child: ListView.builder(
                    
                    shrinkWrap: true,
                    itemCount: filteredCategories.length,
                    itemBuilder: (context, index) {
                      final category = filteredCategories[index];
                      final isSelected = selectedCategory?.idCategorie == category.idCategorie;
                      
                      return Card(
                        
                        elevation: 0,
                        margin: const EdgeInsets.symmetric(vertical: 4.0),
                        color: isSelected ? Colors.orange.withOpacity(0.1) : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                          side: BorderSide(
                            color: isSelected ? Colors.deepOrange : Colors.transparent,
                            width: 1.0,
                          ),
                        ),
                        child: ListTile(
                          title: Text(
                            category.nomCategorie,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          trailing: isSelected 
                              ? Icon(Icons.check_circle, color: Colors.deepOrange) 
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 8.0
                          ),
                          onTap: () {
                            onCategorySelected(category);
                            Navigator.of(context).pop();
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32.0, 
                    vertical: 12.0
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                child: const Text(
                  'Fermer',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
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
    ),
  );
}
}