import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class MouvementsProduitsWidget extends StatefulWidget {
  final Map<String, dynamic> mouvementsData;
  final bool isLoading;
  final Function? onRefresh;
  final Function(String)? onMagasinSelected;
  final Function(String)? onProduitSelected;
  final String? selectedMagasinId;

  const MouvementsProduitsWidget({
    Key? key,
    required this.mouvementsData,
    this.isLoading = false,
    this.onRefresh,
    this.onMagasinSelected,
    this.onProduitSelected,
    this.selectedMagasinId,
  }) : super(key: key);

  @override
  State<MouvementsProduitsWidget> createState() =>
      _MouvementsProduitsWidgetState();
}

class _MouvementsProduitsWidgetState extends State<MouvementsProduitsWidget> {
  // États du widget
  String _viewMode = 'resume'; // 'resume', 'produits', 'magasins'
  String _sortColumn = 'nom';
  bool _sortAscending = true;
  bool _showStockInitial = true;
  bool _showEntrees = true;
  bool _showVentes = true;
  bool _showTransferts = true;
  bool _showAjustements = true;
  bool _showStockFinal = true;
  TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Pour la pagination
  int _currentPage = 0;
  int _rowsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
        _currentPage = 0; // Reset to first page when searching
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Formattage pour les nombres
  String _formatNumber(num? value) {
    if (value == null) return '-';
    return NumberFormat.decimalPattern('fr').format(value);
  }

  // Formattage pour les valeurs monétaires
  String _formatCurrency(num? value) {
    if (value == null) return '-';
    return NumberFormat.currency(locale: 'fr', symbol: 'F', decimalDigits: 0)
        .format(value);
  }

  // Calculer la variation entre deux valeurs
  Widget _buildVariation(num initial, num final1) {
    if (initial == 0) return const Text('-');

    final variation = final1 - initial;
    final percentage = (variation / initial * 100).toStringAsFixed(1);
    final color = variation >= 0 ? Colors.green : Colors.red;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          variation >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
          color: color,
          size: 14,
        ),
        const SizedBox(width: 4),
        Text(
          '$percentage%',
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  // Construire l'en-tête du widget
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              'Mouvements de Stock',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.vert,
              ),
            ),
            const SizedBox(width: 16),
            if (widget.isLoading)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.orange,
                ),
              ),
          ],
        ),
        Row(
          children: [
            // Bouton de mode résumé
            OutlinedButton(
              onPressed: () => setState(() => _viewMode = 'resume'),
              style: OutlinedButton.styleFrom(
                backgroundColor: _viewMode == 'resume'
                    ? AppColors.orange
                    : Colors.transparent,
                foregroundColor:
                    _viewMode == 'resume' ? Colors.white : AppColors.vert,
                side: BorderSide(color: AppColors.vert),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: const Text('Résumé'),
            ),
            const SizedBox(width: 8),
            // Bouton de mode produits
            OutlinedButton(
              onPressed: () => setState(() => _viewMode = 'produits'),
              style: OutlinedButton.styleFrom(
                backgroundColor: _viewMode == 'produits'
                    ? AppColors.orange
                    : Colors.transparent,
                foregroundColor:
                    _viewMode == 'produits' ? Colors.white : AppColors.vert,
                side: BorderSide(color: AppColors.vert),
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
              child: const Text('Produits'),
            ),
            const SizedBox(width: 8),
            // Bouton de mode magasins
            OutlinedButton(
              onPressed: () => setState(() => _viewMode = 'magasins'),
              style: OutlinedButton.styleFrom(
                backgroundColor: _viewMode == 'magasins'
                    ? AppColors.orange
                    : Colors.transparent,
                foregroundColor:
                    _viewMode == 'magasins' ? Colors.white : AppColors.vert,
                side: BorderSide(color: AppColors.vert),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: const Text('Magasins'),
            ),
            const SizedBox(width: 16),
            // Bouton rafraîchir
            if (widget.onRefresh != null)
              IconButton(
                onPressed: () => widget.onRefresh!(),
                icon: const Icon(Icons.refresh),
                tooltip: 'Rafraîchir',
                color: AppColors.vert,
              ),
          ],
        ),
      ],
    );
  }

  // Construire les filtres de colonnes
  Widget _buildColumnFilters() {
    return Row(
      children: [
        _buildFilterChip('Stock Initial', _showStockInitial,
            (value) => setState(() => _showStockInitial = value)),
        const SizedBox(width: 8),
        _buildFilterChip('Entrées', _showEntrees,
            (value) => setState(() => _showEntrees = value)),
        const SizedBox(width: 8),
        _buildFilterChip('Ventes', _showVentes,
            (value) => setState(() => _showVentes = value)),
        const SizedBox(width: 8),
        _buildFilterChip('Transferts', _showTransferts,
            (value) => setState(() => _showTransferts = value)),
        const SizedBox(width: 8),
        _buildFilterChip('Ajustements', _showAjustements,
            (value) => setState(() => _showAjustements = value)),
        const SizedBox(width: 8),
        _buildFilterChip('Stock Final', _showStockFinal,
            (value) => setState(() => _showStockFinal = value)),
      ],
    );
  }

  // Construire un chip de filtre
  Widget _buildFilterChip(
      String label, bool selected, Function(bool) onSelected) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppColors.orange.withOpacity(0.7),
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.vert,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Colors.grey[200],
    );
  }

  // Construire la barre de recherche
  Widget _buildSearchBar() {
    return Container(
      width: 300,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.grey[200],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher...',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  } // Construire la vue en mode résumé

  Widget _buildResumeView() {
    if (widget.mouvementsData.isEmpty) {
      return const Center(
        child: Text('Aucune donnée de mouvement disponible'),
      );
    }

    // Extraire les données globales
    final totauxGlobaux = widget.mouvementsData['totauxGlobaux'] ?? {};

    return Column(
      children: [
        // Cartes KPI
        const SizedBox(height: 16),
        Row(
          children: [
            _buildKpiCard(
              title: 'Stock Initial',
              value: totauxGlobaux['stockInitial']?['quantite'] ?? 0,
              subValue: _formatCurrency(
                  totauxGlobaux['stockInitial']?['valeur'] ?? 0),
              icon: Icons.inventory,
              color: Colors.blue,
            ),
            const SizedBox(width: 16),
            _buildKpiCard(
              title: 'Entrées',
              value: totauxGlobaux['entrees']?['quantite'] ?? 0,
              subValue:
                  _formatCurrency(totauxGlobaux['entrees']?['valeur'] ?? 0),
              icon: Icons.add_box,
              color: Colors.green,
            ),
            const SizedBox(width: 16),
            _buildKpiCard(
              title: 'Ventes',
              value: totauxGlobaux['ventes']?['quantite'] ?? 0,
              subValue:
                  _formatCurrency(totauxGlobaux['ventes']?['valeur'] ?? 0),
              icon: Icons.shopping_cart,
              color: Colors.red,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildKpiCard(
              title: 'Transferts Entrants',
              value: totauxGlobaux['transfertsEntrants']?['quantite'] ?? 0,
              subValue:
                  '${totauxGlobaux['transfertsEntrants']?['nombreTransferts'] ?? 0} transferts',
              icon: Icons.arrow_downward,
              color: Colors.purple,
            ),
            const SizedBox(width: 16),
            _buildKpiCard(
              title: 'Transferts Sortants',
              value: totauxGlobaux['transfertsSortants']?['quantite'] ?? 0,
              subValue:
                  '${totauxGlobaux['transfertsSortants']?['nombreTransferts'] ?? 0} transferts',
              icon: Icons.arrow_upward,
              color: Colors.orange,
            ),
            const SizedBox(width: 16),
            _buildKpiCard(
              title: 'Stock Final',
              value: totauxGlobaux['stockFinal']?['quantite'] ?? 0,
              subValue:
                  _formatCurrency(totauxGlobaux['stockFinal']?['valeur'] ?? 0),
              icon: Icons.inventory_2,
              color: Colors.teal,
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Graphique d'évolution
        _buildSummaryChart(totauxGlobaux),

        const SizedBox(height: 24),

        // KPIs supplémentaires
        _buildPerformanceIndicators(totauxGlobaux),
      ],
    );
  }

  // Construire une carte KPI
  Widget _buildKpiCard(
      {required String title,
      required num value,
      required String subValue,
      required IconData icon,
      required Color color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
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
          border: Border.all(color: Colors.grey.withOpacity(0.2)),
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
                  ),
                ),
                Icon(icon, color: color, size: 20),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _formatNumber(value),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subValue,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Construire un graphique résumé
  Widget _buildSummaryChart(Map<String, dynamic> totaux) {
    final stockInitial = totaux['stockInitial']?['quantite'] ?? 0;
    final entrees = totaux['entrees']?['quantite'] ?? 0;
    final ventes = totaux['ventes']?['quantite'] ?? 0;
    final transfertsEntrants = totaux['transfertsEntrants']?['quantite'] ?? 0;
    final transfertsSortants = totaux['transfertsSortants']?['quantite'] ?? 0;
    final ajustementsPos = totaux['ajustements']?['augmentations'] ?? 0;
    final ajustementsNeg = totaux['ajustements']?['diminutions'] ?? 0;
    final stockFinal = totaux['stockFinal']?['quantite'] ?? 0;

    return Container(
      height: 280,
      padding: const EdgeInsets.all(4),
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
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Flux de Stock',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              children: [
                // Graphique à barres pour les flux
                Expanded(
                  flex: 3,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.center,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (value) => Colors.blueGrey.shade800,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            String title;
                            switch (groupIndex) {
                              case 0:
                                title = 'Entrées';
                                break;
                              case 1:
                                title = 'Ventes';
                                break;
                              case 2:
                                title = 'Trans. Entrants';
                                break;
                              case 3:
                                title = 'Trans. Sortants';
                                break;
                              case 4:
                                title = 'Ajust. +';
                                break;
                              case 5:
                                title = 'Ajust. -';
                                break;
                              default:
                                title = '';
                            }
                            return BarTooltipItem(
                              '$title\n${_formatNumber(rod.toY)}',
                              const TextStyle(color: Colors.white),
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
                              String text;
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
                                case 4:
                                  text = 'Ajust+';
                                  break;
                                case 5:
                                  text = 'Ajust-';
                                  break;
                                default:
                                  text = '';
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  text,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                _formatNumber(value),
                                style: const TextStyle(fontSize: 10),
                              );
                            },
                          ),
                        ),
                        topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(show: true),
                      borderData: FlBorderData(show: false),
                      barGroups: [
                        BarChartGroupData(
                          x: 0,
                          barRods: [
                            BarChartRodData(
                              toY: entrees.toDouble(),
                              color: Colors.green,
                              width: 20,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 1,
                          barRods: [
                            BarChartRodData(
                              toY: ventes.toDouble(),
                              color: Colors.red,
                              width: 20,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 2,
                          barRods: [
                            BarChartRodData(
                              toY: transfertsEntrants.toDouble(),
                              color: Colors.purple,
                              width: 20,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 3,
                          barRods: [
                            BarChartRodData(
                              toY: transfertsSortants.toDouble(),
                              color: Colors.orange,
                              width: 20,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 4,
                          barRods: [
                            BarChartRodData(
                              toY: ajustementsPos.toDouble(),
                              color: Colors.teal,
                              width: 20,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        BarChartGroupData(
                          x: 5,
                          barRods: [
                            BarChartRodData(
                              toY: ajustementsNeg.toDouble(),
                              color: Colors.blueGrey,
                              width: 20,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Indicateurs avant-après
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildStockCard(
                          title: 'Stock Initial',
                          value: stockInitial,
                          color: Colors.blue,
                        ),
                        const SizedBox(height: 8),
                        const Icon(
                          Icons.arrow_downward,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 8),
                        _buildStockCard(
                          title: 'Stock Final',
                          value: stockFinal,
                          color: Colors.teal,
                          showVariation: true,
                          initialValue: stockInitial,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Carte pour afficher le stock
  Widget _buildStockCard({
    required String title,
    required num value,
    required Color color,
    bool showVariation = false,
    num? initialValue,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _formatNumber(value),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color.withOpacity(0.8),
            ),
          ),
          if (showVariation && initialValue != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  _buildVariation(initialValue.toDouble(), value.toDouble()),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // Construire les indicateurs de performance
  Widget _buildPerformanceIndicators(Map<String, dynamic> totaux) {
    // Calcul des KPIs
    final stockInitial = totaux['stockInitial']?['quantite'] ?? 0;
    final stockFinal = totaux['stockFinal']?['quantite'] ?? 0;
    final stockMoyen = (stockInitial + stockFinal) / 2;
    final ventes = totaux['ventes']?['quantite'] ?? 0;
    final entrees = totaux['entrees']?['quantite'] ?? 0;

    // Taux de rotation = ventes / stock moyen
    final tauxRotation = stockMoyen > 0 ? ventes / stockMoyen : 0;

    // Couverture de stock (en jours) = 30 / taux de rotation
    final couvertureStock = tauxRotation > 0 ? 30 / tauxRotation : 0;

    // Ratio Entrées/Ventes
    final ratioEntreesVentes = ventes > 0 ? entrees / ventes : 0;

    return Container(
      padding: const EdgeInsets.all(16),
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
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Indicateurs de Performance',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildIndicatorCard(
                title: 'Taux de Rotation',
                value: tauxRotation.toStringAsFixed(2),
                description: 'Nombre de fois que le stock est renouvelé',
                icon: Icons.autorenew,
                color: tauxRotation > 2
                    ? Colors.green
                    : (tauxRotation > 1 ? Colors.orange : Colors.red),
                interpretation: tauxRotation > 2
                    ? 'Bon'
                    : (tauxRotation > 1 ? 'Moyen' : 'Faible'),
              ),
              const SizedBox(width: 16),
              _buildIndicatorCard(
                title: 'Couverture de Stock',
                value: '${couvertureStock.toStringAsFixed(1)} jours',
                description: 'Nombre de jours de vente couverts par le stock',
                icon: Icons.calendar_today,
                color: couvertureStock < 45
                    ? Colors.green
                    : (couvertureStock < 90 ? Colors.orange : Colors.red),
                interpretation: couvertureStock < 45
                    ? 'Bon'
                    : (couvertureStock < 90 ? 'Moyen' : 'Élevé'),
              ),
              const SizedBox(width: 16),
              _buildIndicatorCard(
                title: 'Ratio Entrées/Ventes',
                value: ratioEntreesVentes.toStringAsFixed(2),
                description: 'Rapport entre les entrées et les ventes',
                icon: Icons.compare_arrows,
                color: (ratioEntreesVentes > 0.9 && ratioEntreesVentes < 1.1)
                    ? Colors.green
                    : (ratioEntreesVentes < 0.9 ? Colors.red : Colors.orange),
                interpretation: (ratioEntreesVentes > 0.9 &&
                        ratioEntreesVentes < 1.1)
                    ? 'Équilibré'
                    : (ratioEntreesVentes < 0.9 ? 'Sous-appro.' : 'Sur-appro.'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Construire une carte indicateur
  Widget _buildIndicatorCard({
    required String title,
    required String value,
    required String description,
    required IconData icon,
    required Color color,
    required String interpretation,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Icon(icon, color: color, size: 18),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    interpretation,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Construire la vue en mode produits (tableau)
  Widget _buildProduitsView() {
    if (widget.mouvementsData.isEmpty ||
        widget.mouvementsData['produits'] == null) {
      return const Center(
        child: Text('Aucune donnée de produit disponible'),
      );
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
      return Center(
        child: Text('Aucun produit trouvé pour: "$_searchQuery"'),
      );
    }

    // Trier les produits
    produits.sort((a, b) {
      switch (_sortColumn) {
        case 'nom':
          return _sortAscending
              ? a['nom'].toString().compareTo(b['nom'].toString())
              : b['nom'].toString().compareTo(a['nom'].toString());
        case 'categorie':
          return _sortAscending
              ? a['categorie'].toString().compareTo(b['categorie'].toString())
              : b['categorie'].toString().compareTo(a['categorie'].toString());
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
        case 'variation':
          final variationA = (a['stockFinal']['quantite'] as num) -
              (a['stockInitial']['quantite'] as num);
          final variationB = (b['stockFinal']['quantite'] as num) -
              (b['stockInitial']['quantite'] as num);
          return _sortAscending
              ? variationA.compareTo(variationB)
              : variationB.compareTo(variationA);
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
        // Barre de recherche et filtres
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              _buildSearchBar(),
              const Spacer(),
              _buildColumnFilters(),
            ],
          ),
        ),

        // Tableau des produits
        Container(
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
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              // En-tête du tableau
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8)),
                ),
                child: Row(
                  children: [
                    // Colonne Produit
                    Expanded(
                      flex: 3,
                      child: _buildTableHeader('Produit', 'nom'),
                    ),

                    // Colonne Catégorie
                    Expanded(
                      flex: 2,
                      child: _buildTableHeader('Catégorie', 'categorie'),
                    ),

                    // Colonne Stock Initial
                    if (_showStockInitial)
                      Expanded(
                        flex: 2,
                        child:
                            _buildTableHeader('Stock Initial', 'stockInitial'),
                      ),

                    // Colonne Entrées
                    if (_showEntrees)
                      Expanded(
                        flex: 2,
                        child: _buildTableHeader('Entrées', 'entrees'),
                      ),

                    // Colonne Ventes
                    if (_showVentes)
                      Expanded(
                        flex: 2,
                        child: _buildTableHeader('Ventes', 'ventes'),
                      ),

                    // Colonne Transferts
                    if (_showTransferts)
                      Expanded(
                        flex: 2,
                        child: _buildTableHeader('Transferts', 'transferts'),
                      ),

                    // Colonne Ajustements
                    if (_showAjustements)
                      Expanded(
                        flex: 2,
                        child: _buildTableHeader('Ajustements', 'ajustements'),
                      ),

                    // Colonne Stock Final
                    if (_showStockFinal)
                      Expanded(
                        flex: 2,
                        child: _buildTableHeader('Stock Final', 'stockFinal'),
                      ),

                    // Colonne Variation
                    Expanded(
                      flex: 2,
                      child: _buildTableHeader('Variation', 'variation'),
                    ),
                  ],
                ),
              ),

              // Corps du tableau
              ...paginatedProduits.map<Widget>((produit) {
                final stockInitial = produit['stockInitial']['quantite'] as num;
                final stockFinal = produit['stockFinal']['quantite'] as num;
                final variation = stockFinal - stockInitial;
                final variationPct = stockInitial > 0
                    ? (variation / stockInitial * 100).toStringAsFixed(1) + '%'
                    : 'N/A';
                final variationColor = variation > 0
                    ? Colors.green
                    : (variation < 0 ? Colors.red : Colors.grey);

                return Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    border: Border(
                        bottom:
                            BorderSide(color: Colors.grey.withOpacity(0.2))),
                  ),
                  child: InkWell(
                    onTap: () {
                      if (widget.onProduitSelected != null) {
                        widget.onProduitSelected!(produit['id']);
                      }
                    },
                    child: Row(
                      children: [
                        // Colonne Produit
                        Expanded(
                          flex: 3,
                          child: Text(
                            produit['nom'],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // Colonne Catégorie
                        Expanded(
                          flex: 2,
                          child: Text(
                            produit['categorie'],
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // Colonne Stock Initial
                        if (_showStockInitial)
                          Expanded(
                            flex: 2,
                            child: Text(_formatNumber(stockInitial)),
                          ),

                        // Colonne Entrées
                        if (_showEntrees)
                          Expanded(
                            flex: 2,
                            child: Text(
                                _formatNumber(produit['entrees']['quantite'])),
                          ),

                        // Colonne Ventes
                        if (_showVentes)
                          Expanded(
                            flex: 2,
                            child: Text(
                                _formatNumber(produit['ventes']['quantite'])),
                          ),

                        // Colonne Transferts
                        if (_showTransferts)
                          Expanded(
                            flex: 2,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icon(Icons.arrow_downward,
                                    color: Colors.green, size: 14),
                                Text(_formatNumber(
                                    produit['transfertsEntrants']['quantite'])),
                                Text('/'),
                                Text(_formatNumber(
                                    produit['transfertsSortants']['quantite'])),
                                Icon(Icons.arrow_upward,
                                    color: Colors.red, size: 14),
                              ],
                            ),
                          ),

                        // Colonne Ajustements
                        if (_showAjustements)
                          Expanded(
                            flex: 2,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icon(Icons.add, color: Colors.green, size: 14),
                                Text(_formatNumber(
                                    produit['ajustements']['augmentations'])),
                                Text('/'),
                                Text(_formatNumber(
                                    produit['ajustements']['diminutions'])),
                                Icon(Icons.remove, color: Colors.red, size: 14),
                              ],
                            ),
                          ),

                        // Colonne Stock Final
                        if (_showStockFinal)
                          Expanded(
                            flex: 2,
                            child: Text(_formatNumber(stockFinal)),
                          ),

                        // Colonne Variation
                        Expanded(
                          flex: 2,
                          child: Row(
                            children: [
                              Icon(
                                variation > 0
                                    ? Icons.arrow_upward
                                    : (variation < 0
                                        ? Icons.arrow_downward
                                        : Icons.remove),
                                color: variationColor,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$variation ($variationPct)',
                                style: TextStyle(
                                  color: variationColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),

              // Pagination
              Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(8)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Affichage ${startIndex + 1} à ${endIndex} sur ${produits.length} produits',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _currentPage > 0
                              ? () => setState(() => _currentPage--)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                          tooltip: 'Page précédente',
                          color: AppColors.vert,
                        ),
                        Text(
                          'Page ${_currentPage + 1} sur $totalPages',
                          style: const TextStyle(fontSize: 12),
                        ),
                        IconButton(
                          onPressed: _currentPage < totalPages - 1
                              ? () => setState(() => _currentPage++)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                          tooltip: 'Page suivante',
                          color: AppColors.vert,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Construire un en-tête de tableau
  Widget _buildTableHeader(String title, String columnId) {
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
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          if (_sortColumn == columnId)
            Icon(
              _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
              size: 14,
              color: AppColors.vert,
            ),
        ],
      ),
    );
  }

  // Construire la vue en mode magasins
  Widget _buildMagasinsView() {
    if (widget.mouvementsData.isEmpty ||
        widget.mouvementsData['totauxParMagasin'] == null) {
      return const Center(
        child: Text('Aucune donnée de magasin disponible'),
      );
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
      return Center(
        child: Text('Aucun magasin trouvé pour: "$_searchQuery"'),
      );
    }

    return Column(
      children: [
        // Recherche
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              _buildSearchBar(),
              const Spacer(),
            ],
          ),
        ),

        // Grille des magasins
        GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 1.5,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: magasins.length,
          itemBuilder: (context, index) {
            final magasin = magasins[index];
            final stockInitial = magasin['stockInitial']['quantite'] as num;
            final stockFinal = magasin['stockFinal']['quantite'] as num;
            final variation = stockFinal - stockInitial;
            final variationPct = stockInitial > 0
                ? (variation / stockInitial * 100).toStringAsFixed(1) + '%'
                : 'N/A';

            // Calcul du taux de rotation
            final stockMoyen = (stockInitial + stockFinal) / 2;
            final ventes = magasin['ventes']['quantite'] as num;
            final tauxRotation = stockMoyen > 0 ? ventes / stockMoyen : 0;

            return InkWell(
              onTap: () {
                if (widget.onMagasinSelected != null) {
                  widget.onMagasinSelected!(magasin['magasinId']);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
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
                  border: Border.all(
                    color: widget.selectedMagasinId == magasin['magasinId']
                        ? AppColors.orange
                        : Colors.grey.withOpacity(0.2),
                    width: widget.selectedMagasinId == magasin['magasinId']
                        ? 2
                        : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            magasin['magasinNom'] ?? 'Magasin Sans Nom',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: tauxRotation > 2
                                ? Colors.green.withOpacity(0.1)
                                : (tauxRotation > 1
                                    ? Colors.orange.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'TR: ${tauxRotation.toStringAsFixed(1)}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: tauxRotation > 2
                                  ? Colors.green
                                  : (tauxRotation > 1
                                      ? Colors.orange
                                      : Colors.red),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Stock Initial',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatNumber(stockInitial),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  variation >= 0
                                      ? Icons.arrow_upward
                                      : Icons.arrow_downward,
                                  color: variation >= 0
                                      ? Colors.green
                                      : Colors.red,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  variationPct,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: variation >= 0
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ],
                            ),
                            const Icon(
                              Icons.arrow_forward,
                              color: Colors.grey,
                              size: 14,
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Stock Final',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _formatNumber(stockFinal),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildMagasinStat(
                          'Entrées',
                          _formatNumber(magasin['entrees']['quantite']),
                          Icons.arrow_downward,
                          Colors.green,
                        ),
                        _buildMagasinStat(
                          'Ventes',
                          _formatNumber(magasin['ventes']['quantite']),
                          Icons.shopping_cart,
                          Colors.red,
                        ),
                        _buildMagasinStat(
                          'Transferts',
                          '${_formatNumber(magasin['transfertsEntrants']['quantite'])}/${_formatNumber(magasin['transfertsSortants']['quantite'])}',
                          Icons.swap_horiz,
                          Colors.purple,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // Construire une statistique de magasin
  Widget _buildMagasinStat(
      String label, String value, IconData icon, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 12),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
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
          // En-tête du widget
          _buildHeader(),

          const SizedBox(height: 16),

          // Contenu selon le mode
          widget.isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              : _viewMode == 'resume'
                  ? _buildResumeView()
                  : _viewMode == 'produits'
                      ? _buildProduitsView()
                      : _buildMagasinsView(),
        ],
      ),
    );
  }
}
