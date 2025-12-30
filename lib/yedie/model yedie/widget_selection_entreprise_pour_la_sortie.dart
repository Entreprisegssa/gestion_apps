import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:gestion_apps/yedie/firebasedata%20yedie/class_entreprise.dart';

/// Widget élégant pour la sélection d'entreprise lors des sorties
class WidgetSelectionEntrepriseSortie extends StatefulWidget {
  final List<EntrepriseYedie> entreprises;
  final String? selectedEntrepriseId;
  final Function(EntrepriseYedie) onEntrepriseSelected;
  final Color primaryColor;
  final Color backgroundColor;
  final double borderRadius;
  final EdgeInsets padding;
  final bool enableSearch;
  final String searchHint;
  final String emptyMessage;
  final bool showOnlyWithStock;
  final bool showProductCount;
  final bool showContractStatus;
  final bool isLoading;

  const WidgetSelectionEntrepriseSortie({
    Key? key,
    required this.entreprises,
    this.selectedEntrepriseId,
    required this.onEntrepriseSelected,
    this.primaryColor = const Color(0xFF2E7D32),
    this.backgroundColor = Colors.white,
    this.borderRadius = 12.0,
    this.padding = const EdgeInsets.only(top: 0, left: 16, right: 16, bottom: 16),
    this.enableSearch = true,
    this.searchHint = 'Rechercher une entreprise...',
    this.emptyMessage = 'Aucune entreprise trouvée',
    this.showOnlyWithStock = true,
    this.showProductCount = true,
    this.showContractStatus = true,
    this.isLoading = false,
  }) : super(key: key);

  @override
  State<WidgetSelectionEntrepriseSortie> createState() =>
      _WidgetSelectionEntrepriseSortieState();
}

class _WidgetSelectionEntrepriseSortieState
    extends State<WidgetSelectionEntrepriseSortie>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  List<EntrepriseYedie> _filteredEntreprises = [];
  EntrepriseYedie? _selectedEntreprise;
  bool _isExpanded = false;
  late AnimationController _animationController;
  late Animation<double> _rotationAnimation;
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _filteredEntreprises = widget.entreprises;
    _setupAnimations();
    _findSelectedEntreprise();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _rotationAnimation = Tween<double>(begin: 0, end: 0.5).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  void _findSelectedEntreprise() {
    if (widget.selectedEntrepriseId != null) {
      try {
        _selectedEntreprise = widget.entreprises.firstWhere(
          (e) => e.idEntreprise == widget.selectedEntrepriseId,
        );
      } catch (e) {
        _selectedEntreprise = null;
      }
    }
  }

  @override
  void didUpdateWidget(WidgetSelectionEntrepriseSortie oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entreprises != widget.entreprises) {
      _filteredEntreprises = widget.entreprises;
      _findSelectedEntreprise();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  void _filterEntreprises(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredEntreprises = widget.entreprises;
      } else {
        _filteredEntreprises = widget.entreprises.where((entreprise) {
          return entreprise.nomEntreprise
                  .toLowerCase()
                  .contains(query.toLowerCase()) ||
              (entreprise.secteurActivite
                      ?.toLowerCase()
                      .contains(query.toLowerCase()) ??
                  false) ||
              (entreprise.ville?.toLowerCase().contains(query.toLowerCase()) ??
                  false);
        }).toList();
      }
    });
  }

  void _toggleExpansion() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  void _selectEntreprise(EntrepriseYedie entreprise) {
    setState(() {
      _selectedEntreprise = entreprise;
      _isExpanded = false;
      _animationController.reverse();
      _searchController.clear();
      _filteredEntreprises = widget.entreprises;
    });
    widget.onEntrepriseSelected(entreprise);
  }

  Widget _buildShimmerLoading() {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.0, -0.3),
              end: Alignment(1.0, 0.3),
              colors: [
                Colors.grey.shade300,
                Colors.grey.shade100,
                Colors.grey.shade300,
              ],
              stops: [
                _shimmerController.value - 0.3,
                _shimmerController.value,
                _shimmerController.value + 0.3,
              ],
            ),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
          child: Column(
            children: [
              _buildShimmerItem(),
              const SizedBox(height: 8),
              _buildShimmerItem(),
              const SizedBox(height: 8),
              _buildShimmerItem(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShimmerItem() {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildSelectedEntrepriseCard() {
    if (_selectedEntreprise == null) {
      return Container(
        padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 16),
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: Colors.grey.shade300,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.business_outlined,
                color: Colors.grey.shade500,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sélectionner une entreprise',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choisissez l\'entreprise pour laquelle effectuer la sortie',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedRotation(
              turns: _rotationAnimation.value,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                Icons.keyboard_arrow_down,
                color: widget.primaryColor,
                size: 28,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.primaryColor,
            widget.primaryColor.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        boxShadow: [
          BoxShadow(
            color: widget.primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: _selectedEntreprise!.logoUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      _selectedEntreprise!.logoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.business,
                          color: Colors.white,
                          size: 30,
                        );
                      },
                    ),
                  )
                : Icon(
                    Icons.business,
                    color: Colors.white,
                    size: 30,
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedEntreprise!.nomEntreprise,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (_selectedEntreprise!.secteurActivite != null)
                  Text(
                    _selectedEntreprise!.secteurActivite!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (widget.showProductCount)
                      _buildInfoChip(
                        icon: Icons.inventory_2_outlined,
                        label:
                            '${_selectedEntreprise!.nombreProduits} produits',
                      ),
                    const SizedBox(width: 8),
                    if (widget.showContractStatus)
                      _buildInfoChip(
                        icon: _selectedEntreprise!.contratActif
                            ? Icons.check_circle_outline
                            : Icons.warning_outlined,
                        label: _selectedEntreprise!.statutContratFormatte,
                        color: _selectedEntreprise!.contratActif
                            ? Colors.green.shade400
                            : Colors.orange.shade400,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: AnimatedRotation(
              turns: _rotationAnimation.value,
              duration: const Duration(milliseconds: 300),
              child: const Icon(
                Icons.keyboard_arrow_down,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (color ?? Colors.white).withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (color ?? Colors.white).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    if (!widget.enableSearch) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: _searchController,
        onChanged: _filterEntreprises,
        decoration: InputDecoration(
          hintText: widget.searchHint,
          prefixIcon: Icon(
            Icons.search,
            color: widget.primaryColor,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.clear,
                    color: Colors.grey.shade500,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    _filterEntreprises('');
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: widget.primaryColor, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildEntreprisesList() {
    if (_filteredEntreprises.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(
              Icons.search_off_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              widget.emptyMessage,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Essayez de modifier vos critères de recherche',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _filteredEntreprises.length,
      itemBuilder: (context, index) {
        final entreprise = _filteredEntreprises[index];
        final isSelected =
            entreprise.idEntreprise == _selectedEntreprise?.idEntreprise;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _selectEntreprise(entreprise),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? widget.primaryColor.withOpacity(0.1)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        isSelected ? widget.primaryColor : Colors.grey.shade200,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? widget.primaryColor.withOpacity(0.1)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? widget.primaryColor.withOpacity(0.3)
                              : Colors.grey.shade200,
                        ),
                      ),
                      child: entreprise.logoUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                entreprise.logoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.business,
                                    color: isSelected
                                        ? widget.primaryColor
                                        : Colors.grey.shade500,
                                    size: 24,
                                  );
                                },
                              ),
                            )
                          : Icon(
                              Icons.business,
                              color: isSelected
                                  ? widget.primaryColor
                                  : Colors.grey.shade500,
                              size: 24,
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entreprise.nomEntreprise,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? widget.primaryColor
                                  : Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          if (entreprise.secteurActivite != null)
                            Text(
                              entreprise.secteurActivite!,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (widget.showProductCount)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: widget.primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.inventory_2_outlined,
                                        size: 12,
                                        color: widget.primaryColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${entreprise.nombreProduits}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: widget.primaryColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (widget.showProductCount &&
                                  widget.showContractStatus)
                                const SizedBox(width: 8),
                              if (widget.showContractStatus)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: entreprise.contratActif
                                        ? Colors.green.withOpacity(0.1)
                                        : Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        entreprise.contratActif
                                            ? Icons.check_circle
                                            : Icons.warning,
                                        size: 12,
                                        color: entreprise.contratActif
                                            ? Colors.green.shade600
                                            : Colors.orange.shade600,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        entreprise.statutContratFormatte,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: entreprise.contratActif
                                              ? Colors.green.shade600
                                              : Colors.orange.shade600,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: widget.primaryColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
         

          const SizedBox(height: 20),

          // Card de sélection principale
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              onTap: widget.isLoading ? null : _toggleExpansion,
              child: widget.isLoading
                  ? _buildShimmerLoading()
                  : _buildSelectedEntrepriseCard(),
            ),
          ),

          // Liste expansible
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: _isExpanded && !widget.isLoading
                ? Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(widget.borderRadius),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSearchBar(),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 400),
                          child: SingleChildScrollView(
                            child: _buildEntreprisesList(),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
