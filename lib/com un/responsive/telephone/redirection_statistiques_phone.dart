import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/reporting_magasin_data/service_rapport_magasin.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/chart_sellers_performance.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/kpi_widget.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/phone_product_history_widget.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/sel_evolution_chart.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/widget_ajustement_phone.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/widget_product_analysis.dart';
import 'package:gestion_apps/com%20un/models/reporting_section_codes.dart/periode_selection_section.dart';
import 'package:gestion_apps/com%20un/models/reporting_section_codes.dart/printing_rapport_magasin.dart';

import 'package:gestion_apps/variable/couleur.dart';

class RedirectionStatistiquesPhone extends StatefulWidget {
  final String magasinId;
  const RedirectionStatistiquesPhone({super.key, required this.magasinId});

  @override
  State<RedirectionStatistiquesPhone> createState() =>
      _RedirectionStatistiquesPhoneState();
}

class _RedirectionStatistiquesPhoneState
    extends State<RedirectionStatistiquesPhone>
    with SingleTickerProviderStateMixin {
  final ServiceReporting _reportingService = ServiceReporting();
  DateTime _dateDebut = DateTime.now().subtract(const Duration(days: 30));
  DateTime _dateFin = DateTime.now();
  bool _isLoading = true;
  Map<String, dynamic> _dashboardData = {};
  Map<String, dynamic> _stockData = {};
  Map<String, dynamic> _ventesData = {};
  Map<String, dynamic> _mouvementsData = {};
  OverlayEntry? _detailsOverlay;
  String? _selectedProductId;
  Map<String, dynamic> _ajustementsData = {};
  Map<String, dynamic> _historicalStockData = {}; // Ajout de la variable
  Map<String, dynamic> _stockMagasinADateData = {};

  // Ajout d'un TabController pour organiser le contenu
  late TabController _tabController;
  final List<String> _tabs = [
    'Résumé',
    'Produits',
    'Historique', // Nouvel onglet pour l'analyse historique
    'Ajustements'
  ];

  @override
  void initState() {
    super.initState();
    // Initialiser le TabController
    _tabController = TabController(length: _tabs.length, vsync: this);
    _chargeDonnees();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onPeriodChanged(DateTime startDate, DateTime endDate) {
    setState(() {
      _dateDebut = startDate;
      _dateFin = endDate;
    });
    _chargeDonnees();
  }

  void _onProductSelected(String productId) {
    setState(() {
      _selectedProductId = productId;
    });
  }

  // Méthode pour combiner les données de stock et de ventes
  Map<String, dynamic> _combineStockAndSalesData() {
    Map<String, dynamic> combinedData = Map<String, dynamic>.from(_stockData);

    if (!combinedData.containsKey('graphiques')) {
      combinedData['graphiques'] = {};
    }

    if (_ventesData.containsKey('graphiques') &&
        _ventesData['graphiques'] != null &&
        _ventesData['graphiques'].containsKey('topProduits')) {
      try {
        List<dynamic>? rawTopProducts =
            _ventesData['graphiques']['topProduits'];
        if (rawTopProducts != null) {
          List<Map<String, dynamic>> typedTopProducts = [];
          for (var item in rawTopProducts) {
            if (item is Map) {
              typedTopProducts.add(Map<String, dynamic>.from(item));
            }
          }
          combinedData['graphiques']['topProduits'] = typedTopProducts;
        } else {
          combinedData['graphiques']['topProduits'] = <Map<String, dynamic>>[];
        }
      } catch (e) {
        print('Erreur lors de la conversion des topProduits: $e');
        combinedData['graphiques']['topProduits'] = <Map<String, dynamic>>[];
      }
    } else {
      combinedData['graphiques']['topProduits'] = <Map<String, dynamic>>[];
    }

    return combinedData;
  }

  // Méthode pour traiter et normaliser les données de mouvements
  Map<String, dynamic> _processMovementData(Map<String, dynamic> rawData) {
    Map<String, dynamic> processedData = Map<String, dynamic>.from(rawData);

    if (!processedData.containsKey('tauxRotation')) {
      if (_stockData.containsKey('totaux') &&
          _stockData['totaux'].containsKey('valeurTotaleStock') &&
          _ventesData.containsKey('totaux') &&
          _ventesData['totaux'].containsKey('montant')) {
        num valeurStock = _stockData['totaux']['valeurTotaleStock'] ?? 0;
        num totalVentes = _ventesData['totaux']['montant'] ?? 0;

        if (valeurStock > 0) {
          processedData['tauxRotation'] =
              (totalVentes / valeurStock).toStringAsFixed(2);
        } else {
          processedData['tauxRotation'] = 'N/A';
        }
      } else {
        processedData['tauxRotation'] = 'N/A';
      }
    }

    if (!processedData.containsKey('produits')) {
      processedData['produits'] = {'entrants': [], 'sortants': []};
    }

    if (!processedData.containsKey('transferts')) {
      processedData['transferts'] = {'entrants': [], 'sortants': []};
    }

    if (!processedData.containsKey('totaux')) {
      processedData['totaux'] = {'entrants': 0, 'sortants': 0};
    }

    // Traiter les dates de transferts si nécessaire
    if (processedData.containsKey('transferts')) {
      _processTransferDates(processedData['transferts']);
    }

    // Traiter les produits entrants et sortants également pour les dates
    if (processedData.containsKey('produits')) {
      _processProductTransferDates(processedData['produits']);
    }

    // Vérifier et standardiser les données source et destination
    _standardizeSourceAndDestinationFields(processedData);

    return processedData;
  }

  // Méthode extraite pour traiter les dates de transferts
  void _processTransferDates(Map<String, dynamic> transferts) {
    // Traiter les transferts entrants
    if (transferts.containsKey('entrants')) {
      List<dynamic> entrants = transferts['entrants'];
      for (var transfert in entrants) {
        _processTransferDate(transfert);
      }
    }

    // Traiter les transferts sortants
    if (transferts.containsKey('sortants')) {
      List<dynamic> sortants = transferts['sortants'];
      for (var transfert in sortants) {
        _processTransferDate(transfert);
      }
    }
  }

  // Méthode pour traiter une date de transfert
  void _processTransferDate(Map<String, dynamic> transfert) {
    // Normaliser le nom du champ date
    if (transfert.containsKey('dateTransfert') &&
        !transfert.containsKey('date')) {
      transfert['date'] = transfert['dateTransfert'];
    }

    // Vérifier les deux champs possibles
    dynamic dateField = transfert['date'] ?? transfert['dateTransfert'];

    // Assurer que la date est un objet DateTime
    if (dateField != null && dateField is! DateTime) {
      try {
        // Convertir Timestamp en DateTime si nécessaire
        if (dateField is Map && dateField.containsKey('seconds')) {
          int seconds = dateField['seconds'];
          transfert['date'] =
              DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
        } else {
          transfert['date'] = DateTime.parse(dateField.toString());
        }
      } catch (e) {
        print('Erreur lors de la conversion de la date: $e');
        transfert['date'] = DateTime.now(); // Date par défaut
      }
    }
  }

  // Méthode pour traiter les dates des transferts de produits
  void _processProductTransferDates(Map<String, dynamic> produits) {
    // Traiter les produits entrants
    if (produits.containsKey('entrants')) {
      List<dynamic> produitsEntrants = produits['entrants'];
      for (var produit in produitsEntrants) {
        if (produit.containsKey('transferts')) {
          for (var transfert in produit['transferts']) {
            _processTransferDate(transfert);
          }
        }
      }
    }

    // Traiter les produits sortants
    if (produits.containsKey('sortants')) {
      List<dynamic> produitsSortants = produits['sortants'];
      for (var produit in produitsSortants) {
        if (produit.containsKey('transferts')) {
          for (var transfert in produit['transferts']) {
            _processTransferDate(transfert);
          }
        }
      }
    }
  }

  // Méthode pour standardiser les champs source et destination
  void _standardizeSourceAndDestinationFields(Map<String, dynamic> data) {
    // Traiter les transferts
    if (data.containsKey('transferts')) {
      // Traiter les transferts entrants
      if (data['transferts'].containsKey('entrants')) {
        List<dynamic> entrants = data['transferts']['entrants'];
        for (var transfert in entrants) {
          _standardizeSourceField(transfert);
          _standardizeDestinationField(transfert);
        }
      }

      // Traiter les transferts sortants
      if (data['transferts'].containsKey('sortants')) {
        List<dynamic> sortants = data['transferts']['sortants'];
        for (var transfert in sortants) {
          _standardizeSourceField(transfert);
          _standardizeDestinationField(transfert);
        }
      }
    }

    // Traiter les produits
    if (data.containsKey('produits')) {
      // Traiter les produits entrants
      if (data['produits'].containsKey('entrants')) {
        for (var produit in data['produits']['entrants']) {
          if (produit.containsKey('transferts')) {
            for (var transfert in produit['transferts']) {
              _standardizeSourceField(transfert);
              _standardizeDestinationField(transfert);
            }
          }
        }
      }

      // Traiter les produits sortants
      if (data['produits'].containsKey('sortants')) {
        for (var produit in data['produits']['sortants']) {
          if (produit.containsKey('transferts')) {
            for (var transfert in produit['transferts']) {
              _standardizeSourceField(transfert);
              _standardizeDestinationField(transfert);
            }
          }
        }
      }
    }
  }

  void _standardizeSourceField(Map<String, dynamic> transfert) {
    if (transfert.containsKey('magasinSource')) {
      var source = transfert['magasinSource'];
      if (source is Map && source.containsKey('nom')) {
        // Déjà au bon format
      } else if (source is String) {
        // Convertir en format Map
        transfert['magasinSource'] = {'nom': source};
      } else if (source == null) {
        transfert['magasinSource'] = {'nom': 'Inconnu'};
      }
    } else if (transfert.containsKey('fournisseur')) {
      // Créer un champ magasinSource à partir du fournisseur
      transfert['magasinSource'] = {
        'nom': transfert['fournisseur'] ?? 'Inconnu'
      };
    } else {
      transfert['magasinSource'] = {'nom': 'Inconnu'};
    }
  }

  void _standardizeDestinationField(Map<String, dynamic> transfert) {
    if (transfert.containsKey('magasinDestinataire')) {
      var destination = transfert['magasinDestinataire'];
      if (destination is Map && destination.containsKey('nom')) {
        // Déjà au bon format
      } else if (destination is String) {
        // Convertir en format Map
        transfert['magasinDestinataire'] = {'nom': destination};
      } else if (destination == null) {
        transfert['magasinDestinataire'] = {'nom': 'Vente'};
      }
    } else {
      transfert['magasinDestinataire'] = {'nom': 'Vente'};
    }
  }

  // Méthode pour charger toutes les données nécessaires
  Future<void> _chargeDonnees() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Utiliser Future.wait pour charger toutes les données en parallèle
      final results = await Future.wait([
        // Données existantes
        _reportingService.getTableauBordMagasin(
          magasinId: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
        ),
        _reportingService.getReportingStock(
          magasinId: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
        ),
        _reportingService.getReportingVentes(
          magasinId: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
        ),
        _reportingService.getReportingTransferts(
          magasinId: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
          entrants: true,
          sortants: true,
        ),
        _reportingService.getReportingAjustements(
          magasinId: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
        ),

        // NOUVELLE REQUÊTE pour les données historiques des produits
        _reportingService.getStockMagasinADate(
          magasinId: widget.magasinId,
          dateReference:
              _dateFin, // Nous utilisons la date de fin comme référence
          dateDebut: _dateDebut,
        ),
      ]);

      if (mounted) {
        // Traiter les données comme avant...
        Map<String, dynamic> rawMovementData =
            results[3]['success'] ? results[3]['donnees'] ?? {} : {};
        Map<String, dynamic> processedMovementData =
            _processMovementData(rawMovementData);

        setState(() {
          _dashboardData =
              results[0]['success'] ? results[0]['donnees'] ?? {} : {};
          _stockData = results[1]['success'] ? results[1]['donnees'] ?? {} : {};
          _ventesData =
              results[2]['success'] ? results[2]['donnees'] ?? {} : {};
          _mouvementsData = processedMovementData;
          _ajustementsData =
              results[4]['success'] ? results[4]['donnees'] ?? {} : {};

          // NOUVELLE DONNÉE pour l'analyse historique
          _stockMagasinADateData = results[5]['success'] ? results[5] : {};

          // DEBUG - Vérifier les données reçues
          print('DEBUG - Stock magasin data success: ${results[5]['success']}');
          print('DEBUG - Stock magasin data: $_stockMagasinADateData');
          if (_stockMagasinADateData.isNotEmpty &&
              _stockMagasinADateData.containsKey('donnees')) {
            print(
                'DEBUG - Produits count: ${_stockMagasinADateData['donnees']['produits']?.length ?? 0}');
          }

          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _imprimerRapport() {
    // Vérifier que les données sont chargées
    if (_isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez attendre le chargement des données'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImprimerPdfStatistiques(
          dashboardData: _dashboardData,
          ventesData: _ventesData,
          stockData: _stockData,
          mouvementsData: _mouvementsData,
          ajustementsData: _ajustementsData,
          stockMagasinADateData:
              _stockMagasinADateData, // Ajout des données historiques
          dateDebut: _dateDebut,
          dateFin: _dateFin,
          logoPath: 'assets/images/logo.png',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.blanc,
        foregroundColor: Colors.orange,
        elevation: 2,
        title: const Text(
          'Statistiques',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        bottom: _isLoading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4.0),
                child: LinearProgressIndicator(
                  backgroundColor: Colors.orange.withOpacity(0.3),
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
                ),
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _chargeDonnees,
            tooltip: 'Actualiser les données',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _imprimerRapport,
            tooltip: 'Télécharger le rapport',
          ),
        ],
      ),
      backgroundColor: const Color(0xFFF5F5F5),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: AppColors.orange,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Chargement des données...',
                    style: TextStyle(color: AppColors.orange),
                  ),
                ],
              ),
            )
          : _buildDashboardContent(),
    );
  }

  Widget _buildDashboardContent() {
    return Column(
      children: [
        // 1. Sélecteur de période - version compacte pour mobile
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: PeriodSelectorWidget(
            initialStartDate: _dateDebut,
            initialEndDate: _dateFin,
            onPeriodChanged: _onPeriodChanged,
            compactMode:
                true, // Ajouter cette propriété au widget PeriodSelector
          ),
        ),

        // 2. TabBar pour la navigation
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            tabs: _tabs.map((String tab) {
              return Tab(
                text: tab,
              );
            }).toList(),
            labelColor: AppColors.orange,
            unselectedLabelColor: Colors.grey,
            indicatorColor: AppColors.orange,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            unselectedLabelStyle: const TextStyle(fontSize: 12),
          ),
        ),

        // 3. TabBarView pour le contenu
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Onglet 1: Résumé
              RefreshIndicator(
                onRefresh: _chargeDonnees,
                color: AppColors.orange,
                child: _buildSummaryTab(),
              ),

              // Onglet 2: Produits
              RefreshIndicator(
                onRefresh: _chargeDonnees,
                color: AppColors.orange,
                child: _buildProductsTab(),
              ),

              // Onglet 3: Historique (NOUVEAU)
              RefreshIndicator(
                onRefresh: _chargeDonnees,
                color: AppColors.orange,
                child: _buildHistoricalTab(),
              ),

              // Onglet 4: Ajustements
              RefreshIndicator(
                onRefresh: _chargeDonnees,
                color: AppColors.orange,
                child: _buildAdjustmentsTab(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Onglet Résumé avec KPI et graphique d'évolution des ventes
  Widget _buildSummaryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // KPI
          if (_dashboardData.isNotEmpty && _dashboardData.containsKey('kpi'))
            KPIWidget(
              kpiData: _dashboardData['kpi'],
            )
          else
            _buildEmptyKPIWidget(),

          const SizedBox(height: 16),

          // Graphique d'évolution des ventes
          if (_dashboardData.isNotEmpty &&
              _dashboardData.containsKey('graphiques') &&
              _dashboardData['graphiques'].containsKey('evolutionVentes'))
            SalesEvolutionChart(
              ventesJournalieres: List<Map<String, dynamic>>.from(
                  _dashboardData['graphiques']['evolutionVentes']),
              height: 200, // Hauteur réduite pour mobile
            )
          else
            _buildEmptyChartWidget('Évolution des Ventes'),

          const SizedBox(height: 16),

          // Graphique des performances des vendeurs
          if (_dashboardData.isNotEmpty &&
              _dashboardData.containsKey('graphiques') &&
              _dashboardData['graphiques'].containsKey('performance'))
            SellerPerformanceChart(
              vendeursDonnees: List<Map<String, dynamic>>.from(
                  _dashboardData['graphiques']['performance']),
              height: 250, // Hauteur réduite pour mobile
            )
          else
            _buildEmptyChartWidget('Performance des Vendeurs'),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // Onglet Produits avec analyse des produits
  Widget _buildProductsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductAnalysisWidget(
            produitsData: _combineStockAndSalesData(),
            isLoading: _isLoading,
            compactMode: true, // Ajouter ce mode compact au widget
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // NOUVEL onglet pour l'analyse historique des produits
  Widget _buildHistoricalTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MobileProductHistoricalAnalysisWidget(
            stockMagasinData: _stockMagasinADateData,
            mouvementsData: _mouvementsData,
            ventesData: _ventesData,
            isLoading: _isLoading,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // Onglet Ajustements avec ajustements de stock
  Widget _buildAdjustmentsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StockAdjustmentsMobileWidget(
            ajustementsData: _ajustementsData,
            isLoading: _isLoading,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildEmptyKPIWidget() {
    return Container(
      padding: const EdgeInsets.all(12),
      height: 120, // Hauteur réduite pour mobile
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
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Indicateurs de Performance',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          SizedBox(height: 16),
          Center(
            child: Text(
              'Aucune donnée disponible pour la période sélectionnée',
              style: TextStyle(color: Colors.grey, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChartWidget(String title) {
    return Container(
      height: 180, // Hauteur réduite pour mobile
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bar_chart,
                    size: 36, // Icône plus petite pour mobile
                    color: Colors.grey,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Aucune donnée disponible',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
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
}
