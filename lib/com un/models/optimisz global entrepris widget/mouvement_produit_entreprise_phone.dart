import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class MouvementsProduitsPhoneWidget extends StatefulWidget {
  final Map<String, dynamic> mouvementsData;
  final bool isLoading;
  final Function? onRefresh;
  final Function(String)? onMagasinSelected;
  final Function(String)? onProduitSelected;
  final String? selectedMagasinId;

  const MouvementsProduitsPhoneWidget({
    Key? key,
    required this.mouvementsData,
    this.isLoading = false,
    this.onRefresh,
    this.onMagasinSelected,
    this.onProduitSelected,
    this.selectedMagasinId,
  }) : super(key: key);

  @override
  State<MouvementsProduitsPhoneWidget> createState() =>
      _MouvementsProduitsPhoneWidgetState();
}

class _MouvementsProduitsPhoneWidgetState
    extends State<MouvementsProduitsPhoneWidget> {
  // États du widget
  String _viewMode = 'resume';
  String _sortColumn = 'nom';
  bool _sortAscending = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _currentPage = 0;
  int _rowsPerPage = 10; // Réduit pour mobile
  bool _showingFilters = false; // Pour afficher/masquer les filtres sur mobile

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
        _currentPage = 0;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Formatage des nombres
  String _formatNumber(num? value) {
    if (value == null) return '-';
    return NumberFormat.compact(locale: 'fr').format(value);
  }

  // Formatage des valeurs monétaires
  String _formatCurrency(num? value) {
    if (value == null) return '-';
    return NumberFormat.compactCurrency(
            locale: 'fr', symbol: 'F', decimalDigits: 0)
        .format(value);
  }

  // Variation entre deux valeurs
  Widget _buildVariation(num initial, num final1) {
    if (initial == 0) return const Text('N/A', style: TextStyle(fontSize: 10));

    final variation = final1 - initial;
    final percentage = (variation / initial * 100).toStringAsFixed(1);
    final color = variation >= 0 ? Colors.green : Colors.red;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          variation >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
          color: color,
          size: 10, // Taille réduite
        ),
        const SizedBox(width: 2), // Espacement réduit
        Text(
          '$percentage%',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 10, // Taille réduite
          ),
        ),
      ],
    );
  }

  // Header optimisé pour mobile
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Mouvements de Stock',
                style: TextStyle(
                  fontSize: 14, // Taille plus adaptée au mobile
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Icône pour afficher/masquer les filtres sur mobile
            IconButton(
              icon: Icon(
                _showingFilters ? Icons.filter_list_off : Icons.filter_list,
                size: 20,
                color: AppColors.vert,
              ),
              onPressed: () {
                setState(() {
                  _showingFilters = !_showingFilters;
                });
              },
            ),
          ],
        ),
        // Filtres - Affichés uniquement si _showingFilters est vrai
        if (_showingFilters)
          Container(
            margin: const EdgeInsets.only(top: 8),
            child: Column(
              children: [
                // Barre de recherche pour le mode mobile
                if (_viewMode != 'resume')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildSearchBar(),
                  ),
                // Boutons de mode en vue horizontale scrollable
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildModeButton('Résumé', 'resume'),
                      const SizedBox(width: 8),
                      _buildModeButton('Produits', 'produits'),
                      const SizedBox(width: 8),
                      _buildModeButton('Magasins', 'magasins'),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Bouton de mode optimisé
  Widget _buildModeButton(String label, String mode) {
    final isSelected = _viewMode == mode;
    return Container(
      height: 40, // Hauteur réduite
      width: 90, // Largeur fixe pour un meilleur affichage sur petits écrans
      decoration: BoxDecoration(
        color: isSelected ? AppColors.orange : Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _viewMode = mode),
          borderRadius: BorderRadius.circular(8),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.vert,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Barre de recherche optimisée pour mobile
  Widget _buildSearchBar() {
    return Container(
      height: 40, // Hauteur réduite
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 14), // Taille réduite
        decoration: InputDecoration(
          hintText: 'Rechercher...',
          prefixIcon: Icon(Icons.search, size: 18), // Icône plus petite
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchController.clear();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
              horizontal: 10, vertical: 10), // Padding réduit
        ),
      ),
    );
  } // Vue Résumé optimisée pour mobile

  Widget _buildResumeView() {
    if (widget.mouvementsData.isEmpty) {
      return const Center(
        child: Text('Aucune donnée disponible'),
      );
    }

    final totauxGlobaux = widget.mouvementsData['totauxGlobaux'] ?? {};
    final stockInitial = totauxGlobaux['stockInitial']?['quantite'] ?? 0;
    final stockFinal = totauxGlobaux['stockFinal']?['quantite'] ?? 0;
    final entrees = totauxGlobaux['entrees']?['quantite'] ?? 0;
    final ventes = totauxGlobaux['ventes']?['quantite'] ?? 0;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          children: [
            // KPIs en 2 colonnes au lieu de 4 pour améliorer la lisibilité sur mobile
            Row(
              children: [
                Expanded(
                  child: _buildKpiCard(
                    title: 'Stock Initial',
                    value: stockInitial,
                    subValue: _formatCurrency(
                        totauxGlobaux['stockInitial']?['valeur'] ?? 0),
                    icon: Icons.inventory,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildKpiCard(
                    title: 'Entrées',
                    value: entrees,
                    subValue: _formatCurrency(
                        totauxGlobaux['entrees']?['valeur'] ?? 0),
                    icon: Icons.add_box,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildKpiCard(
                    title: 'Ventes',
                    value: ventes,
                    subValue: _formatCurrency(
                        totauxGlobaux['ventes']?['valeur'] ?? 0),
                    icon: Icons.shopping_cart,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildKpiCard(
                    title: 'Stock Final',
                    value: stockFinal,
                    subValue: _formatCurrency(
                        totauxGlobaux['stockFinal']?['valeur'] ?? 0),
                    icon: Icons.inventory_2,
                    color: Colors.teal,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Graphique de flux de stock adapté pour mobile
            Container(
              height: 250, // Hauteur réduite pour mobile
              padding: const EdgeInsets.all(12), // Padding réduit
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Flux de Stock',
                    style: TextStyle(
                      fontSize: 13, // Taille réduite
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12), // Espace réduit

                  // Comparaison stock initial vs final en vue compacte
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStockComparisonSmall(
                        title: 'Stock Initial',
                        value: stockInitial,
                        color: Colors.blue,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward,
                            color: Colors.grey, size: 16),
                      ),
                      _buildStockComparisonSmall(
                        title: 'Stock Final',
                        value: stockFinal,
                        color: Colors.teal,
                        showVariation: true,
                        initialValue: stockInitial,
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Graphique à barres pour les mouvements
                  Expanded(
                    child: _buildSimpleBarChart(totauxGlobaux),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section supplémentaire pour les détails des transferts (spécifique mobile)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Détails des Transferts',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Résumé des transferts
                  Row(
                    children: [
                      Expanded(
                        child: _buildTransferSummary(
                          title: 'Transferts Entrants',
                          value: totauxGlobaux['transfertsEntrants']
                                  ?['quantite'] ??
                              0,
                          color: Colors.purple,
                          icon: Icons.input,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildTransferSummary(
                          title: 'Transferts Sortants',
                          value: totauxGlobaux['transfertsSortants']
                                  ?['quantite'] ??
                              0,
                          color: Colors.orange,
                          icon: Icons.output,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Carte KPI optimisée pour mobile
  Widget _buildKpiCard({
    required String title,
    required num value,
    required String subValue,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12), // Padding réduit
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.grey[700],
                  fontWeight: FontWeight.bold,
                  fontSize: 12, // Taille réduite
                ),
              ),
              Icon(icon, color: color, size: 18), // Icône plus petite
            ],
          ),
          const SizedBox(height: 12), // Espace réduit
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _formatNumber(value),
              style: const TextStyle(
                fontSize: 18, // Taille réduite
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            subValue,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 10, // Taille réduite
            ),
          ),
        ],
      ),
    );
  }

  // Version compacte de la comparaison de stock pour mobile
  Widget _buildStockComparisonSmall({
    required String title,
    required num value,
    required Color color,
    bool showVariation = false,
    num? initialValue,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 11, // Taille réduite
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatNumber(value),
            style: TextStyle(
              fontSize: 14, // Taille réduite
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          if (showVariation && initialValue != null)
            _buildVariation(initialValue.toDouble(), value.toDouble()),
        ],
      ),
    );
  }

  // Résumé des transferts pour mobile
  Widget _buildTransferSummary({
    required String title,
    required num value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                Text(
                  _formatNumber(value),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Graphique à barres simplifié pour mobile
  Widget _buildSimpleBarChart(Map<String, dynamic> totaux) {
    final entrees = totaux['entrees']?['quantite'] ?? 0;
    final ventes = totaux['ventes']?['quantite'] ?? 0;
    final transfertsEntrants = totaux['transfertsEntrants']?['quantite'] ?? 0;
    final transfertsSortants = totaux['transfertsSortants']?['quantite'] ?? 0;

    // Déterminer la valeur max pour l'échelle du graphique
    final maxValue = [entrees, ventes, transfertsEntrants, transfertsSortants]
        .reduce((curr, next) => curr > next ? curr : next);

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.center,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (value) => Colors.blueGrey,
            tooltipPadding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            tooltipMargin: 8,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              String title = '';
              switch (group.x.toInt()) {
                case 0:
                  title = 'Entrées';
                  break;
                case 1:
                  title = 'Ventes';
                  break;
                case 2:
                  title = 'Trans+';
                  break;
                case 3:
                  title = 'Trans-';
                  break;
              }
              return BarTooltipItem(
                '$title\n${_formatNumber(rod.toY)}',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                String text = '';
                switch (value.toInt()) {
                  case 0:
                    text = 'Entrées';
                    break;
                  case 1:
                    text = 'Ventes';
                    break;
                  case 2:
                    text = 'Trans+';
                    break;
                  case 3:
                    text = 'Trans-';
                    break;
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    text,
                    style: const TextStyle(
                      fontSize: 10, // Taille réduite
                      color: Colors.grey,
                    ),
                  ),
                );
              },
              reservedSize: 24, // Hauteur réduite
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30, // Largeur réduite
              getTitlesWidget: (value, meta) {
                return Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    _formatNumber(value),
                    style: const TextStyle(fontSize: 8), // Très petite taille
                    textAlign: TextAlign.right,
                  ),
                );
              },
              // Éviter interval = 0 en définissant une valeur minimale
              interval: maxValue > 0 ? (maxValue / 4) : 1,
            ),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(
          show: true,
          // Éviter horizontalInterval = 0 en définissant une valeur minimale
          horizontalInterval: maxValue > 0 ? (maxValue / 4) : 1,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: Colors.grey[200],
              strokeWidth: 0.5, // Ligne plus fine
            );
          },
        ),
        borderData: FlBorderData(show: false),
        barGroups: [
          _createBarGroup(0, entrees.toDouble(), Colors.green),
          _createBarGroup(1, ventes.toDouble(), Colors.red),
          _createBarGroup(2, transfertsEntrants.toDouble(), Colors.purple),
          _createBarGroup(3, transfertsSortants.toDouble(), Colors.orange),
        ],
      ),
    );
  }

  // Créer un groupe de barres pour le graphique
  BarChartGroupData _createBarGroup(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color,
          width: 12, // Largeur réduite
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(3),
            topRight: Radius.circular(3),
          ),
        ),
      ],
    );
  } // Vue Produits optimisée pour mobile

  Widget _buildProduitsView() {
    if (widget.mouvementsData.isEmpty ||
        widget.mouvementsData['produits'] == null) {
      return const Center(child: Text('Aucune donnée de produit disponible'));
    }

    final produits = (widget.mouvementsData['produits'] as List)
        .where((produit) =>
            _searchQuery.isEmpty ||
            produit['nom'].toString().toLowerCase().contains(_searchQuery) ||
            produit['categorie']
                .toString()
                .toLowerCase()
                .contains(_searchQuery))
        .toList();

    if (produits.isEmpty) {
      return Center(child: Text('Aucun produit trouvé pour: "$_searchQuery"'));
    }

    // Tri des produits
    produits.sort((a, b) {
      switch (_sortColumn) {
        case 'nom':
          return _sortAscending
              ? a['nom'].toString().compareTo(b['nom'].toString())
              : b['nom'].toString().compareTo(a['nom'].toString());
        case 'stockInitial':
          return _sortAscending
              ? (a['stockInitial']['quantite'] as num)
                  .compareTo(b['stockInitial']['quantite'] as num)
              : (b['stockInitial']['quantite'] as num)
                  .compareTo(a['stockInitial']['quantite'] as num);
        case 'entrees':
          return _sortAscending
              ? (a['entrees']['quantite'] as num)
                  .compareTo(b['entrees']['quantite'] as num)
              : (b['entrees']['quantite'] as num)
                  .compareTo(a['entrees']['quantite'] as num);
        case 'ventes':
          return _sortAscending
              ? (a['ventes']['quantite'] as num)
                  .compareTo(b['ventes']['quantite'] as num)
              : (b['ventes']['quantite'] as num)
                  .compareTo(a['ventes']['quantite'] as num);
        case 'stockFinal':
          return _sortAscending
              ? (a['stockFinal']['quantite'] as num)
                  .compareTo(b['stockFinal']['quantite'] as num)
              : (b['stockFinal']['quantite'] as num)
                  .compareTo(a['stockFinal']['quantite'] as num);
        default:
          return 0;
      }
    });

    // Pagination
    final int startIndex = _currentPage * _rowsPerPage;
    final int endIndex = (startIndex + _rowsPerPage < produits.length)
        ? startIndex + _rowsPerPage
        : produits.length;
    final List paginatedProduits = produits.sublist(startIndex, endIndex);
    final int totalPages = (produits.length / _rowsPerPage).ceil();

    return Column(
      children: [
        // La barre de recherche est maintenant dans le header quand les filtres sont affichés

        // Tableau des produits
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              children: [
                // Onglets horizontaux de tri pour mobile
                Container(
                  height: 40, // Hauteur réduite
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(8)),
                  ),
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      _buildMobileSortTab('Produit', 'nom'),
                      _buildMobileSortTab('Stock Init.', 'stockInitial'),
                      _buildMobileSortTab('Entrées', 'entrees'),
                      _buildMobileSortTab('Ventes', 'ventes'),
                      _buildMobileSortTab('Stock Fin.', 'stockFinal'),
                    ],
                  ),
                ),

                // Corps du tableau - Utilisation de cartes au lieu d'un tableau
                Expanded(
                  child: ListView.builder(
                    itemCount: paginatedProduits.length,
                    itemBuilder: (context, index) {
                      final produit = paginatedProduits[index];
                      final stockInitial =
                          produit['stockInitial']['quantite'] as num;
                      final stockFinal =
                          produit['stockFinal']['quantite'] as num;
                      final variation = stockFinal - stockInitial;
                      final variationPct = stockInitial > 0
                          ? (variation / stockInitial * 100)
                                  .toStringAsFixed(1) +
                              '%'
                          : 'N/A';
                      final variationColor = variation > 0
                          ? Colors.green
                          : (variation < 0 ? Colors.red : Colors.grey);

                      // Carte de produit optimisée pour mobile
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        child: InkWell(
                          onTap: () {
                            if (widget.onProduitSelected != null) {
                              widget.onProduitSelected!(produit['id']);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // En-tête avec nom et catégorie
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            produit['nom'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            produit['categorie'],
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Badge de variation
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: variationColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            variation > 0
                                                ? Icons.arrow_upward
                                                : (variation < 0
                                                    ? Icons.arrow_downward
                                                    : Icons.remove),
                                            color: variationColor,
                                            size: 12,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            variationPct,
                                            style: TextStyle(
                                              color: variationColor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                // Résumé des mouvements en ligne
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _buildProductMovementStat(
                                      'Stock Initial',
                                      stockInitial,
                                      Icons.inventory,
                                      Colors.blue,
                                    ),
                                    _buildProductMovementStat(
                                      'Entrées',
                                      produit['entrees']['quantite'],
                                      Icons.add_box,
                                      Colors.green,
                                    ),
                                    _buildProductMovementStat(
                                      'Ventes',
                                      produit['ventes']['quantite'],
                                      Icons.shopping_cart,
                                      Colors.red,
                                    ),
                                    _buildProductMovementStat(
                                      'Stock Final',
                                      stockFinal,
                                      Icons.inventory_2,
                                      Colors.teal,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Pagination
                Container(
                  height: 40, // Hauteur réduite
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius:
                        const BorderRadius.vertical(bottom: Radius.circular(8)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Compteur simplifié
                      Text(
                        '${startIndex + 1}-$endIndex / ${produits.length}',
                        style: const TextStyle(fontSize: 10),
                      ),

                      // Contrôles de pagination
                      Row(
                        children: [
                          IconButton(
                            onPressed: _currentPage > 0
                                ? () => setState(() => _currentPage--)
                                : null,
                            icon: const Icon(Icons.chevron_left),
                            color: AppColors.vert,
                            iconSize: 18, // Taille réduite
                            constraints: const BoxConstraints(
                                maxWidth: 30), // Plus compact
                            padding: EdgeInsets.zero,
                          ),
                          Text(
                            '${_currentPage + 1}/$totalPages',
                            style: const TextStyle(fontSize: 11),
                          ),
                          IconButton(
                            onPressed: _currentPage < totalPages - 1
                                ? () => setState(() => _currentPage++)
                                : null,
                            icon: const Icon(Icons.chevron_right),
                            color: AppColors.vert,
                            iconSize: 18, // Taille réduite
                            constraints: const BoxConstraints(
                                maxWidth: 30), // Plus compact
                            padding: EdgeInsets.zero,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Onglet de tri pour mobile
  Widget _buildMobileSortTab(String title, String columnId) {
    final isSelected = _sortColumn == columnId;

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_sortColumn == columnId) {
            _sortAscending = !_sortAscending;
          } else {
            _sortColumn = columnId;
            _sortAscending = true;
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color:
              isSelected ? AppColors.vert.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.vert : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 11,
                color: isSelected ? AppColors.vert : Colors.grey[700],
              ),
            ),
            if (isSelected)
              Icon(
                _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 12,
                color: AppColors.vert,
              ),
          ],
        ),
      ),
    );
  }

  // Statistique de mouvement pour les cartes de produit
  Widget _buildProductMovementStat(
    String label,
    num value,
    IconData icon,
    Color color,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Text(
          _formatNumber(value),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  } // Vue Magasins optimisée pour mobile

  Widget _buildMagasinsView() {
    if (widget.mouvementsData.isEmpty ||
        widget.mouvementsData['totauxParMagasin'] == null) {
      return const Center(child: Text('Aucune donnée de magasin disponible'));
    }

    final magasins = (widget.mouvementsData['totauxParMagasin'] as List)
        .where((magasin) =>
            _searchQuery.isEmpty ||
            magasin['magasinNom']
                .toString()
                .toLowerCase()
                .contains(_searchQuery))
        .toList();

    if (magasins.isEmpty) {
      return Center(child: Text('Aucun magasin trouvé pour: "$_searchQuery"'));
    }

    // Tri des magasins (par défaut par nom)
    magasins.sort((a, b) {
      if (_sortColumn == 'magasinNom') {
        return _sortAscending
            ? a['magasinNom'].toString().compareTo(b['magasinNom'].toString())
            : b['magasinNom'].toString().compareTo(a['magasinNom'].toString());
      } else if (_sortColumn == 'stockFinal') {
        return _sortAscending
            ? (a['stockFinal']['quantite'] as num)
                .compareTo(b['stockFinal']['quantite'] as num)
            : (b['stockFinal']['quantite'] as num)
                .compareTo(a['stockFinal']['quantite'] as num);
      } else if (_sortColumn == 'ventes') {
        return _sortAscending
            ? (a['ventes']['quantite'] as num)
                .compareTo(b['ventes']['quantite'] as num)
            : (b['ventes']['quantite'] as num)
                .compareTo(a['ventes']['quantite'] as num);
      }
      return 0;
    });

    return Column(
      children: [
        // Onglets de tri pour les magasins
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildMobileSortTab('Nom', 'magasinNom'),
                _buildMobileSortTab('Stock', 'stockFinal'),
                _buildMobileSortTab('Ventes', 'ventes'),
              ],
            ),
          ),
        ),

        // Liste des magasins
        Expanded(
          child: ListView.builder(
            itemCount: magasins.length,
            itemBuilder: (context, index) {
              return _buildMagasinCardMobile(magasins[index]);
            },
          ),
        ),
      ],
    );
  }

  // Carte de magasin optimisée pour mobile
  Widget _buildMagasinCardMobile(Map<String, dynamic> magasin) {
    final stockInitial = magasin['stockInitial']['quantite'] as num;
    final stockFinal = magasin['stockFinal']['quantite'] as num;
    final variation = stockFinal - stockInitial;
    final variationPct = stockInitial > 0
        ? (variation / stockInitial * 100).toStringAsFixed(1) + '%'
        : 'N/A';

    final stockMoyen = (stockInitial + stockFinal) / 2;
    final ventes = magasin['ventes']['quantite'] as num;
    final tauxRotation = stockMoyen > 0 ? ventes / stockMoyen : 0;

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(
          color: widget.selectedMagasinId == magasin['magasinId']
              ? AppColors.orange
              : Colors.transparent,
          width: widget.selectedMagasinId == magasin['magasinId'] ? 2 : 0,
        ),
      ),
      child: InkWell(
        onTap: () {
          if (widget.onMagasinSelected != null) {
            widget.onMagasinSelected!(magasin['magasinId']);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec nom et taux de rotation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Nom du magasin
                  Expanded(
                    child: Text(
                      magasin['magasinNom'] ?? 'Magasin Sans Nom',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Taux de rotation
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sync,
                          size: 12,
                          color: Colors.red,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          tauxRotation.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Ligne 1: Stock et variations
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Stock initial
                  Expanded(
                    child: _buildMagasinStatItem(
                      'Initial',
                      _formatNumber(stockInitial),
                      Colors.blue,
                    ),
                  ),
                  // Variation
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 8),
                      decoration: BoxDecoration(
                        color: variation >= 0
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            variation >= 0
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            color: variation >= 0 ? Colors.green : Colors.red,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            variationPct,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: variation >= 0 ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Stock final
                  Expanded(
                    child: _buildMagasinStatItem(
                      'Final',
                      _formatNumber(stockFinal),
                      Colors.teal,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Ligne 2: Entrées, Ventes et Transferts
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Entrées
                  Expanded(
                    child: _buildMagasinStatItem(
                      'Entrées',
                      _formatNumber(magasin['entrees']['quantite']),
                      Colors.green,
                    ),
                  ),
                  // Ventes
                  Expanded(
                    child: _buildMagasinStatItem(
                      'Ventes',
                      _formatNumber(magasin['ventes']['quantite']),
                      Colors.red,
                    ),
                  ),
                  // Transferts
                  Expanded(
                    child: _buildMagasinStatItem(
                      'Trans +/-',
                      '${_formatNumber(magasin['transfertsEntrants']['quantite'])}/${_formatNumber(magasin['transfertsSortants']['quantite'])}',
                      Colors.purple,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Élément statistique dans la carte de magasin
  Widget _buildMagasinStatItem(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12), // Padding réduit pour mobile
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête du widget
          _buildHeader(),

          const SizedBox(height: 12), // Espace réduit

          // Contenu selon le mode
          Expanded(
            child: widget.isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _viewMode == 'resume'
                    ? _buildResumeView()
                    : _viewMode == 'produits'
                        ? _buildProduitsView()
                        : _buildMagasinsView(),
          ),

          // Bouton de rafraîchissement au bas de l'écran pour mobile
          if (widget.onRefresh != null)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: SizedBox(
                width: double.infinity,
                height: 36, // Hauteur réduite
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (widget.onRefresh != null) {
                      widget.onRefresh!();
                    }
                  },
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text(
                    'Actualiser',
                    style: TextStyle(fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.vert,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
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
