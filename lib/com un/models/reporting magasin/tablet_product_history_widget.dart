import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class TabletProductHistoricalAnalysisWidget  extends StatefulWidget {
  final Map<String, dynamic> stockMagasinData;
  final Map<String, dynamic> mouvementsData;
  final Map<String, dynamic> ventesData;
  final bool isLoading;

  const TabletProductHistoricalAnalysisWidget({
    Key? key,
    required this.stockMagasinData,
    required this.mouvementsData,
    required this.ventesData,
    required this.isLoading,
  }) : super(key: key);

  @override
  State<TabletProductHistoricalAnalysisWidget> createState() =>
      _TabletProductHistoricalAnalysisWidgetState();
}

class _TabletProductHistoricalAnalysisWidgetState
    extends State<TabletProductHistoricalAnalysisWidget> {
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

  Widget _buildKPISection(BuildContext context) {
    bool hasData = _entreeCount > 0 ||
        _venteCount > 0 ||
        _transfertEntrantCount > 0 ||
        _transfertSortantCount > 0;

    if (!hasData) return const SizedBox();

    // Utiliser Wrap au lieu de Row pour mieux s'adapter à différentes tailles d'écran
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Si l'écran est suffisamment large, utilisez Row, sinon Wrap
          final isWide = constraints.maxWidth > 600;
          
          if (isWide) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildKPICard('Entrées Stock', _entreeCount, Icons.add_box, Colors.green),
                _buildKPICard('Ventes', _venteCount, Icons.shopping_cart, Colors.blue),
                _buildKPICard('Transferts IN', _transfertEntrantCount, Icons.call_received, Colors.orange),
                _buildKPICard('Transferts OUT', _transfertSortantCount, Icons.call_made, Colors.red),
              ],
            );
          } else {
            return Wrap(
              alignment: WrapAlignment.spaceAround,
              spacing: 16,
              runSpacing: 16,
              children: [
                _buildKPICard('Entrées Stock', _entreeCount, Icons.add_box, Colors.green),
                _buildKPICard('Ventes', _venteCount, Icons.shopping_cart, Colors.blue),
                _buildKPICard('Transferts IN', _transfertEntrantCount, Icons.call_received, Colors.orange),
                _buildKPICard('Transferts OUT', _transfertSortantCount, Icons.call_made, Colors.red),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildKPICard(String title, int count, IconData icon, Color color) {
    return Container(
      width: 100,
      padding: const EdgeInsets.all(8),
      child: Column(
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
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= 768;
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section KPI
              _buildKPISection(context),
              const SizedBox(height: 16),

              _buildHeader(),
              const SizedBox(height: 16),
              _buildSearchAndSort(isTablet),
              const SizedBox(height: 20),
              
              // Table des produits avec défilement contrôlé
              SizedBox(
                height: 400,
                child: _buildProductTable(displayProducts, isTablet)),
              
              if (products.length > _displayCount)
                _buildShowMoreButton(products.length),
              const SizedBox(height: 20),
              
              // Section graphique redimensionnable
              SizedBox(
                height: 300,
                child: _buildCAComparisonChart(displayProducts, isTablet),
              ),
            ],
          );
        }
      ),
    );
  }

  Widget _buildSearchAndSort(bool isTablet) {
    // Si mode tablette, afficher en ligne, sinon empiler verticalement
    if (isTablet) {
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
    } else {
      // Mode vertical pour petits écrans
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButton<String>(
                    isExpanded: true,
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
          ),
        ],
      );
    }
  }

  Widget _buildProductTable(List<Map<String, dynamic>> products, bool isTablet) {
    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Aucun produit trouvé',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // En-têtes de colonnes fixes
        Container(
          color: AppColors.orange.withOpacity(0.1),
          child: Row(
            children: [
              _buildTableHeader('Produit', 2, isTablet),
              _buildTableHeader('Stock', 1, isTablet),
              _buildTableHeader('Vendus', 1, isTablet),
              _buildTableHeader('Entrées', 1, isTablet),
              if (isTablet) ...[
                _buildTableHeader('Sorties', 1, isTablet),
                _buildTableHeader('Transf. IN', 1, isTablet),
                _buildTableHeader('Transf. OUT', 1, isTablet),
                _buildTableHeader('Ajust. +', 1, isTablet),
                _buildTableHeader('Ajust. -', 1, isTablet),
              ],
              _buildTableHeader('Valeur', 1, isTablet),
            ],
          ),
        ),
        
        // Lignes de tableau avec défilement
        Expanded(
          child: ListView.builder(
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              final mouvements = product['mouvementsPendant'] ?? {};
              
              return Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey[200]!),
                  ),
                ),
                child: Row(
                  children: [
                    // Nom du produit
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product['nom'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              product['reference'] ?? '',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    // Stock
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: _buildStockCell(
                          product['stockADate'] ?? 0, 
                          product['estCritique'] ?? false
                        ),
                      ),
                    ),
                    
                    // Vendus
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text('${mouvements['sorties'] ?? 0} ${product['unite'] ?? ''}'),
                      ),
                    ),
                    
                    // Entrées
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text('${mouvements['entrees'] ?? 0} ${product['unite'] ?? ''}'),
                      ),
                    ),
                    
                    // Colonnes supplémentaires pour tablettes
                    if (isTablet) ...[
                      // Sorties
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text('${mouvements['sorties'] ?? 0} ${product['unite'] ?? ''}'),
                        ),
                      ),
                      
                      // Transferts IN
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            '${mouvements['transfertsEntrants'] ?? 0} ${product['unite'] ?? ''}',
                            style: TextStyle(color: Colors.green[700]),
                          ),
                        ),
                      ),
                      
                      // Transferts OUT
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            '${mouvements['transfertsSortants'] ?? 0} ${product['unite'] ?? ''}',
                            style: TextStyle(color: Colors.red[700]),
                          ),
                        ),
                      ),
                      
                      // Ajustements +
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            '${mouvements['ajustementsPositifs'] ?? 0} ${product['unite'] ?? ''}',
                            style: TextStyle(color: Colors.green[700]),
                          ),
                        ),
                      ),
                      
                      // Ajustements -
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            '${mouvements['ajustementsNegatifs'] ?? 0} ${product['unite'] ?? ''}',
                            style: TextStyle(color: Colors.red[700]),
                          ),
                        ),
                      ),
                    ],
                    
                    // Valeur stock
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          '${(product['valeurStock'] ?? 0).toStringAsFixed(0)} F',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTableHeader(String title, int flex, bool isTablet) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: isTablet ? 14 : 12,
          ),
        ),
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

  Widget _buildCAComparisonChart(List<Map<String, dynamic>> products, bool isTablet) {
    if (products.isEmpty) return const SizedBox.shrink();

    final maxProducts = isTablet ? 7 : 4;

    return Container(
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
              children: products.take(maxProducts).map((product) {
                final mouvements = product['mouvementsPendant'] ?? {};
                final sorties = (mouvements['sorties'] ?? 0) as num;
                final prixVente = (product['prixVente'] ?? 0) as num;
                final ca = sorties * prixVente;

                final maxCA = products.take(maxProducts).map((p) {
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
                        style: TextStyle(fontSize: isTablet ? 12 : 10),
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