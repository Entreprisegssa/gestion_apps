import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class MouvementsProduitsTabletWidget extends StatefulWidget {
  final Map<String, dynamic> mouvementsData;
  final bool isLoading;
  final Function? onRefresh;
  final Function(String)? onMagasinSelected;
  final Function(String)? onProduitSelected;
  final String? selectedMagasinId;

  const MouvementsProduitsTabletWidget({
    Key? key,
    required this.mouvementsData,
    this.isLoading = false,
    this.onRefresh,
    this.onMagasinSelected,
    this.onProduitSelected,
    this.selectedMagasinId,
  }) : super(key: key);

  @override
  State<MouvementsProduitsTabletWidget> createState() =>
      _MouvementsProduitsTabletWidgetState();
}

class _MouvementsProduitsTabletWidgetState
    extends State<MouvementsProduitsTabletWidget> {
  // États du widget - simplifiés
  String _viewMode = 'resume';
  String _sortColumn = 'nom';
  bool _sortAscending = true;
  TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _currentPage = 0;
  int _rowsPerPage = 15;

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
    return NumberFormat.decimalPattern('fr').format(value);
  }

  // Formatage des valeurs monétaires
  String _formatCurrency(num? value) {
    if (value == null) return '-';
    return NumberFormat.currency(locale: 'fr', symbol: 'F', decimalDigits: 0)
        .format(value);
  }

  // Variation entre deux valeurs
  Widget _buildVariation(num initial, num final1) {
    if (initial == 0) return const Text('N/A');

    final variation = final1 - initial;
    final percentage = (variation / initial * 100).toStringAsFixed(1);
    final color = variation >= 0 ? Colors.green : Colors.red;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          variation >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
          color: color,
          size: 12,
        ),
        const SizedBox(width: 4),
        Text(
          '$percentage%',
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  // Header simplifié
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Mouvements de Stock',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: _buildModeButton('Résumé', 'resume')),
            const SizedBox(width: 8),
            Expanded(child: _buildModeButton('Produits', 'produits')),
            const SizedBox(width: 8),
            Expanded(child: _buildModeButton('Magasins', 'magasins')),
          ],
        ),
      ],
    );
  }

  // Bouton de mode simplifié
  Widget _buildModeButton(String label, String mode) {
    final isSelected = _viewMode == mode;
    return Container(
      height: 50,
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

  // Barre de recherche simplifiée
  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(25),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 16),
        decoration: const InputDecoration(
          hintText: 'Rechercher...',
          prefixIcon: Icon(Icons.search),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 20),
        ),
      ),
    );
  }

  // Vue Résumé simplifiée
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
      child: Column(
        children: [
          // KPIs principaux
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
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  title: 'Entrées',
                  value: entrees,
                  subValue:
                      _formatCurrency(totauxGlobaux['entrees']?['valeur'] ?? 0),
                  icon: Icons.add_box,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  title: 'Ventes',
                  value: ventes,
                  subValue:
                      _formatCurrency(totauxGlobaux['ventes']?['valeur'] ?? 0),
                  icon: Icons.shopping_cart,
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 12),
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

          const SizedBox(height: 20),

          // Graphique de flux simplifié
          Container(
            height: 300,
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
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Flux de Stock',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Row(
                    children: [
                      // Graphique à barres
                      Expanded(
                        flex: 3,
                        child: _buildSimpleBarChart(totauxGlobaux),
                      ),

                      // Comparaison stock
                      Expanded(
                        flex: 1,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildStockComparisonCard(
                              title: 'Stock Initial',
                              value: stockInitial,
                              color: Colors.blue,
                            ),
                            const Icon(Icons.arrow_downward,
                                color: Colors.grey),
                            _buildStockComparisonCard(
                              title: 'Stock Final',
                              value: stockFinal,
                              color: Colors.teal,
                              showVariation: true,
                              initialValue: stockInitial,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Carte KPI simplifiée
  Widget _buildKpiCard({
    required String title,
    required num value,
    required String subValue,
    required IconData icon,
    required Color color,
  }) {
    return Container(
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
              Icon(icon, color: color),
            ],
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _formatNumber(value),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            subValue,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  // Graphique à barres simplifié
  Widget _buildSimpleBarChart(Map<String, dynamic> totaux) {
    final entrees = totaux['entrees']?['quantite'] ?? 0;
    final ventes = totaux['ventes']?['quantite'] ?? 0;
    final transfertsEntrants = totaux['transfertsEntrants']?['quantite'] ?? 0;
    final transfertsSortants = totaux['transfertsSortants']?['quantite'] ?? 0;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.center,
        barTouchData: BarTouchData(enabled: true),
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
                  child: Text(text, style: const TextStyle(fontSize: 12)),
                );
              },
              reservedSize: 30,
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
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(show: true),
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
          width: 16,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(4),
          ),
        ),
      ],
    );
  }

  // Carte de comparaison de stock
  Widget _buildStockComparisonCard({
    required String title,
    required num value,
    required Color color,
    bool showVariation = false,
    num? initialValue,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(vertical: 8),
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
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _formatNumber(value),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          if (showVariation && initialValue != null)
            _buildVariation(initialValue.toDouble(), value.toDouble()),
        ],
      ),
    );
  }

  // Vue Produits simplifiée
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
        // Barre de recherche
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildSearchBar(),
        ),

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
                      Expanded(
                        flex: 2,
                        child:
                            _buildTableHeader('Stock Initial', 'stockInitial'),
                      ),
                      // Colonne Entrées
                      Expanded(
                        flex: 2,
                        child: _buildTableHeader('Entrées', 'entrees'),
                      ),
                      // Colonne Ventes
                      Expanded(
                        flex: 2,
                        child: _buildTableHeader('Ventes', 'ventes'),
                      ),
                      // Colonne Stock Final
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

                      return Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color:
                              index % 2 == 0 ? Colors.white : Colors.grey[50],
                          border: Border(
                              bottom: BorderSide(
                                  color: Colors.grey.withOpacity(0.2))),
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
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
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
                              Expanded(
                                flex: 2,
                                child: Text(_formatNumber(stockInitial)),
                              ),
                              // Colonne Entrées
                              Expanded(
                                flex: 2,
                                child: Text(_formatNumber(
                                    produit['entrees']['quantite'])),
                              ),
                              // Colonne Ventes
                              Expanded(
                                flex: 2,
                                child: Text(_formatNumber(
                                    produit['ventes']['quantite'])),
                              ),
                              // Colonne Stock Final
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
                                      '$variationPct',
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
                    },
                  ),
                ),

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
                        style: const TextStyle(fontSize: 10),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: _currentPage > 0
                                ? () => setState(() => _currentPage--)
                                : null,
                            icon: const Icon(Icons.chevron_left),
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
        ),
      ],
    );
  }

  // En-tête du tableau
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

  // Vue Magasins simplifiée
  // Modifier le GridView dans _buildMagasinsView pour utiliser une liste à la place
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

    return Column(
      children: [
        // Recherche
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildSearchBar(),
        ),

        // Liste des magasins au lieu d'une grille
        Expanded(
          child: ListView.builder(
            itemCount: magasins.length,
            itemBuilder: (context, index) {
              return _buildMagasinCard(magasins[index]);
            },
          ),
        ),
      ],
    );
  }

  // Carte de magasin
  Widget _buildMagasinCard(Map<String, dynamic> magasin) {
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
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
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
        child: SizedBox(
          height: 50, // Hauteur réduite
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween, // Pour distribuer l'espace
              children: [
                // Nom du magasin (à gauche)
                SizedBox(
                  width: 90,
                  child: Text(
                    magasin['magasinNom'] ?? 'Magasin Sans Nom',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                // Taux de rotation (près du nom)
                Container(
                  width: 40,
                  padding: EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'TR:${tauxRotation.toStringAsFixed(1)}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                // Stock Initial (centre-gauche)
                Text(
                  _formatNumber(stockInitial),
                  style: TextStyle(fontSize: 11),
                ),

                // Variation (centre)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                  decoration: BoxDecoration(
                    color: variation >= 0
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        variation >= 0
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                        color: variation >= 0 ? Colors.green : Colors.red,
                        size: 9,
                      ),
                      Text(
                        variationPct,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: variation >= 0 ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),

                // Stock Final (centre-droit)
                Text(
                  _formatNumber(stockFinal),
                  style: TextStyle(fontSize: 11),
                ),

                // Entrées (près de la droite)
                _buildMicroStat(
                  'E',
                  _formatNumber(magasin['entrees']['quantite']),
                  Colors.green,
                ),

                // Ventes (près de la droite)
                _buildMicroStat(
                  'V',
                  _formatNumber(magasin['ventes']['quantite']),
                  Colors.red,
                ),

                // Transferts (à droite)
                _buildMicroStat(
                  'T',
                  '${_formatNumber(magasin['transfertsEntrants']['quantite'])}\n${_formatNumber(magasin['transfertsSortants']['quantite'])}',
                  Colors.purple,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

// Un nouveau widget plus compact pour les statistiques
  Widget _buildMicroStat(String label, String value, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 1),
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
          value,
          style: TextStyle(
            fontSize: 9,
          ),
          overflow: TextOverflow.ellipsis,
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

          const SizedBox(height: 16),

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
        ],
      ),
    );
  }
}
