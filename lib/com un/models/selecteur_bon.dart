import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SelecteurBonStock extends StatefulWidget {
  final List<EntreeEnStock> bons;
  final EntreeEnStock? selectedBon;
  final Function(EntreeEnStock) onBonSelected;
  final TextEditingController? searchController;

  // Style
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

  const SelecteurBonStock({
    Key? key,
    required this.bons,
    required this.onBonSelected,
    this.selectedBon,
    this.searchController,
    this.hint = 'Sélectionner un bon d\'entrée',
    this.fillColor = Colors.white,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.borderWidth = 1.0,
    this.borderColor = const Color(0xFFEEEEEE),
    this.focusedBorderColor,
    this.prefixIcon = Icons.receipt_long,
    this.prefixIconColor,
    this.suffixIcon = Icons.arrow_drop_down_circle,
    this.suffixIconColor = Colors.deepOrange,
    this.prefixIconSize = 20,
    this.suffixIconSize = 20,
    this.hintStyle,
    this.readOnly = true,
    this.contentPadding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  }) : super(key: key);

  @override
  State<SelecteurBonStock> createState() => _SelecteurBonStockState();
}

class _SelecteurBonStockState extends State<SelecteurBonStock> {
  final TextEditingController _searchController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    if (widget.searchController != null) {
      _searchController.text = widget.searchController!.text;
    }
  }

  @override
  void dispose() {
    if (widget.searchController == null) {
      _searchController.dispose();
    }
    super.dispose();
  }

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
        _showBonSelectionDialog(context);
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          border:
              Border.all(color: widget.borderColor, width: widget.borderWidth),
          color: widget.fillColor,
        ),
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: widget.fillColor,
            contentPadding: widget.contentPadding,
            border: InputBorder.none,
            isDense: true,
            prefixIcon: Icon(
              widget.prefixIcon,
              color: widget.prefixIconColor ?? defaultIconColor,
              size: widget.prefixIconSize,
            ),
            suffixIcon: Icon(
              widget.suffixIcon,
              color: widget.suffixIconColor ?? Colors.deepOrange,
              size: widget.suffixIconSize,
            ),
          ),
          child: Text(
            widget.selectedBon != null
                ? 'Bon N° ${widget.selectedBon!.numBon}'
                : widget.hint,
            style: widget.selectedBon != null
                ? TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    fontWeight: FontWeight.normal,
                  )
                : widget.hintStyle ?? defaultHintStyle,
          ),
        ),
      ),
    );
  }

  // Affiche la boîte de dialogue de sélection de bon
  Future<void> _showBonSelectionDialog(BuildContext context) async {
    String searchQuery = '';

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          // Filtrer les bons en fonction de la recherche et des dates
          List<EntreeEnStock> filteredBons =
              _filtrerBons(widget.bons, searchQuery, _startDate, _endDate);

          return AlertDialog(
            backgroundColor: AppColors.blanc,
            title: const Text(
              'Sélectionner un bon d\'entrée',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Container(
              width: MediaQuery.of(context).size.width * 0.9,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
                maxWidth: 600,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Champ de recherche
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Rechercher par numéro ou fournisseur',
                      prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: BorderSide(
                          color: const Color(0xFFEEEEEE),
                          width: 1.0,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 14.0),
                      filled: true,
                      fillColor: Colors.grey[50],
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: BorderSide(
                          color: AppColors.orange,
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
                  const SizedBox(height: 16),

                  // Sélecteur de période
                  Row(
                    children: [
                      Expanded(
                        child: _buildDateSelector(
                          context,
                          "Date début",
                          _startDate,
                          (date) {
                            setState(() {
                              _startDate = date;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildDateSelector(
                          context,
                          "Date fin",
                          _endDate,
                          (date) {
                            setState(() {
                              _endDate = date;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_startDate != null || _endDate != null)
                        IconButton(
                          icon: const Icon(Icons.clear),
                          color: Colors.grey[600],
                          onPressed: () {
                            setState(() {
                              _startDate = null;
                              _endDate = null;
                            });
                          },
                          tooltip: 'Effacer les dates',
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Message quand aucun résultat
                  if (filteredBons.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'Aucun bon trouvé',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),

                  // Liste des bons
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: filteredBons.length,
                      itemBuilder: (context, index) {
                        final bon = filteredBons[index];
                        final isSelected = widget.selectedBon?.id == bon.id;

                        // Formater la date
                        final dateLivraison = bon.dateLivraison is Timestamp
                            ? DateFormat('dd/MM/yyyy').format(
                                (bon.dateLivraison as Timestamp).toDate())
                            : 'Date inconnue';

                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.symmetric(vertical: 4.0),
                          color: isSelected
                              ? AppColors.orange.withOpacity(0.1)
                              : null,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.orange
                                  : Colors.transparent,
                              width: 1.0,
                            ),
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.receipt_long,
                              color: isSelected
                                  ? AppColors.orange
                                  : Colors.grey[600],
                            ),
                            title: Text(
                              'Bon N° ${bon.numBon}',
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              'Fournisseur: ${bon.fournisseur}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[700],
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    dateLivraison,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: Icon(
                                      Icons.check_circle,
                                      color: AppColors.orange,
                                    ),
                                  ),
                              ],
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 8.0),
                            onTap: () {
                              widget.onBonSelected(bon);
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
                    backgroundColor: AppColors.orange,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32.0, vertical: 12.0),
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
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          );
        },
      ),
    );
  }

  // Widget pour sélectionner une date
  Widget _buildDateSelector(BuildContext context, String labelText,
      DateTime? selectedDate, Function(DateTime) onDateSelected) {
    return InkWell(
      onTap: () async {
        final DateTime? pickedDate = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2101),
          builder: (BuildContext context, Widget? child) {
            return Theme(
              data: ThemeData.light().copyWith(
                colorScheme: ColorScheme.light(primary: AppColors.orange),
                buttonTheme: const ButtonThemeData(
                  textTheme: ButtonTextTheme.primary,
                ),
              ),
              child: child!,
            );
          },
        );

        if (pickedDate != null) {
          onDateSelected(pickedDate);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selectedDate != null
              ? AppColors.orange.withOpacity(0.1)
              : Colors.grey[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selectedDate != null
                ? AppColors.orange
                : const Color(0xFFEEEEEE),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              size: 16,
              color: selectedDate != null ? AppColors.orange : Colors.grey[600],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                selectedDate != null
                    ? DateFormat('dd/MM/yyyy').format(selectedDate)
                    : labelText,
                style: TextStyle(
                  color:
                      selectedDate != null ? Colors.black87 : Colors.grey[600],
                  fontSize: 14,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Filtrer les bons par texte et période
  List<EntreeEnStock> _filtrerBons(List<EntreeEnStock> bons, String query,
      DateTime? startDate, DateTime? endDate) {
    final queryLower = query.toLowerCase();

    return bons.where((bon) {
      // Filtre par texte
      final matchNumBon = bon.numBon.toLowerCase().contains(queryLower);
      final matchFournisseur =
          bon.fournisseur.toLowerCase().contains(queryLower);
      final matchTexte = matchNumBon || matchFournisseur || queryLower.isEmpty;

      // Filtre par date
      bool matchDate = true;
      if (startDate != null || endDate != null) {
        final bonDate = bon.dateLivraison is Timestamp
            ? (bon.dateLivraison as Timestamp).toDate()
            : null;

        if (bonDate != null) {
          if (startDate != null && endDate != null) {
            // Les deux dates sont définies
            matchDate =
                bonDate.isAfter(startDate.subtract(const Duration(days: 1))) &&
                    bonDate.isBefore(endDate.add(const Duration(days: 1)));
          } else if (startDate != null) {
            // Seulement la date de début est définie
            matchDate =
                bonDate.isAfter(startDate.subtract(const Duration(days: 1)));
          } else if (endDate != null) {
            // Seulement la date de fin est définie
            matchDate = bonDate.isBefore(endDate.add(const Duration(days: 1)));
          }
        }
      }

      return matchTexte && matchDate;
    }).toList();
  }
}
