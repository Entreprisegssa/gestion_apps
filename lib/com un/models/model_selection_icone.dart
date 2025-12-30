import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelSelectionIcone extends StatefulWidget {
  final IconData? selectedIcon;
  final Function(IconData icon) onIconSelected;
  final List<IconData> availableIcons;
  final String label;
  final double size;
  final int? maxLines;

  const ModelSelectionIcone({
    Key? key,
    this.selectedIcon,
    required this.onIconSelected,
    required this.availableIcons,
    this.label = 'Icône',
    this.size = 120,
    this.maxLines = 8,
  }) : super(key: key);

  @override
  State<ModelSelectionIcone> createState() => _ModelSelectionIconeState();
}

class _ModelSelectionIconeState extends State<ModelSelectionIcone> {
  IconData? _selectedIcon;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedIcon = widget.selectedIcon;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<IconData> _getFilteredIcons() {
    if (_searchQuery.isEmpty) {
      return widget.availableIcons;
    }
    
    // Pour l'instant, nous retournons toutes les icônes.
    // Vous pourriez implémenter un filtrage plus avancé plus tard
    return widget.availableIcons;
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Label au-dessus du carré
          Text(
            widget.label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.gris,
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Container carré contenant l'icône sélectionnée ou un placeholder
          GestureDetector(
            onTap: () {
              _showIconSelector(context);
            },
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _selectedIcon != null 
                      ? AppColors.vert 
                      : Colors.grey.shade300,
                  width: _selectedIcon != null ? 2 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icône ou placeholder
                  Container(
                    width: widget.size * 0.6,
                    height: widget.size * 0.6,
                    decoration: BoxDecoration(
                      color: _selectedIcon != null 
                          ? AppColors.vert.withOpacity(0.1) 
                          : Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: _selectedIcon != null
                          ? Icon(
                              _selectedIcon,
                              size: widget.size * 0.3,
                              color: AppColors.vert,
                            )
                          : Icon(
                              Icons.add,
                              size: widget.size * 0.3,
                              color: Colors.grey.shade400,
                            ),
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Texte sous l'icône
                  Text(
                    _selectedIcon != null ? 'Changer l\'icône' : 'Choisir une icône',
                    style: TextStyle(
                      fontSize: 12,
                      color: _selectedIcon != null ? AppColors.vert : Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showIconSelector(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text(
              'Sélectionner une icône',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
            ),
            content: Container(
              width: MediaQuery.of(context).size.width * 0.8,
              height: MediaQuery.of(context).size.height * 0.6,
              constraints: const BoxConstraints(
                maxWidth: 500,
                maxHeight: 600,
              ),
              child: Column(
                children: [
                  // Champ de recherche
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Rechercher une icône...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.vert, width: 2),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Grille d'icônes
                  Expanded(
                    child: GridView.builder(
                      padding:  EdgeInsets.all(8),
                      gridDelegate:  SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: widget.maxLines ?? 8,
                        childAspectRatio: 1,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: _getFilteredIcons().length,
                      itemBuilder: (context, index) {
                        final currentIcon = _getFilteredIcons()[index];
                        final isSelected = currentIcon == _selectedIcon;
                        
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedIcon = currentIcon;
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected 
                                  ? AppColors.vert.withOpacity(0.1) 
                                  : Colors.grey.shade100,
                              border: Border.all(
                                color: isSelected 
                                    ? AppColors.vert 
                                    : Colors.grey.shade300,
                                width: isSelected ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              currentIcon,
                              color: isSelected ? AppColors.vert : AppColors.gris,
                              size: 22,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              // Bouton Annuler
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  backgroundColor: Colors.grey.shade200,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'ANNULER',
                  style: TextStyle(
                    color: AppColors.gris,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              
              const SizedBox(width: 8),
              
              // Bouton Sélectionner
              ElevatedButton(
                onPressed: () {
                  if (_selectedIcon != null) {
                    widget.onIconSelected(_selectedIcon!);
                    this.setState(() {
                      this._selectedIcon = _selectedIcon;
                    });
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.vert,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'SÉLECTIONNER',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}