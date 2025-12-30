import 'dart:math' as math;

import 'package:flutter/material.dart';

class ModelCategorieProduit extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color unselectedColor;
  final Color selectedTextColor;
  final Color unselectedTextColor;
  final double height;
  final double borderRadius;
  final EdgeInsets padding;
  final double fontSize;
  final FontWeight fontWeight;

  const ModelCategorieProduit({
    Key? key,
    required this.label,
    required this.onTap,
    this.isSelected = false,
    this.selectedColor = const Color(0xFFFF6600), // Couleur orange comme dans l'image
    this.unselectedColor = Colors.white,
    this.selectedTextColor = Colors.white,
    this.unselectedTextColor = Colors.black87,
    this.height = 36,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.fontSize = 14,
    this.fontWeight = FontWeight.w500,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: isSelected ? selectedColor : unselectedColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: isSelected
               ? null
               : Border.all(color: Colors.grey.shade300),
          boxShadow: isSelected 
              ? [
                  BoxShadow(
                    color: selectedColor.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ] 
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? selectedTextColor : unselectedTextColor,
              fontSize: fontSize,
              fontWeight: fontWeight,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

// Widget qui affiche une liste de ModelLigneDeFiltre horizontale avec gestion adaptative
class ListeDesFiltres extends StatefulWidget {
  final List<String> options;
  final String? selectedOption;
  final Function(String) onOptionSelected;
  final double spacing;
  final double height;
  final ScrollPhysics? physics;
  final EdgeInsets padding;
  final bool showMoreButton; // Option pour afficher le bouton "Plus"

  const ListeDesFiltres ({
    Key? key,
    required this.options,
    required this.onOptionSelected,
    this.selectedOption,
    this.spacing = 8.0,
    this.height = 44.0,
    this.physics,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0),
    this.showMoreButton = true,
  }) : super(key: key);

  @override
  State<ListeDesFiltres> createState() => _ListeDesFiltresState();
}

class _ListeDesFiltresState extends State<ListeDesFiltres> {
  final ScrollController _scrollController = ScrollController();
  bool _showLeftArrow = false;
  bool _showRightArrow = false;

  @override
  void initState() {
    super.initState();
    // Ajout d'un écouteur pour détecter si le défilement est possible
    _scrollController.addListener(_updateArrows);
    
    // Permet d'actualiser les flèches après le rendu initial
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateArrows();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateArrows);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateArrows() {
    // Condition pour afficher les flèches uniquement si nécessaire
    if (!_scrollController.hasClients) return;
    
    setState(() {
      _showLeftArrow = _scrollController.position.pixels > 0;
      _showRightArrow = _scrollController.position.pixels < _scrollController.position.maxScrollExtent;
    });
  }

  void _scrollTo(bool left) {
    final currentPos = _scrollController.position.pixels;
    final screenWidth = MediaQuery.of(context).size.width * 0.6; // 60% de la largeur de l'écran
    
    // Calcul du nouvel offset selon la direction
    final newOffset = left 
        ? math.max(0, currentPos - screenWidth)
        : math.min(_scrollController.position.maxScrollExtent, currentPos + screenWidth);
    
    _scrollController.animateTo(
      newOffset.toDouble(),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _showAllCategories() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Toutes les catégories', 
          style: TextStyle(fontWeight: FontWeight.bold)),
        content: Container(
          width: double.maxFinite,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
            maxWidth: 400,
          ),
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 12,
              children: widget.options.map((option) {
                final isSelected = option == widget.selectedOption;
                return ModelCategorieProduit(
                  label: option,
                  isSelected: isSelected,
                  onTap: () {
                    widget.onOptionSelected(option);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
            
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Stack(
        children: [
          // Liste de catégories
          ListView.separated(
            controller: _scrollController,
            padding: EdgeInsets.only(
              left: widget.padding.left + (_showLeftArrow ? 32 : 0),
              right: widget.padding.right + (_showRightArrow ? 32 : 0) + (widget.showMoreButton ? 50 : 0),
            ),
            scrollDirection: Axis.horizontal,
            physics: widget.physics ?? const BouncingScrollPhysics(),
            itemCount: widget.options.length,
            separatorBuilder: (context, index) => SizedBox(width: widget.spacing),
            itemBuilder: (context, index) {
              final option = widget.options[index];
              final isSelected = option == widget.selectedOption;
              
              return ModelCategorieProduit(
                label: option,
                isSelected: isSelected,
                onTap: () => widget.onOptionSelected(option),
              );
            },
          ),
          
          // Flèche de défilement gauche
          if (_showLeftArrow)
            Positioned(
              left: 0,
              top: 0,
              bottom: 8,
              child: Container(
                decoration: BoxDecoration(
                  
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.white,
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
                width: 40,
                child: Center(
                  child: InkWell(
                    onTap: () => _scrollTo(true),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 2,
                            spreadRadius: 1,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.chevron_left,
                        size: 20,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          
          // Flèche de défilement droite
          if (_showRightArrow)
            Positioned(
              right: widget.showMoreButton ? 50 : 0,
              top: 0,
              bottom: 8,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
                      Colors.white,
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
                width: 40,
                child: Center(
                  child: InkWell(
                    onTap: () => _scrollTo(false),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 2,
                            spreadRadius: 1,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          
          // Bouton "Plus"
          if (widget.showMoreButton)
            Positioned(
              right: 0,
              top: 0,
              bottom: 8,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    stops: const [0.0, 0.7],
                    colors: [
                      Colors.white,
                      Colors.white.withOpacity(0.0),
                    ],
                  ),
                ),
                width: 50,
                child: Center(
                  child: InkWell(
                    onTap: _showAllCategories,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF6600).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFF6600),
                          width: 1,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.more_horiz,
                            size: 16,
                            color: Color(0xFFFF6600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}