import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ProductAnalysisWidget extends StatefulWidget {
  final Map<String, dynamic> produitsData;
  final double height;
  final bool isLoading;
  final bool compactMode; // Nouveau paramètre pour le mode mobile

  const ProductAnalysisWidget({
    Key? key,
    required this.produitsData,
    this.height = 400,
    this.isLoading = false,
    this.compactMode = false, // Par défaut en mode standard
  }) : super(key: key);

  @override
  State<ProductAnalysisWidget> createState() => _ProductAnalysisWidgetState();
}

class _ProductAnalysisWidgetState extends State<ProductAnalysisWidget> {
  // État pour gérer les onglets dans la version mobile
  int _currentTab = 0;
  final List<String> _tabs = ['Aperçu', 'Catégories', 'Stock critique', 'Top ventes'];

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return _buildLoadingState();
    }

    if (widget.produitsData.isEmpty) {
      return _buildEmptyState();
    }

    // Utiliser le mode approprié selon la configuration
    return widget.compactMode ? _buildCompactLayout() : _buildStandardLayout();
  }

  // Layout standard (tablette/desktop)
  Widget _buildStandardLayout() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analyse des Produits',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),

          // Statistiques générales des produits
          _buildStockOverview(),

          const SizedBox(height: 16),

          // Graphique de répartition des stocks par catégorie
          _buildStockDistributionChart(),

          const SizedBox(height: 16),

          // Tableau des produits critiques
          _buildCriticalStockTable(),

          const SizedBox(height: 16),

          // Tableau des produits les plus vendus
          _buildTopProductsTable(),
        ],
      ),
    );
  }

  // Layout compact pour mobile avec onglets
  Widget _buildCompactLayout() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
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
          // Titre et onglets
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Analyse des Produits',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.info_outline, size: 18),
                onPressed: () {
                  // Afficher des informations sur l'analyse des produits
                  _showInfoDialog(context);
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Onglets mobiles
          _buildMobileTabs(),
          
          const SizedBox(height: 12),
          
          // Contenu selon l'onglet sélectionné
          _buildSelectedTabContent(),
        ],
      ),
    );
  }

  // Onglets pour la version mobile
  Widget _buildMobileTabs() {
    return SizedBox(
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _tabs.length,
        itemBuilder: (context, index) {
          final isSelected = _currentTab == index;
          return GestureDetector(
            onTap: () {
              setState(() {
                _currentTab = index;
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.orange : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                _tabs[index],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : Colors.black87,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
  
  // Contenu selon l'onglet sélectionné
  Widget _buildSelectedTabContent() {
    switch (_currentTab) {
      case 0: // Aperçu
        return _buildMobileStockOverview();
      case 1: // Catégories
        return _buildMobileStockDistributionChart();
      case 2: // Stock critique
        return _buildMobileCriticalStockTable();
      case 3: // Top ventes
        return _buildMobileTopProductsTable();
      default:
        return const SizedBox.shrink();
    }
  }
  
  // Afficher la boîte de dialogue d'information
  void _showInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Analyse des Produits',
            style: TextStyle(
              color: AppColors.orange,
              fontSize: 16,
            ),
          ),
          content: const SingleChildScrollView(
            child: ListBody(
              children: [
                Text(
                  'Cette section présente une analyse détaillée de vos produits:',
                  style: TextStyle(fontSize: 14),
                ),
                SizedBox(height: 8),
                Text('• Aperçu du stock et sa valeur totale', style: TextStyle(fontSize: 13)),
                Text('• Répartition par catégorie', style: TextStyle(fontSize: 13)),
                Text('• Produits en stock critique', style: TextStyle(fontSize: 13)),
                Text('• Produits les plus vendus', style: TextStyle(fontSize: 13)),
                SizedBox(height: 12),
                Text(
                  'Un stock critique signifie que le niveau est en dessous du seuil critique défini pour ce produit.',
                  style: TextStyle(fontStyle: FontStyle.italic, fontSize: 13),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Fermer'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildLoadingState() {
    return Container(
      height: widget.compactMode ? 200 : widget.height,
      padding: EdgeInsets.all(widget.compactMode ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.compactMode ? 10 : 12),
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
            CircularProgressIndicator(
              color: AppColors.orange,
            ),
            SizedBox(height: widget.compactMode ? 12 : 16),
            Text(
              'Chargement des données produits...',
              style: TextStyle(
                color: Colors.grey,
                fontSize: widget.compactMode ? 12 : 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: widget.compactMode ? 200 : widget.height,
      padding: EdgeInsets.all(widget.compactMode ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(widget.compactMode ? 10 : 12),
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
          Text(
            'Analyse des Produits',
            style: TextStyle(
              fontSize: widget.compactMode ? 14 : 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF333333),
            ),
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: widget.compactMode ? 36 : 48,
                    color: Colors.grey,
                  ),
                  SizedBox(height: widget.compactMode ? 12 : 16),
                  Text(
                    'Aucune donnée disponible pour la période sélectionnée',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: widget.compactMode ? 12 : 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Version standard de l'aperçu du stock
  Widget _buildStockOverview() {
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    // Extraire les données totales du stock
    final nombreProduits = widget.produitsData['totaux']?['nombreProduits'] ?? 0;
    final valeurTotaleStock = widget.produitsData['totaux']?['valeurTotaleStock'] ?? 0;
    final nombreProduitsStockCritique =
        widget.produitsData['totaux']?['nombreProduitsStockCritique'] ?? 0;
    final nombreProduitsStockNul =
        widget.produitsData['totaux']?['nombreProduitsStockNul'] ?? 0;
    final pourcentageCritique =
        widget.produitsData['totaux']?['pourcentageCritique'] ?? '0%';

    return Row(
      children: [
        // Stats générales
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Valeur du stock',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                    Icon(Icons.inventory_2, size: 16, color: AppColors.orange),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${formatCurrency.format(valeurTotaleStock)} FCFA',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$nombreProduits produits au total',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Stocks critiques
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Stock critique',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                    const Icon(Icons.warning_amber,
                        size: 16, color: Color(0xFFFFB300)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$nombreProduitsStockCritique produits',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$pourcentageCritique du stock',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Stocks épuisés
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Stock épuisé',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                    const Icon(Icons.error_outline,
                        size: 16, color: Color(0xFFE57373)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$nombreProduitsStockNul produits',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Stock à 0',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Version mobile de l'aperçu du stock (onglet Aperçu)
  Widget _buildMobileStockOverview() {
    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    // Extraire les données totales du stock
    final nombreProduits = widget.produitsData['totaux']?['nombreProduits'] ?? 0;
    final valeurTotaleStock = widget.produitsData['totaux']?['valeurTotaleStock'] ?? 0;
    final nombreProduitsStockCritique =
        widget.produitsData['totaux']?['nombreProduitsStockCritique'] ?? 0;
    final nombreProduitsStockNul =
        widget.produitsData['totaux']?['nombreProduitsStockNul'] ?? 0;
    final pourcentageCritique =
        widget.produitsData['totaux']?['pourcentageCritique'] ?? '0%';

    return Column(
      children: [
        // Stats générales
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.inventory_2, size: 16, color: Colors.blue),
                  const SizedBox(width: 6),
                  const Text(
                    'Valeur totale du stock',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${formatCurrency.format(valeurTotaleStock)} FCFA',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$nombreProduits produits au total',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Ligne pour Stocks critiques et épuisés
        Row(
          children: [
            // Stocks critiques
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_amber,
                            size: 14, color: Color(0xFFFFB300)),
                        const SizedBox(width: 6),
                        const Text(
                          'Stock critique',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFFFB300),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$nombreProduitsStockCritique',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$pourcentageCritique du stock',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),

            // Stocks épuisés
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.error_outline,
                            size: 14, color: Color(0xFFE57373)),
                        const SizedBox(width: 6),
                        const Text(
                          'Stock épuisé',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFE57373),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$nombreProduitsStockNul',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'produits indisponibles',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStockDistributionChart() {
    // Récupérer les données de répartition par catégorie
    final stockParCategorie =
        widget.produitsData['graphiques']?['stockParCategorie'] ?? [];

    if (stockParCategorie.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: Text(
            'Aucune donnée de répartition disponible',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    // Préparer les données pour le graphique en camembert
    int totalSections = stockParCategorie.length;
    List<Color> sectionColors = [
      const Color(0xFF4B39EF),
      const Color(0xFF39D2C0),
      const Color(0xFFFFB300),
      const Color(0xFFE57373),
      const Color(0xFF66BB6A),
      const Color(0xFF9575CD),
      const Color(0xFF90A4AE),
      const Color(0xFFFFD54F),
      const Color(0xFF7986CB),
      const Color(0xFF4DD0E1),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Répartition du stock par catégorie',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: Row(
            children: [
              // Graphique en camembert
              Expanded(
                flex: 3,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                    sections: List.generate(
                      totalSections > 10 ? 10 : totalSections,
                      (index) {
                        final data = stockParCategorie[index];
                        return PieChartSectionData(
                          color: sectionColors[index % sectionColors.length],
                          value: (data['valeur'] as num).toDouble(),
                          title: '',
                          radius: 80,
                          titleStyle: const TextStyle(
                            fontSize: 0,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),

              // Légende
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16.0),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: totalSections > 10 ? 10 : totalSections,
                    itemBuilder: (context, index) {
                      final data = stockParCategorie[index];
                      final color = sectionColors[index % sectionColors.length];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                data['categorie'] ?? 'Non catégorisé',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black87,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              data['pourcentage'] ?? '0%',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Version mobile du graphique de répartition (onglet Catégories)
  Widget _buildMobileStockDistributionChart() {
    // Récupérer les données de répartition par catégorie
    final stockParCategorie =
        widget.produitsData['graphiques']?['stockParCategorie'] ?? [];

    if (stockParCategorie.isEmpty) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: Text(
            'Aucune donnée de répartition disponible',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ),
      );
    }

    // Préparer les données pour le graphique en camembert
    int totalSections = stockParCategorie.length;
    List<Color> sectionColors = [
      const Color(0xFF4B39EF),
      const Color(0xFF39D2C0),
      const Color(0xFFFFB300),
      const Color(0xFFE57373),
      const Color(0xFF66BB6A),
      const Color(0xFF9575CD),
      const Color(0xFF90A4AE),
      const Color(0xFFFFD54F),
      const Color(0xFF7986CB),
      const Color(0xFF4DD0E1),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Graphique en camembert - version plus petite pour mobile
        SizedBox(
          height: 160,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 30,
              sections: List.generate(
                totalSections > 8 ? 8 : totalSections,
                (index) {
                  final data = stockParCategorie[index];
                  return PieChartSectionData(
                    color: sectionColors[index % sectionColors.length],
                    value: (data['valeur'] as num).toDouble(),
                    title: '',
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 0,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        // Légende - version simplifiée pour mobile
        const SizedBox(height: 10),
        SizedBox(
          height: 130,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: totalSections > 8 ? 8 : totalSections,
            itemBuilder: (context, index) {
              final data = stockParCategorie[index];
              final color = sectionColors[index % sectionColors.length];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3.0),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        data['categorie'] ?? 'Non catégorisé',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black87,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      data['pourcentage'] ?? '0%',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        
        // Bouton pour voir toutes les catégories
        if (totalSections > 8)
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: () {
                // Afficher toutes les catégories dans une boîte de dialogue
                _showAllCategoriesDialog(context, stockParCategorie, sectionColors);
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Voir toutes les catégories (${stockParCategorie.length})',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.orange,
                ),
              ),
            ),
          ),
      ],
    );
  }
  
  // Boîte de dialogue pour afficher toutes les catégories
  void _showAllCategoriesDialog(BuildContext context, List<dynamic> categories, List<Color> colors) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Répartition par catégorie',
            style: TextStyle(
              color: AppColors.orange,
              fontSize: 16,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final data = categories[index];
                final color = colors[index % colors.length];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          data['categorie'] ?? 'Non catégorisé',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        data['pourcentage'] ?? '0%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Fermer'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildCriticalStockTable() {
    // Récupérer la liste des produits
    final produits = widget.produitsData['produits'] ?? [];

    // Filtrer pour ne garder que les produits critiques
    final produitsCritiques = (produits as List)
        .where((produit) => produit['estCritique'] == true)
        .take(5)
        .toList();

    if (produitsCritiques.isEmpty) {
      return const SizedBox(
        height: 50,
        child: Center(
          child: Text(
            'Aucun produit en stock critique',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Produits en stock critique',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[200]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DataTable(
            columnSpacing: 16,
            horizontalMargin: 12,
            columns: const [
              DataColumn(
                label: Text(
                  'Produit',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Stock',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Seuil critique',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Unité',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
            rows: produitsCritiques.map((produit) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      produit['nom'] ?? 'Inconnu',
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DataCell(
                    Text(
                      '${produit['stockActuel'] ?? 0}',
                      style: TextStyle(
                        fontSize: 12,
                        color: (produit['stockActuel'] == 0)
                            ? Colors.red
                            : Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      '${produit['stockCritique'] ?? 0}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  DataCell(
                    Text(
                      produit['unite'] ?? '',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // Version mobile du tableau des produits critiques (onglet Stock critique)
  Widget _buildMobileCriticalStockTable() {
    // Récupérer la liste des produits
    final produits = widget.produitsData['produits'] ?? [];

    // Filtrer pour ne garder que les produits critiques
    final produitsCritiques = (produits as List)
        .where((produit) => produit['estCritique'] == true)
        .take(10) // Montrer plus d'éléments si disponibles
        .toList();

    if (produitsCritiques.isEmpty) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 40,
                color: Colors.grey,
              ),
              SizedBox(height: 8),
              Text(
                'Aucun produit en stock critique',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    // Utiliser ListView pour les mobiles au lieu de DataTable
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: produitsCritiques.length,
          itemBuilder: (context, index) {
            final produit = produitsCritiques[index];
            final stockActuel = produit['stockActuel'] ?? 0;
            final stockCritique = produit['stockCritique'] ?? 0;
            final unite = produit['unite'] ?? '';
            
            final isStockZero = stockActuel == 0;
            
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: isStockZero ? Colors.red.shade200 : Colors.orange.shade200,
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isStockZero ? Icons.error_outline : Icons.warning_amber_outlined,
                          size: 14,
                          color: isStockZero ? Colors.red : Colors.orange,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            produit['nom'] ?? 'Inconnu',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Stock actuel: ',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                        Text(
                          '$stockActuel $unite',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isStockZero ? Colors.red : Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Seuil critique: ',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                        Text(
                          '$stockCritique $unite',
                          style: const TextStyle(
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        
        // Bouton pour voir tous les produits critiques
        if ((produits as List).where((produit) => produit['estCritique'] == true).length > 10)
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: () {
                // Afficher tous les produits critiques dans une boîte de dialogue
                _showAllCriticalProductsDialog(context, produits);
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Voir tous les produits critiques',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.orange,
                ),
              ),
            ),
          ),
      ],
    );
  }
  
  // Boîte de dialogue pour afficher tous les produits critiques
  void _showAllCriticalProductsDialog(BuildContext context, List<dynamic> produits) {
    final produitsCritiques = produits
        .where((produit) => produit['estCritique'] == true)
        .toList();
        
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Produits en stock critique',
            style: TextStyle(
              color: AppColors.orange,
              fontSize: 16,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 300, // Hauteur fixe pour la boîte de dialogue
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: produitsCritiques.length,
              itemBuilder: (context, index) {
                final produit = produitsCritiques[index];
                final stockActuel = produit['stockActuel'] ?? 0;
                final stockCritique = produit['stockCritique'] ?? 0;
                final unite = produit['unite'] ?? '';
                
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                  title: Text(
                    produit['nom'] ?? 'Inconnu',
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: Text(
                    'Stock: $stockActuel / Seuil: $stockCritique $unite',
                    style: const TextStyle(fontSize: 11),
                  ),
                  leading: Icon(
                    stockActuel == 0 ? Icons.error_outline : Icons.warning_amber_outlined,
                    size: 16,
                    color: stockActuel == 0 ? Colors.red : Colors.orange,
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Fermer'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopProductsTable() {
    // Récupérer les produits les plus vendus
    final topProduits = widget.produitsData['graphiques']?['topProduits'] ?? [];

    if (topProduits.isEmpty) {
      return const SizedBox(
        height: 50,
        child: Center(
          child: Text(
            'Aucune donnée sur les produits vendus',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Produits les plus vendus',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[200]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DataTable(
            columnSpacing: 16,
            horizontalMargin: 12,
            columns: const [
              DataColumn(
                label: Text(
                  'Produit',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'CA',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              DataColumn(
                label: Text(
                  'Part',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
            rows: (topProduits as List).map((produit) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      produit['nom'] ?? 'Inconnu',
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DataCell(
                    Text(
                      '${formatCurrency.format(produit['montant'] ?? 0)} FCFA',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      produit['pourcentage'] ?? '0%',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // Version mobile du tableau des produits les plus vendus (onglet Top ventes)
  Widget _buildMobileTopProductsTable() {
    // Récupérer les produits les plus vendus
    final topProduits = widget.produitsData['graphiques']?['topProduits'] ?? [];

    if (topProduits.isEmpty) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.bar_chart,
                size: 40,
                color: Colors.grey,
              ),
              SizedBox(height: 8),
              Text(
                'Aucune donnée sur les produits vendus',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    final formatCurrency =
        NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);

    // Couleurs pour le dégradé du top 5
    final List<Color> topColors = [
      Colors.green.shade600,
      Colors.green.shade500,
      Colors.green.shade400,
      Colors.green.shade300,
      Colors.green.shade200,
    ];

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: topProduits.length > 5 ? 5 : topProduits.length,
      itemBuilder: (context, index) {
        final produit = topProduits[index];
        final montant = produit['montant'] ?? 0;
        final pourcentage = produit['pourcentage'] ?? '0%';
        
        final color = index < topColors.length ? topColors[index] : Colors.green.shade200;
        
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '#${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        produit['nom'] ?? 'Inconnu',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Chiffre d\'affaires:',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      '${formatCurrency.format(montant)} FCFA',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Part des ventes:',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      pourcentage,
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}