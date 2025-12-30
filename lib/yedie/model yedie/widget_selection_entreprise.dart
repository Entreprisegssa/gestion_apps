import 'package:flutter/material.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_entreprise.dart';

class WidgetSelectionEntreprise extends StatefulWidget {
  final List<EntrepriseYedie> entreprises;
  final String? selectedEntrepriseId;
  final Function(EntrepriseYedie) onEntrepriseSelected;
  final Color primaryColor;
  final Color backgroundColor;
  final double borderRadius;
  final EdgeInsets padding;
  final int initialVisibleCount;
  final bool enableSearch;
  final String searchHint;
  final String emptyMessage;
  final double itemHeight;
  final bool showCountryFlag;
  final bool showExpandButton;
  final bool showOnlyActive;
  final bool showContractStatus;
  final bool showProductCount;
  const WidgetSelectionEntreprise(
      {super.key,
      required this.entreprises,
      this.selectedEntrepriseId,
      required this.onEntrepriseSelected,
      required this.primaryColor,
      required this.backgroundColor,
      required this.borderRadius,
      required this.padding,
      required this.initialVisibleCount,
      required this.enableSearch,
      required this.searchHint,
      required this.emptyMessage,
      required this.itemHeight,
      required this.showCountryFlag,
      required this.showExpandButton,
      required this.showOnlyActive,
      required this.showContractStatus,
      required this.showProductCount});

  @override
  State<WidgetSelectionEntreprise> createState() =>
      _WidgetSelectionEntrepriseState();
}

class _WidgetSelectionEntrepriseState extends State<WidgetSelectionEntreprise>
    with TickerProviderStateMixin {
  late AnimationController _expansionController;
  late Animation<double> _expansionAnimation;
  late AnimationController _searchController;
  late Animation<double> _searchAnimation;

  final TextEditingController _searchTextController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isExpanded = false;
  bool _showSearch = false;
  List<EntrepriseYedie> _filteredEntreprises = [];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeEntreprises();
    _searchTextController.addListener(_onSearchChanged);
  }

  void _initializeAnimations() {
    _expansionController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _expansionAnimation = CurvedAnimation(
      parent: _expansionController,
      curve: Curves.easeInOutCubic,
    );

    _searchController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _searchAnimation = CurvedAnimation(
      parent: _searchController,
      curve: Curves.easeInOut,
    );
  }

  void _initializeEntreprises() {
    _filteredEntreprises = widget.showOnlyActive
        ? widget.entreprises.where((e) => e.isActif).toList()
        : List.from(widget.entreprises);
  }

  @override
  void dispose() {
    _expansionController.dispose();
    _searchController.dispose();
    _searchTextController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      final query = _searchTextController.text.toLowerCase();
      if (query.isEmpty) {
        _initializeEntreprises();
      } else {
        _filteredEntreprises = (widget.showOnlyActive
                ? widget.entreprises.where((e) => e.isActif)
                : widget.entreprises)
            .where((entreprise) =>
                entreprise.nomEntreprise.toLowerCase().contains(query) ||
                (entreprise.secteurActivite?.toLowerCase().contains(query) ??
                    false) ||
                (entreprise.ville?.toLowerCase().contains(query) ?? false) ||
                (entreprise.pays?.toLowerCase().contains(query) ?? false))
            .toList();
      }
    });
  }

  void _toggleExpansion() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _expansionController.forward();
      } else {
        _expansionController.reverse();
        _toggleSearch(false);
      }
    });
  }

  void _toggleSearch([bool? forceValue]) {
    setState(() {
      _showSearch = forceValue ?? !_showSearch;
      if (_showSearch) {
        _searchController.forward();
      } else {
        _searchController.reverse();
        _searchTextController.clear();
      }
    });
  }

  bool _isResponsiveDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width > 768;
  }

  int get _visibleCount {
    if (_isExpanded) {
      return _filteredEntreprises.length;
    }
    return widget.initialVisibleCount.clamp(0, _filteredEntreprises.length);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = _isResponsiveDesktop(context);
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            spreadRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec titre et actions
            _buildHeader(context, isDesktop),

            // Barre de recherche (animée)
            if (widget.enableSearch)
              AnimatedBuilder(
                animation: _searchAnimation,
                builder: (context, child) {
                  return SizeTransition(
                    sizeFactor: _searchAnimation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.05),
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.grey.withOpacity(0.1),
                            width: 1,
                          ),
                        ),
                      ),
                      child: TextField(
                        controller: _searchTextController,
                        decoration: InputDecoration(
                          hintText: widget.searchHint,
                          prefixIcon: Icon(
                            Icons.search,
                            color: widget.primaryColor,
                            size: 20,
                          ),
                          suffixIcon: _searchTextController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.clear,
                                    color: Colors.grey[600],
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    _searchTextController.clear();
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          hintStyle: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                        ),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  );
                },
              ),

            // Liste des entreprises
            AnimatedBuilder(
              animation: _expansionAnimation,
              builder: (context, child) {
                return Container(
                  height: _calculateListHeight(isDesktop),
                  child: _buildEntreprisesList(isDesktop, screenWidth),
                );
              },
            ),

            // Footer avec bouton "Voir plus/moins" et statistiques
            if (widget.showExpandButton &&
                _filteredEntreprises.length > widget.initialVisibleCount)
              _buildFooter(context, isDesktop),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDesktop) {
    return Container(
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.primaryColor.withOpacity(0.05),
        border: Border(
          bottom: BorderSide(
            color: widget.primaryColor.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Icône et titre
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.business_outlined,
              color: widget.primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sélectionner une entreprise',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.grey[800],
                  ),
                ),
                if (_filteredEntreprises.isNotEmpty)
                  Text(
                    '${_filteredEntreprises.length} entreprise${_filteredEntreprises.length > 1 ? 's' : ''} disponible${_filteredEntreprises.length > 1 ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
              ],
            ),
          ),

          // Actions
          Row(
            children: [
              // Bouton de recherche
              if (widget.enableSearch)
                IconButton(
                  icon: Icon(
                    _showSearch ? Icons.search_off : Icons.search,
                    color: widget.primaryColor,
                    size: 20,
                  ),
                  onPressed: () => _toggleSearch(),
                  tooltip: _showSearch ? 'Masquer la recherche' : 'Rechercher',
                ),

              // Sélection actuelle
              if (widget.selectedEntrepriseId != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: widget.primaryColor,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Sélectionnée',
                        style: TextStyle(
                          color: widget.primaryColor,
                          fontSize: 11,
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
    );
  }

  double _calculateListHeight(bool isDesktop) {
    if (_filteredEntreprises.isEmpty) return 120;

    final itemCount = _visibleCount;
    final baseHeight = itemCount * widget.itemHeight;
    final padding = 16.0;

    return baseHeight + padding;
  }

  Widget _buildEntreprisesList(bool isDesktop, double screenWidth) {
    if (_filteredEntreprises.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(8),
      itemCount: _visibleCount,
      itemBuilder: (context, index) {
        final entreprise = _filteredEntreprises[index];
        final isSelected =
            entreprise.idEntreprise == widget.selectedEntrepriseId;

        return TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 200 + (index * 50)),
          tween: Tween(begin: 0.0, end: 1.0),
          curve: Curves.easeOutBack,
          builder: (context, value, child) {
            return Transform.scale(
              scale: 0.95 + (value * 0.05),
              child: Opacity(
                opacity: value,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: _buildEntrepriseCard(
                    entreprise,
                    isSelected,
                    isDesktop,
                    screenWidth,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEntrepriseCard(
    EntrepriseYedie entreprise,
    bool isSelected,
    bool isDesktop,
    double screenWidth,
  ) {
    return GestureDetector(
      onTap: () => widget.onEntrepriseSelected(entreprise),
      child: Container(
        height: widget.itemHeight,
        decoration: BoxDecoration(
          color:
              isSelected ? widget.primaryColor.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                isSelected ? widget.primaryColor : Colors.grey.withOpacity(0.2),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Logo/Avatar de l'entreprise
              _buildEntrepriseLogo(entreprise),
              const SizedBox(width: 12),

              // Informations principales
              Expanded(
                child: _buildEntrepriseInfo(entreprise, isDesktop),
              ),

              // Badges et indicateurs
              _buildEntrepriseBadges(entreprise, isSelected),

              // Indicateur de sélection
              if (isSelected)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: widget.primaryColor,
                    shape: BoxShape.circle,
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
    );
  }

  Widget _buildEntrepriseLogo(EntrepriseYedie entreprise) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: widget.primaryColor.withOpacity(0.1),
        border: Border.all(
          color: widget.primaryColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: entreprise.logoUrl != null && entreprise.logoUrl!.isNotEmpty
            ? Image.network(
                entreprise.logoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildPlaceholderLogo(entreprise);
                },
              )
            : _buildPlaceholderLogo(entreprise),
      ),
    );
  }

  Widget _buildPlaceholderLogo(EntrepriseYedie entreprise) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.primaryColor.withOpacity(0.2),
            widget.primaryColor.withOpacity(0.1),
          ],
        ),
      ),
      child: Center(
        child: Text(
          entreprise.nomEntreprise.isNotEmpty
              ? entreprise.nomEntreprise[0].toUpperCase()
              : 'E',
          style: TextStyle(
            color: widget.primaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildEntrepriseInfo(EntrepriseYedie entreprise, bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nom de l'entreprise
        Text(
          entreprise.nomEntreprise,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),

        // Secteur d'activité
        if (entreprise.secteurActivite != null)
          Text(
            entreprise.secteurActivite!,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

        const Spacer(),

        // Localisation
        Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 12,
              color: Colors.grey[500],
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                _getLocationText(entreprise),
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _getLocationText(EntrepriseYedie entreprise) {
    final parts = <String>[];

    if (entreprise.ville != null && entreprise.ville!.isNotEmpty) {
      parts.add(entreprise.ville!);
    }

    if (entreprise.pays != null && entreprise.pays!.isNotEmpty) {
      parts.add(entreprise.pays!);
    }

    return parts.isNotEmpty ? parts.join(', ') : 'Localisation non renseignée';
  }

  Widget _buildEntrepriseBadges(EntrepriseYedie entreprise, bool isSelected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Statut du contrat
        if (widget.showContractStatus)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _getContractStatusColor(entreprise).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              entreprise.statutContratFormatte,
              style: TextStyle(
                color: _getContractStatusColor(entreprise),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        const SizedBox(height: 4),

        // Nombre de produits stockés
        if (widget.showProductCount)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inventory_outlined,
                size: 12,
                color: Colors.grey[500],
              ),
              const SizedBox(width: 2),
              Text(
                '${entreprise.nombreProduits}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

        const Spacer(),

        // Indicateurs spéciaux
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (entreprise.aDesBesoinsSpeciaux)
              Container(
                margin: const EdgeInsets.only(right: 4),
                child: Icon(
                  Icons.warning_outlined,
                  size: 14,
                  color: Colors.orange,
                ),
              ),
            if (entreprise.aSoldeDu)
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 14,
                color: Colors.red,
              ),
          ],
        ),
      ],
    );
  }

  Color _getContractStatusColor(EntrepriseYedie entreprise) {
    switch (entreprise.statutContrat?.toLowerCase()) {
      case 'actif':
        return Colors.green;
      case 'suspendu':
        return Colors.orange;
      case 'résilié':
        return Colors.red;
      case 'en_attente':
        return Colors.blue;
      default:
        return entreprise.contratActif ? Colors.green : Colors.grey;
    }
  }

  Widget _buildFooter(BuildContext context, bool isDesktop) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.03),
        border: Border(
          top: BorderSide(
            color: Colors.grey.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Statistiques
          Expanded(
            child: Row(
              children: [
                Icon(
                  Icons.analytics_outlined,
                  size: 16,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 6),
                Text(
                  'Affichage ${_visibleCount} sur ${_filteredEntreprises.length}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

          // Bouton d'expansion
          ElevatedButton.icon(
            onPressed: _toggleExpansion,
            icon: AnimatedRotation(
              turns: _isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                Icons.expand_more,
                size: 16,
                color: Colors.white,
              ),
            ),
            label: Text(
              _isExpanded ? 'Voir moins' : 'Voir plus',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.primaryColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.business_outlined,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            widget.emptyMessage,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Aucune entreprise ne correspond à vos critères.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
