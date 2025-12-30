import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/reporting_magasin_data/service_rapport_magasin.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/chart_sellers_performance.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/kpi_widget.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/sel_evolution_chart.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/tablet_product_history_widget.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/widget_ajustement_tablet.dart';
import 'package:gestion_apps/com%20un/models/reporting%20magasin/widget_product_analysis.dart';
import 'package:gestion_apps/com%20un/models/reporting_section_codes.dart/periode_selection_section.dart';
import 'package:gestion_apps/com%20un/models/reporting_section_codes.dart/printing_rapport_magasin.dart';
import 'package:gestion_apps/variable/couleur.dart';

class RedirectionStatistiquesTablet extends StatefulWidget {
  final String magasinId;
  const RedirectionStatistiquesTablet({super.key, required this.magasinId});

  @override
  State<RedirectionStatistiquesTablet> createState() =>
      _RedirectionStatistiquesTabletState();
}

class _RedirectionStatistiquesTabletState
    extends State<RedirectionStatistiquesTablet> {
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

  @override
  @override
  void initState() {
    super.initState();
    _chargeDonnees();
  }

  void _onPeriodChanged(DateTime startDate, DateTime endDate) {
    setState(() {
      _dateDebut = startDate;
      _dateFin = endDate;
    });
    _chargeDonnees();
  }

  // Méthode pour combiner les données de stock et de ventes
  Map<String, dynamic> _combineStockAndSalesData() {
    Map<String, dynamic> combinedData = Map<String, dynamic>.from(_stockData);

    // S'assurer que la structure graphiques existe
    if (!combinedData.containsKey('graphiques')) {
      combinedData['graphiques'] = {};
    }

    // Ajouter les produits les plus vendus depuis les données de ventes
    if (_ventesData.containsKey('graphiques') &&
        _ventesData['graphiques'] != null &&
        _ventesData['graphiques'].containsKey('topProduits')) {
      try {
        // Conversion sécurisée: vérifier que topProduits est une liste
        List<dynamic>? rawTopProducts =
            _ventesData['graphiques']['topProduits'];
        if (rawTopProducts != null) {
          List<Map<String, dynamic>> typedTopProducts = [];

          // Conversion explicite de chaque élément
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
      // Fallback si les données n'existent pas
      combinedData['graphiques']['topProduits'] = <Map<String, dynamic>>[];
    }

    return combinedData;
  }

  // Méthode pour traiter et normaliser les données de mouvements
  // Méthode pour traiter et normaliser les données de mouvements
  Map<String, dynamic> _processMovementData(Map<String, dynamic> rawData) {
    Map<String, dynamic> processedData = Map<String, dynamic>.from(rawData);

    // Calculer le taux de rotation si non présent
    if (!processedData.containsKey('tauxRotation')) {
      // Essayer de calculer le taux de rotation à partir des données disponibles
      if (_stockData.containsKey('totaux') &&
          _stockData['totaux'].containsKey('valeurTotaleStock') &&
          _ventesData.containsKey('totaux') &&
          _ventesData['totaux'].containsKey('montant')) {
        num valeurStock = _stockData['totaux']['valeurTotaleStock'] ?? 0;
        num totalVentes = _ventesData['totaux']['montant'] ?? 0;

        // Éviter la division par zéro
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

    // Assurer que les champs nécessaires existent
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
      // Traiter les transferts entrants
      if (processedData['transferts'].containsKey('entrants')) {
        List<dynamic> entrants = processedData['transferts']['entrants'];
        for (var i = 0; i < entrants.length; i++) {
          // Normaliser le nom du champ date
          if (entrants[i].containsKey('dateTransfert') &&
              !entrants[i].containsKey('date')) {
            entrants[i]['date'] = entrants[i]['dateTransfert'];
          }

          // Vérifier les deux champs possibles
          dynamic dateField =
              entrants[i]['date'] ?? entrants[i]['dateTransfert'];

          // Assurer que la date est un objet DateTime
          if (dateField != null && dateField is! DateTime) {
            try {
              // Si c'est un Timestamp Firestore
              if (dateField is Timestamp) {
                entrants[i]['date'] = dateField.toDate();
              }
              // Si c'est un Map avec des secondes (format sérialisé Firestore)
              else if (dateField is Map && dateField.containsKey('seconds')) {
                int seconds = dateField['seconds'];
                int nanoseconds = dateField['nanoseconds'] ?? 0;
                entrants[i]['date'] = DateTime.fromMillisecondsSinceEpoch(
                    seconds * 1000 + (nanoseconds ~/ 1000000));
              }
              // Si c'est une chaîne de caractères
              else if (dateField is String) {
                entrants[i]['date'] = DateTime.parse(dateField);
              }
            } catch (e) {
              print('Erreur lors de la conversion de la date entrant: $e');
              entrants[i]['date'] = DateTime.now(); // Date par défaut
            }
          }
        }
      }

      // Traiter les transferts sortants
      if (processedData['transferts'].containsKey('sortants')) {
        List<dynamic> sortants = processedData['transferts']['sortants'];
        for (var i = 0; i < sortants.length; i++) {
          // Normaliser le nom du champ date
          if (sortants[i].containsKey('dateTransfert') &&
              !sortants[i].containsKey('date')) {
            sortants[i]['date'] = sortants[i]['dateTransfert'];
          }

          // Vérifier les deux champs possibles
          dynamic dateField =
              sortants[i]['date'] ?? sortants[i]['dateTransfert'];

          // Assurer que la date est un objet DateTime
          if (dateField != null && dateField is! DateTime) {
            try {
              // Si c'est un Timestamp Firestore
              if (dateField is Timestamp) {
                sortants[i]['date'] = dateField.toDate();
              }
              // Si c'est un Map avec des secondes (format sérialisé Firestore)
              else if (dateField is Map && dateField.containsKey('seconds')) {
                int seconds = dateField['seconds'];
                int nanoseconds = dateField['nanoseconds'] ?? 0;
                sortants[i]['date'] = DateTime.fromMillisecondsSinceEpoch(
                    seconds * 1000 + (nanoseconds ~/ 1000000));
              }
              // Si c'est une chaîne de caractères
              else if (dateField is String) {
                sortants[i]['date'] = DateTime.parse(dateField);
              }
            } catch (e) {
              print('Erreur lors de la conversion de la date sortant: $e');
              sortants[i]['date'] = DateTime.now(); // Date par défaut
            }
          }
        }
      }
    }

    // Traiter les produits entrants et sortants également pour les dates
    if (processedData.containsKey('produits')) {
      if (processedData['produits'].containsKey('entrants')) {
        List<dynamic> produitsEntrants = processedData['produits']['entrants'];
        for (var produit in produitsEntrants) {
          if (produit.containsKey('transferts')) {
            List<dynamic> transferts = produit['transferts'];
            for (var transfert in transferts) {
              // Normaliser le nom du champ date
              if (transfert.containsKey('dateTransfert') &&
                  !transfert.containsKey('date')) {
                transfert['date'] = transfert['dateTransfert'];
              }

              dynamic dateField =
                  transfert['date'] ?? transfert['dateTransfert'];

              if (dateField != null && dateField is! DateTime) {
                try {
                  // Si c'est un Timestamp Firestore
                  if (dateField is Timestamp) {
                    transfert['date'] = dateField.toDate();
                  }
                  // Si c'est un Map avec des secondes (format sérialisé Firestore)
                  else if (dateField is Map &&
                      dateField.containsKey('seconds')) {
                    int seconds = dateField['seconds'];
                    int nanoseconds = dateField['nanoseconds'] ?? 0;
                    transfert['date'] = DateTime.fromMillisecondsSinceEpoch(
                        seconds * 1000 + (nanoseconds ~/ 1000000));
                  }
                  // Si c'est une chaîne de caractères
                  else if (dateField is String) {
                    transfert['date'] = DateTime.parse(dateField);
                  }
                } catch (e) {
                  print('Erreur conversion date produit entrant: $e');
                  transfert['date'] = DateTime.now();
                }
              }
            }
          }
        }
      }

      if (processedData['produits'].containsKey('sortants')) {
        List<dynamic> produitsSortants = processedData['produits']['sortants'];
        for (var produit in produitsSortants) {
          if (produit.containsKey('transferts')) {
            List<dynamic> transferts = produit['transferts'];
            for (var transfert in transferts) {
              // Normaliser le nom du champ date
              if (transfert.containsKey('dateTransfert') &&
                  !transfert.containsKey('date')) {
                transfert['date'] = transfert['dateTransfert'];
              }

              dynamic dateField =
                  transfert['date'] ?? transfert['dateTransfert'];

              if (dateField != null && dateField is! DateTime) {
                try {
                  // Si c'est un Timestamp Firestore
                  if (dateField is Timestamp) {
                    transfert['date'] = dateField.toDate();
                  }
                  // Si c'est un Map avec des secondes (format sérialisé Firestore)
                  else if (dateField is Map &&
                      dateField.containsKey('seconds')) {
                    int seconds = dateField['seconds'];
                    int nanoseconds = dateField['nanoseconds'] ?? 0;
                    transfert['date'] = DateTime.fromMillisecondsSinceEpoch(
                        seconds * 1000 + (nanoseconds ~/ 1000000));
                  }
                  // Si c'est une chaîne de caractères
                  else if (dateField is String) {
                    transfert['date'] = DateTime.parse(dateField);
                  }
                } catch (e) {
                  print('Erreur conversion date produit sortant: $e');
                  transfert['date'] = DateTime.now();
                }
              }
            }
          }
        }
      }
    }

    // Vérifier et standardiser les données source et destination
    _standardizeSourceAndDestinationFields(processedData);

    return processedData;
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

  // Mettez à jour la méthode _chargeDonnees()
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

          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      // Gestion d'erreur...
    }
  }

  void _imprimerRapport() {
    // Vérifier que les données sont chargées
    if (_isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Veuillez attendre le chargement des données')),
      );
      return;
    }

    // Récupérer les données historiques de stock si pas déjà fait
    _reportingService
        .getStockMagasinADate(
      magasinId: widget.magasinId,
      dateReference: _dateFin,
      dateDebut: _dateDebut,
    )
        .then((stockHistoriqueData) {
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
                stockHistoriqueData, // Nouvelles données historiques
            dateDebut: _dateDebut,
            dateFin: _dateFin,
            logoPath: 'assets/images/logo.png',
          ),
        ),
      );
    }).catchError((error) {
      // En cas d'erreur lors du chargement des données historiques
      print('Erreur lors du chargement des données historiques: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Erreur lors de la récupération des données historiques: $error'),
          backgroundColor: Colors.red,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.blanc,
        foregroundColor: Colors.orange,
        elevation: 0,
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
          : RefreshIndicator(
              onRefresh: _chargeDonnees,
              color: AppColors.orange,
              child: _buildDashboardContent(),
            ),
    );
  }

  Widget _buildDashboardContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Sélecteur de période
          PeriodSelectorWidget(
            initialStartDate: _dateDebut,
            initialEndDate: _dateFin,
            onPeriodChanged: _onPeriodChanged,
          ),

          const SizedBox(height: 16),

          // 2. Les KPI (si les données sont disponibles)
          if (_dashboardData.isNotEmpty && _dashboardData.containsKey('kpi'))
            KPIWidget(kpiData: _dashboardData['kpi'])
          else
            _buildEmptyKPIWidget(),

          const SizedBox(height: 16),

          TabletProductHistoricalAnalysisWidget(
            stockMagasinData: _stockMagasinADateData,
            mouvementsData: _mouvementsData, // Ajout des données de mouvements
            ventesData: _ventesData, // Ajout des données de ventes
            isLoading: _isLoading,
          ),
          const SizedBox(height: 16),

          // 3. Graphique d'évolution des ventes
          if (_dashboardData.isNotEmpty &&
              _dashboardData.containsKey('graphiques') &&
              _dashboardData['graphiques'].containsKey('evolutionVentes'))
            SalesEvolutionChart(
              ventesJournalieres: List<Map<String, dynamic>>.from(
                  _dashboardData['graphiques']['evolutionVentes']),
              height: 250,
            )
          else
            _buildEmptyChartWidget('Évolution des Ventes'),

          const SizedBox(height: 16),

          // 4. Widget d'analyse des produits - Utiliser les données combinées
          ProductAnalysisWidget(
            produitsData:
                _combineStockAndSalesData(), // Utiliser les données combinées
            isLoading: _isLoading,
          ),

          const SizedBox(height: 16),

          // 5. NOUVEAU: Widget de mouvement des produits

          StockAdjustmentsTabletWidget(
            ajustementsData: _ajustementsData,
            isLoading: _isLoading,
          ),

          const SizedBox(height: 16),
          // 6. Graphique des performances des vendeurs
          if (_dashboardData.isNotEmpty &&
              _dashboardData.containsKey('graphiques') &&
              _dashboardData['graphiques'].containsKey('performance'))
            SellerPerformanceChart(
              vendeursDonnees: List<Map<String, dynamic>>.from(
                  _dashboardData['graphiques']['performance']),
              height: 300,
            )
          else
            _buildEmptyChartWidget('Performance des Vendeurs'),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildEmptyKPIWidget() {
    return Container(
      padding: const EdgeInsets.all(16),
      height: 150,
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
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Indicateurs de Performance',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          SizedBox(height: 16),
          Center(
            child: Text(
              'Aucune donnée disponible pour la période sélectionnée',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChartWidget(String title) {
    return Container(
      height: 250,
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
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
                    size: 48,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucune donnée disponible pour la période sélectionnée',
                    style: TextStyle(color: Colors.grey),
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
