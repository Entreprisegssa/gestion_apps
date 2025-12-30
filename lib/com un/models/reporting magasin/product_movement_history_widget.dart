import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ProductHistoricalAnalysisWidget extends StatefulWidget {
  final Map<String, dynamic> stockMagasinData;
  final Map<String, dynamic> mouvementsData;
  final Map<String, dynamic> ventesData;
  final bool isLoading;

  const ProductHistoricalAnalysisWidget({
    Key? key,
    required this.stockMagasinData,
    required this.mouvementsData,
    required this.ventesData,
    required this.isLoading,
  }) : super(key: key);

  @override
  State<ProductHistoricalAnalysisWidget> createState() =>
      _ProductHistoricalAnalysisWidgetState();
}

class _ProductHistoricalAnalysisWidgetState
    extends State<ProductHistoricalAnalysisWidget> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _displayCount = 5;
  String _sortField = 'valeurStock';
  bool _isAscending = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _entreeCount {
    if (widget.stockMagasinData.isEmpty) return 0;

    int count = 0;
    if (widget.stockMagasinData.containsKey('donnees') &&
        widget.stockMagasinData['donnees'] is Map &&
        widget.stockMagasinData['donnees'].containsKey('produits')) {
      var produits = widget.stockMagasinData['donnees']['produits'] as List;
      for (var produit in produits) {
        if (produit is Map &&
            produit.containsKey('details') &&
            produit['details'] is Map &&
            produit['details'].containsKey('entrees') &&
            produit['details']['entrees'] is List) {
          // Compter le nombre d'entrées, pas la quantité
          var entrees = produit['details']['entrees'] as List;
          count += entrees.length;
        }
      }
    }
    return count;
  }

  int get _venteCount {
    if (widget.ventesData.isEmpty) return 0;

    if (widget.ventesData.containsKey('detailsVentes') &&
        widget.ventesData['detailsVentes'] is List) {
      return (widget.ventesData['detailsVentes'] as List).length;
    }
    return 0;
  }

  int get _transfertEntrantCount {
    if (widget.mouvementsData.isEmpty) return 0;

    if (widget.mouvementsData.containsKey('transferts') &&
        widget.mouvementsData['transferts'] is Map &&
        widget.mouvementsData['transferts'].containsKey('entrants') &&
        widget.mouvementsData['transferts']['entrants'] is List) {
      return (widget.mouvementsData['transferts']['entrants'] as List).length;
    }
    return 0;
  }

  int get _transfertSortantCount {
    if (widget.mouvementsData.isEmpty) return 0;

    if (widget.mouvementsData.containsKey('transferts') &&
        widget.mouvementsData['transferts'] is Map &&
        widget.mouvementsData['transferts'].containsKey('sortants') &&
        widget.mouvementsData['transferts']['sortants'] is List) {
      return (widget.mouvementsData['transferts']['sortants'] as List).length;
    }
    return 0;
  }

  List<Map<String, dynamic>> get _filteredProducts {
    if (widget.stockMagasinData.isEmpty) return [];
    if (!widget.stockMagasinData.containsKey('donnees')) return [];

    final data = widget.stockMagasinData['donnees'];
    if (data == null || !data.containsKey('produits')) return [];

    List<Map<String, dynamic>> products =
        List<Map<String, dynamic>>.from(data['produits'] ?? []);

    // Filtrer par recherche
    if (_searchQuery.isNotEmpty) {
      products = products.where((product) {
        final nom = product['nom']?.toString().toLowerCase() ?? '';
        final reference = product['reference']?.toString().toLowerCase() ?? '';
        return nom.contains(_searchQuery.toLowerCase()) ||
            reference.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Trier les produits
    products.sort((a, b) {
      var valueA = a[_sortField] ?? 0;
      var valueB = b[_sortField] ?? 0;

      if (valueA is num && valueB is num) {
        return _isAscending
            ? valueA.compareTo(valueB)
            : valueB.compareTo(valueA);
      }
      return 0;
    });

    return products;
  }

  Widget _buildKPISection() {
    bool hasData = _entreeCount > 0 ||
        _venteCount > 0 ||
        _transfertEntrantCount > 0 ||
        _transfertSortantCount > 0;

    if (!hasData) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildKPICard(
              'Entrées Stock', _entreeCount, Icons.add_box, Colors.green),
          _buildKPICard(
              'Ventes', _venteCount, Icons.shopping_cart, Colors.blue),
          _buildKPICard('Transferts IN', _transfertEntrantCount,
              Icons.call_received, Colors.orange),
          _buildKPICard('Transferts OUT', _transfertSortantCount,
              Icons.call_made, Colors.red),
        ],
      ),
    );
  }

  Widget _buildKPICard(String title, int count, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          count.toString(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Analyse Historique des Produits',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            Text(
              '${_filteredProducts.length} produits au total',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return _buildLoadingState();
    }

    final products = _filteredProducts;
    final displayProducts = products.take(_displayCount).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section KPI
          _buildKPISection(),
          const SizedBox(height: 16),

          _buildHeader(),
          const SizedBox(height: 16),
          _buildSearchAndSort(),
          const SizedBox(height: 20),
          _buildProductTable(displayProducts),
          if (products.length > _displayCount)
            _buildShowMoreButton(products.length),
          const SizedBox(height: 20),
          _buildCAComparisonChart(displayProducts),
        ],
      ),
    );
  }

  Widget _buildSearchAndSort() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Rechercher un produit...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              fillColor: Colors.grey[50],
              filled: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
        ),
        const SizedBox(width: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButton<String>(
            value: _sortField,
            underline: Container(),
            items: const [
              DropdownMenuItem(
                  value: 'valeurStock', child: Text('Valeur Stock')),
              DropdownMenuItem(value: 'stockADate', child: Text('Quantité')),
              DropdownMenuItem(value: 'nom', child: Text('Nom')),
            ],
            onChanged: (value) {
              setState(() {
                _sortField = value!;
              });
            },
          ),
        ),
        IconButton(
          icon: Icon(_isAscending ? Icons.arrow_upward : Icons.arrow_downward),
          onPressed: () {
            setState(() {
              _isAscending = !_isAscending;
            });
          },
        ),
      ],
    );
  }

  Widget _buildProductTable(List<Map<String, dynamic>> products) {
    if (products.isEmpty) {
      return Center(
        child: Column(
          children: [
            Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Aucun produit trouvé',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            // Debug information
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.grey[100],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Debug Info:'),
                  Text(
                      'Raw data: ${widget.stockMagasinData.containsKey('donnees') ? 'Contains data' : 'No data'}'),
                  if (widget.stockMagasinData.containsKey('donnees'))
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Products: ${widget.stockMagasinData['donnees']['produits']?.length ?? 'null'}'),
                        Text(
                            'Totaux.nombreProduits: ${widget.stockMagasinData['donnees']['totaux']['nombreProduits'] ?? 'null'}'),
                        Text(
                            'Mouvements: ${widget.stockMagasinData['donnees']['mouvementsPendant'] != null ? 'Present' : 'Null'}'),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor:
            MaterialStateProperty.all(AppColors.orange.withOpacity(0.1)),
        columns: const [
          DataColumn(
              label: Text('Produit',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Stock Actuel',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Vendus',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Entrées',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Sorties',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Transf. IN',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Transf. OUT',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Ajust. +',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Ajust. -',
                  style: TextStyle(fontWeight: FontWeight.bold))),
          DataColumn(
              label: Text('Valeur Stock',
                  style: TextStyle(fontWeight: FontWeight.bold))),
        ],
        rows: products.map((product) {
          final mouvements = product['mouvementsPendant'] ?? {};

          return DataRow(
            cells: [
              DataCell(Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    product['nom'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    product['reference'] ?? '',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              )),
              DataCell(_buildStockCell(
                  product['stockADate'] ?? 0, product['estCritique'] ?? false)),
              DataCell(Text(
                  '${mouvements['sorties'] ?? 0} ${product['unite'] ?? ''}')),
              DataCell(Text(
                  '${mouvements['entrees'] ?? 0} ${product['unite'] ?? ''}')),
              DataCell(Text(
                  '${mouvements['sorties'] ?? 0} ${product['unite'] ?? ''}')),
              DataCell(Text(
                '${mouvements['transfertsEntrants'] ?? 0} ${product['unite'] ?? ''}',
                style: TextStyle(color: Colors.green[700]),
              )),
              DataCell(Text(
                '${mouvements['transfertsSortants'] ?? 0} ${product['unite'] ?? ''}',
                style: TextStyle(color: Colors.red[700]),
              )),
              DataCell(Text(
                '${mouvements['ajustementsPositifs'] ?? 0} ${product['unite'] ?? ''}',
                style: TextStyle(color: Colors.green[700]),
              )),
              DataCell(Text(
                '${mouvements['ajustementsNegatifs'] ?? 0} ${product['unite'] ?? ''}',
                style: TextStyle(color: Colors.red[700]),
              )),
              DataCell(Text(
                '${(product['valeurStock'] ?? 0).toStringAsFixed(0)} F',
                style: const TextStyle(fontWeight: FontWeight.bold),
              )),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStockCell(num stock, bool isCritical) {
    return Row(
      children: [
        Text(
          '$stock',
          style: TextStyle(
            color: isCritical ? Colors.red : null,
            fontWeight: isCritical ? FontWeight.bold : null,
          ),
        ),
        if (isCritical) ...[
          const SizedBox(width: 4),
          Icon(Icons.warning, size: 16, color: Colors.red[700]),
        ],
      ],
    );
  }

  Widget _buildShowMoreButton(int totalCount) {
    return Center(
      child: TextButton(
        onPressed: () {
          setState(() {
            _displayCount = _displayCount == 5 ? totalCount : 5;
          });
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _displayCount == 5 ? 'Voir plus' : 'Voir moins',
              style: TextStyle(color: AppColors.orange),
            ),
            Icon(
              _displayCount == 5
                  ? Icons.keyboard_arrow_down
                  : Icons.keyboard_arrow_up,
              color: AppColors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCAComparisonChart(List<Map<String, dynamic>> products) {
    if (products.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comparaison du Chiffre d\'Affaires par Produit',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: products.take(5).map((product) {
                final mouvements = product['mouvementsPendant'] ?? {};
                final sorties = (mouvements['sorties'] ?? 0) as num;
                final prixVente = (product['prixVente'] ?? 0) as num;
                final ca = sorties * prixVente;

                final maxCA = products.take(5).map((p) {
                  final m = p['mouvementsPendant'] ?? {};
                  return ((m['sorties'] ?? 0) as num) *
                      ((p['prixVente'] ?? 0) as num);
                }).reduce((a, b) => a > b ? a : b);

                final heightPercent = maxCA > 0 ? (ca / maxCA) : 0.0;

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${ca.toStringAsFixed(0)}F',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 150 * heightPercent,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        product['nom'] ?? '',
                        style: const TextStyle(fontSize: 10),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.orange),
            const SizedBox(height: 16),
            const Text('Chargement des données produits...'),
          ],
        ),
      ),
    );
  }
}
