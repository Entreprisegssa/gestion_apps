import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class MobileProductHistoricalAnalysisWidget extends StatefulWidget {
  final Map<String, dynamic> stockMagasinData;
  final Map<String, dynamic> mouvementsData;
  final Map<String, dynamic> ventesData;
  final bool isLoading;

  const MobileProductHistoricalAnalysisWidget({
    Key? key,
    required this.stockMagasinData,
    required this.mouvementsData,
    required this.ventesData,
    required this.isLoading,
  }) : super(key: key);

  @override
  State<MobileProductHistoricalAnalysisWidget> createState() =>
      _MobileProductHistoricalAnalysisWidgetState();
}

class _MobileProductHistoricalAnalysisWidgetState
    extends State<MobileProductHistoricalAnalysisWidget> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _displayCount = 3; // Réduit pour les téléphones
  String _sortField = 'valeurStock';
  bool _isAscending = false;
  int _selectedTabIndex = 0; // Pour la navigation par onglets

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
      } else if (valueA is String && valueB is String) {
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

    // Utiliser GridView au lieu de Row pour l'affichage sur mobile
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: GridView.count(
        crossAxisCount: 2, // 2 éléments par ligne
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.5,
        children: [
          _buildKPICard('Entrées', _entreeCount, Icons.add_box, Colors.green),
          _buildKPICard(
              'Ventes', _venteCount, Icons.shopping_cart, Colors.blue),
          _buildKPICard('Transf. IN', _transfertEntrantCount,
              Icons.call_received, Colors.orange),
          _buildKPICard('Transf. OUT', _transfertSortantCount, Icons.call_made,
              Colors.red),
        ],
      ),
    );
  }

  Widget _buildKPICard(String title, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 4),
          Text(
            count.toString(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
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
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Analyse Historique',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              Text(
                '${_filteredProducts.length} produits',
                style: TextStyle(
                  fontSize: 12,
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
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          const SizedBox(height: 16),

          // Onglets pour la navigation mobile
          _buildTabBar(),
          const SizedBox(height: 16),

          // Contenu basé sur l'onglet sélectionné
          if (_selectedTabIndex == 0) ...[
            _buildKPISection(),
            const SizedBox(height: 16),
            _buildSearchBox(),
            const SizedBox(height: 16),
            _buildSortingControls(),
            const SizedBox(height: 16),
            // PAR
            SizedBox(
              height: 400, // ou une autre hauteur adaptée
              child: _buildProductCards(displayProducts),
            ),

            if (products.length > _displayCount)
              _buildShowMoreButton(products.length),
          ] else if (_selectedTabIndex == 1) ...[
            _buildSearchBox(),
            const SizedBox(height: 16),
            _buildSortingControls(),
            const SizedBox(height: 16),
            SizedBox(
              height: 400,
              child: _buildMobileProductTable(displayProducts),
            ),
            if (products.length > _displayCount)
              _buildShowMoreButton(products.length),
          ] else if (_selectedTabIndex == 2) ...[
            SizedBox(
              height: 400,
              child: _buildCAComparisonChart(displayProducts),
            )
          ],
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          _buildTabButton(0, 'Aperçu', Icons.dashboard),
          _buildTabButton(1, 'Détails', Icons.list),
          _buildTabButton(2, 'Graphiques', Icons.bar_chart),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _selectedTabIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.orange : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey[600],
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? Colors.white : Colors.grey[600],
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBox() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Rechercher un produit...',
        prefixIcon: const Icon(Icons.search, size: 20),
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        fillColor: Colors.grey[50],
        filled: true,
      ),
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
    );
  }

  Widget _buildSortingControls() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _sortField,
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down, size: 20),
                items: const [
                  DropdownMenuItem(
                      value: 'valeurStock',
                      child:
                          Text('Par valeur', style: TextStyle(fontSize: 13))),
                  DropdownMenuItem(
                      value: 'stockADate',
                      child:
                          Text('Par quantité', style: TextStyle(fontSize: 13))),
                  DropdownMenuItem(
                      value: 'nom',
                      child: Text('Par nom', style: TextStyle(fontSize: 13))),
                ],
                onChanged: (value) {
                  setState(() {
                    _sortField = value!;
                  });
                },
              ),
            ),
          ),
        ),
        IconButton(
          icon: Icon(_isAscending ? Icons.arrow_upward : Icons.arrow_downward,
              size: 20),
          onPressed: () {
            setState(() {
              _isAscending = !_isAscending;
            });
          },
        ),
      ],
    );
  }

  Widget _buildProductCards(List<Map<String, dynamic>> products) {
    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 42, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              'Aucun produit trouvé',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final mouvements = product['mouvementsPendant'] ?? {};

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icône du produit
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.inventory,
                        color: AppColors.orange,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Informations principales
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product['nom'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            product['reference'] ?? '',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 8),

                          // Stock et valeur
                          Row(
                            children: [
                              _buildInfoBadge(
                                'Stock',
                                '${product['stockADate'] ?? 0} ${product['unite'] ?? ''}',
                                product['estCritique'] == true
                                    ? Colors.red
                                    : Colors.blue,
                              ),
                              const SizedBox(width: 8),
                              _buildInfoBadge(
                                'Valeur',
                                '${(product['valeurStock'] ?? 0).toStringAsFixed(0)} F',
                                AppColors.orange,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Mouvements en version compacte
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildMouvementInfo('Entrées', mouvements['entrees'] ?? 0,
                        Icons.add_circle_outline, Colors.green),
                    _buildMouvementInfo('Ventes', mouvements['sorties'] ?? 0,
                        Icons.shopping_cart_outlined, Colors.blue),
                    _buildMouvementInfo(
                        'Transf.',
                        (mouvements['transfertsEntrants'] ?? 0) -
                            (mouvements['transfertsSortants'] ?? 0),
                        Icons.swap_horiz,
                        Colors.purple),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoBadge(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMouvementInfo(
      String label, num count, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 4),
        Text(
          count.toString(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileProductTable(List<Map<String, dynamic>> products) {
    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 42, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              'Aucun produit trouvé',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    // Version simplifiée du tableau pour mobile
    return ListView.builder(
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final mouvements = product['mouvementsPendant'] ?? {};

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ExpansionTile(
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product['nom'] ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  product['reference'] ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            subtitle: Row(
              children: [
                Text(
                  'Stock: ${product['stockADate'] ?? 0} ${product['unite'] ?? ''}',
                  style: TextStyle(
                    color: product['estCritique'] == true ? Colors.red : null,
                  ),
                ),
                const Spacer(),
                Text(
                  '${(product['valeurStock'] ?? 0).toStringAsFixed(0)} F',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    const Divider(height: 1),
                    const SizedBox(height: 12),

                    // Mouvements détaillés
                    _buildMobileDataRow('Entrées',
                        '${mouvements['entrees'] ?? 0} ${product['unite'] ?? ''}'),
                    _buildMobileDataRow('Ventes',
                        '${mouvements['sorties'] ?? 0} ${product['unite'] ?? ''}'),
                    _buildMobileDataRow('Transferts IN',
                        '${mouvements['transfertsEntrants'] ?? 0} ${product['unite'] ?? ''}'),
                    _buildMobileDataRow('Transferts OUT',
                        '${mouvements['transfertsSortants'] ?? 0} ${product['unite'] ?? ''}'),
                    _buildMobileDataRow('Ajustements +',
                        '${mouvements['ajustementsPositifs'] ?? 0} ${product['unite'] ?? ''}'),
                    _buildMobileDataRow('Ajustements -',
                        '${mouvements['ajustementsNegatifs'] ?? 0} ${product['unite'] ?? ''}'),
                    const Divider(height: 1),
                    const SizedBox(height: 8),

                    // Prix et valeur
                    _buildMobileDataRow('Prix Achat',
                        '${(product['prixAchat'] ?? 0).toStringAsFixed(0)} F'),
                    _buildMobileDataRow('Prix Vente',
                        '${(product['prixVente'] ?? 0).toStringAsFixed(0)} F'),
                    _buildMobileDataRow('Valeur Stock',
                        '${(product['valeurStock'] ?? 0).toStringAsFixed(0)} F',
                        isBold: true),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMobileDataRow(String label, String value,
      {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShowMoreButton(int totalCount) {
    return TextButton(
      onPressed: () {
        setState(() {
          _displayCount = _displayCount == 3 ? totalCount : 3;
        });
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _displayCount == 3 ? 'Voir plus' : 'Voir moins',
            style: TextStyle(color: AppColors.orange),
          ),
          Icon(
            _displayCount == 3
                ? Icons.keyboard_arrow_down
                : Icons.keyboard_arrow_up,
            color: AppColors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildCAComparisonChart(List<Map<String, dynamic>> products) {
    if (products.isEmpty) return const SizedBox.shrink();

    // Nombre réduit de produits pour mobile
    final maxProducts = 4;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chiffre d\'Affaires par Produit',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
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
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 150 * heightPercent,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        product['nom'] ?? '',
                        style: const TextStyle(fontSize: 9),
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

          // Légende supplémentaire pour clarification sur mobile
          if (products.length > 4) ...[
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Affichage des 4 produits avec le meilleur CA sur ${products.length}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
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
            const Text('Chargement...'),
          ],
        ),
      ),
    );
  }
}
