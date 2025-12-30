import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';

class StockAnalysisWidget extends StatefulWidget {
  final Map<String, dynamic> tableauBordData;

  const StockAnalysisWidget({
    Key? key,
    required this.tableauBordData,
  }) : super(key: key);

  @override
  State<StockAnalysisWidget> createState() => _StockAnalysisWidgetState();
}

class _StockAnalysisWidgetState extends State<StockAnalysisWidget> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    // Vérifier si les données sont disponibles
    if (!widget.tableauBordData.containsKey('donnees') ||
        !widget.tableauBordData['donnees'].containsKey('alertes')) {
      return _buildNoDataWidget();
    }

    final Map<String, dynamic> alertes = widget.tableauBordData['donnees']['alertes'];
    final List<dynamic> produitsCritiques = alertes['produitsCritiques'] ?? [];
    
    // Récupérer les graphiques stock par catégorie si disponible
    List<dynamic> stockParCategorie = [];
    if (widget.tableauBordData['donnees'].containsKey('graphiques') &&
        widget.tableauBordData['donnees']['graphiques'].containsKey('repartitionStock')) {
      stockParCategorie = widget.tableauBordData['donnees']['graphiques']['repartitionStock'];
    }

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
          // En-tête du widget
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Analyse des Stocks',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red.shade400),
                    const SizedBox(width: 4),
                    Text(
                      '${alertes['stockCritique'] ?? 0} produits critiques',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // TabBar pour différentes vues
          TabBar(
            controller: _tabController,
            labelColor: AppColors.orange,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppColors.orange,
            tabs: const [
              Tab(icon: Icon(Icons.warning), text: 'Alertes'),
              Tab(icon: Icon(Icons.pie_chart), text: 'Répartition'),
              Tab(icon: Icon(Icons.trending_down), text: 'À Réapprovisionner'),
            ],
          ),
          const SizedBox(height: 16),

          // Contenu selon l'onglet sélectionné
          SizedBox(
            height: 500, // Hauteur fixe pour le contenu
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAlertesStock(alertes),
                _buildRepartitionStock(stockParCategorie),
                _buildProduitsAReapprovisionner(produitsCritiques),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertesStock(Map<String, dynamic> alertes) {
    // Informations des alertes
    final int stockCritique = alertes['stockCritique'] ?? 0;
    final int stockNul = alertes['stockNul'] ?? 0;
    final List<dynamic> produitsCritiques = alertes['produitsCritiques'] ?? [];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cartes d'informations
        Row(
          children: [
            Expanded(
              child: _buildAlertCard(
                title: 'Stock Critique',
                value: stockCritique.toString(),
                icon: Icons.arrow_circle_down,
                color: Colors.orange,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildAlertCard(
                title: 'Stock Nul (Rupture)',
                value: stockNul.toString(),
                icon: Icons.remove_circle_outline,
                color: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Graphique circulaire de distribution des alertes
        if (stockCritique > 0) _buildAlertDistribution(stockCritique, stockNul),
        
        const SizedBox(height: 16),
        
        // Liste des produits en alerte
        const Text(
          'Produits en alerte prioritaires',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        
        Expanded(
          child: produitsCritiques.isEmpty 
            ? Center(
                child: Text(
                  'Aucun produit en alerte',
                  style: TextStyle(color: Colors.grey[500], fontSize: 14),
                ),
              )
            : ListView.builder(
                itemCount: produitsCritiques.length,
                itemBuilder: (context, index) {
                  final produit = produitsCritiques[index];
                  final bool estEnRupture = (produit['stockTotal'] as num?) == 0;
                  
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: estEnRupture ? Colors.red.shade50 : Colors.orange.shade50,
                    child: ListTile(
                      leading: Icon(
                        estEnRupture 
                            ? Icons.remove_circle_outline 
                            : Icons.arrow_circle_down,
                        color: estEnRupture ? Colors.red : Colors.orange,
                      ),
                      title: Text(
                        produit['nom'] ?? 'Produit inconnu',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Stock: ${produit['stockTotal'] ?? 0} ${produit['unite'] ?? ''}'),
                          if (produit.containsKey('valeurTotale'))
                            Text(
                              'Valeur: ${NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(produit['valeurTotale'])} F',
                              style: const TextStyle(fontSize: 12),
                            ),
                        ],
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: estEnRupture ? Colors.red : Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          estEnRupture ? 'RUPTURE' : 'CRITIQUE',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
        ),
      ],
    );
  }

  Widget _buildAlertCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildAlertDistribution(int stockCritique, int stockNul) {
    // Calculer le nombre de produits en alerte mais pas en rupture
    final int stockCritiqueUniquement = stockCritique - stockNul;
    
    return SizedBox(
      height: 180,
      child: Row(
        children: [
          // Graphique
          Expanded(
            flex: 2,
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(
                    value: stockCritiqueUniquement.toDouble(),
                    title: '${((stockCritiqueUniquement / stockCritique) * 100).toStringAsFixed(0)}%',
                    color: Colors.orange,
                    radius: 80,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  PieChartSectionData(
                    value: stockNul.toDouble(),
                    title: '${((stockNul / stockCritique) * 100).toStringAsFixed(0)}%',
                    color: Colors.red,
                    radius: 80,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
                sectionsSpace: 2,
                centerSpaceRadius: 30,
              ),
            ),
          ),
          
          // Légende
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Distribution des alertes',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: Colors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$stockCritiqueUniquement produits en stock critique',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$stockNul produits en rupture de stock',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  if (stockCritique > 0) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Les produits en rupture nécessitent un réapprovisionnement immédiat',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRepartitionStock(List<dynamic> stockParCategorie) {
    if (stockParCategorie.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Données de répartition de stock non disponibles',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }
    
    // Formatter pour les montants
    final formatCurrency = NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    
    // Calculer le total pour les pourcentages
    num totalStock = stockParCategorie.fold(0, (sum, cat) => sum + (cat['valeur'] as num));
    
    // Préparer les données pour le graphique
    List<PieChartSectionData> sections = [];
    List<Color> colors = [
      AppColors.orange,
      Colors.blue.shade400,
      Colors.green.shade400,
      Colors.purple.shade400,
      Colors.red.shade400,
      Colors.teal.shade400,
      Colors.amber.shade600,
      Colors.indigo.shade400,
      Colors.pink.shade400,
      Colors.lime.shade600,
    ];
    
    for (int i = 0; i < stockParCategorie.length; i++) {
      final categorie = stockParCategorie[i];
      final double value = (categorie['valeur'] as num).toDouble();
      final double percentage = totalStock > 0 ? (value / totalStock * 100) : 0;
      
      sections.add(
        PieChartSectionData(
          color: i < colors.length ? colors[i] : Colors.grey,
          value: value,
          title: percentage > 5 ? '${percentage.toStringAsFixed(1)}%' : '',
          radius: 100,
          titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }
    
    return Row(
      children: [
        // Graphique en secteurs
        Expanded(
          flex: 3,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 30,
              sections: sections,
              pieTouchData: PieTouchData(
                touchCallback: (FlTouchEvent event, pieTouchResponse) {
                  // Gérer les interactions si nécessaire
                },
              ),
            ),
          ),
        ),

        // Légende et détails
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Répartition par catégorie',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Valeur totale: ${formatCurrency.format(totalStock)} F',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    itemCount: stockParCategorie.length,
                    itemBuilder: (context, index) {
                      final categorie = stockParCategorie[index];
                      final color = index < colors.length ? colors[index] : Colors.grey;
                      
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
                                categorie['categorie'] as String? ?? 'Inconnu',
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              categorie['pourcentage'] as String? ?? '0%',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProduitsAReapprovisionner(List<dynamic> produitsCritiques) {
    // Formatter pour les montants
    final formatCurrency = NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    
    // Si aucun produit critique, afficher un message
    if (produitsCritiques.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, size: 48, color: Colors.green[400]),
            const SizedBox(height: 16),
            Text(
              'Aucun produit à réapprovisionner',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }
    
    // Créer une copie et trier par criticité (stock nul d'abord, puis stock faible)
    List<dynamic> produitsTries = List.from(produitsCritiques);
    produitsTries.sort((a, b) {
      final stockA = a['stockTotal'] as num? ?? 0;
      final stockB = b['stockTotal'] as num? ?? 0;
      
      // Si l'un est à 0 et l'autre non, le 0 vient en premier
      if (stockA == 0 && stockB > 0) return -1;
      if (stockB == 0 && stockA > 0) return 1;
      
      // Sinon, trier par stock croissant
      return stockA.compareTo(stockB);
    });
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Liste de réapprovisionnement',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                // Fonction à implémenter pour exporter la liste
              },
              icon: const Icon(Icons.download, size: 16),
              label: const Text('Exporter', style: TextStyle(fontSize: 12)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                textStyle: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        
        // Tableau des produits à réapprovisionner
        Expanded(
          child: SingleChildScrollView(
            child: DataTable(
              columnSpacing: 16,
              headingRowColor: MaterialStateProperty.all(Colors.grey[100]),
              dataRowMaxHeight: 64,
              columns: const [
                DataColumn(label: Text('Produit', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Stock', style: TextStyle(fontWeight: FontWeight.bold)), numeric: true),
                DataColumn(label: Text('Valeur', style: TextStyle(fontWeight: FontWeight.bold)), numeric: true),
                DataColumn(label: Text('Statut', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: produitsTries.map((produit) {
                final bool estEnRupture = (produit['stockTotal'] as num?) == 0;
                
                return DataRow(
                  color: MaterialStateProperty.resolveWith<Color?>(
                    (Set<MaterialState> states) {
                      return estEnRupture ? Colors.red.shade50 : null;
                    },
                  ),
                  cells: [
                    DataCell(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            produit['nom'] ?? 'Produit inconnu',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (produit.containsKey('categorie') && produit['categorie'] != null)
                            Text(
                              produit['categorie'],
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                              ),
                            ),
                        ],
                      ),
                    ),
                    DataCell(
                      Text(
                        '${produit['stockTotal'] ?? 0} ${produit['unite'] ?? ''}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: estEnRupture ? Colors.red : null,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        formatCurrency.format(produit['valeurTotale'] ?? 0) + ' F',
                      ),
                    ),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: estEnRupture ? Colors.red : Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          estEnRupture ? 'RUPTURE' : 'CRITIQUE',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
        
        // Note informative en bas
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: Colors.grey.shade700),
              const SizedBox(width: 8),
              Expanded(
                child: const Text(
                  'Cette liste est générée en fonction des seuils de stock critique définis pour chaque produit',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNoDataWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Aucune donnée de stock disponible',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}