import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/optimizi_periode_selectir.dart';
import 'package:gestion_apps/com%20un/models/optimisz%20global%20entrepris%20widget/evolutions_de_vente_entreprise.dart';
import 'package:gestion_apps/com%20un/models/optimisz%20global%20entrepris%20widget/kpi_entreprise_widget.dart';
import 'package:gestion_apps/com%20un/models/optimisz%20global%20entrepris%20widget/magasin_performance_widget.dart';
import 'package:gestion_apps/com%20un/models/optimisz%20global%20entrepris%20widget/mouvement_produit_entreprise.dart';
import 'package:gestion_apps/com%20un/models/optimisz%20global%20entrepris%20widget/performance_vendeur_entreprise.dart';
import 'package:gestion_apps/com%20un/models/optimisz%20global%20entrepris%20widget/print_rapport.dart';

import 'package:gestion_apps/variable/couleur.dart';

class AdminDashboardOrdi extends StatefulWidget {
  const AdminDashboardOrdi({super.key});

  @override
  State<AdminDashboardOrdi> createState() => _AdminDashboardOrdiState();
}

class _AdminDashboardOrdiState extends State<AdminDashboardOrdi> {
  String _selectedPeriodType = 'last_30_days';
  final ServiceReportingOptimiseNew _reportingService =
      ServiceReportingOptimiseNew();
  Map<String, dynamic> _rapportGlobal = {};
  Map<String, dynamic> _rapportPrecedent = {};
  bool _isLoading = true;
  Map<String, dynamic> _mouvementsStock = {};
  bool _isLoadingMouvements = true;
  String? _selectedMagasinId; // Pour la vue par magasin

  @override
  void initState() {
    super.initState();
    _loadGlobalReports();
    
  }

  // Méthode dédiée pour charger uniquement les mouvements de stock
  Future<void> _loadMouvementsStock({bool forceRefresh = false}) async {
    setState(() {
      _isLoadingMouvements = true;
    });

    try {
      final mouvements = await _reportingService.getMouvementsStock(
        periodeType: _selectedPeriodType,
        magasinId:
            _selectedMagasinId, // Ajouter le filtrage par magasin si nécessaire
        forceRefresh: forceRefresh,
      );

      if (mounted) {
        setState(() {
          _mouvementsStock = mouvements;
          _isLoadingMouvements = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des mouvements: $e');
      if (mounted) {
        setState(() {
          _isLoadingMouvements = false;
          // Conserver l'ancien état en cas d'erreur
        });
      }
    }
  }

  // Méthode principale pour charger tous les rapports
  Future<void> _loadGlobalReports() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Lancer le chargement des mouvements séparément
      _loadMouvementsStock();

      // Charger le rapport global pour la période sélectionnée
      final rapportGlobal = await _reportingService.getRapportGlobal(
        periodeType: _selectedPeriodType,
      );

      // Déterminer la période précédente pour la comparaison
      String periodePrecedente = _getPeriodePrecedente(_selectedPeriodType);

      // Charger le rapport de la période précédente pour comparaison
      final rapportPrecedent = await _reportingService.getRapportGlobal(
        periodeType: periodePrecedente,
      );

      if (mounted) {
        setState(() {
          _rapportGlobal = rapportGlobal;
          _rapportPrecedent = rapportPrecedent;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des rapports: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getPeriodePrecedente(String periode) {
    switch (periode) {
      case 'today':
        return 'yesterday';
      case 'yesterday':
        return 'day_before_yesterday';
      case 'day_before_yesterday':
        return 'last_3_days';
      case 'last_3_days':
        return 'last_5_days';
      case 'last_5_days':
        return 'last_7_days';
      case 'last_7_days':
        return 'last_15_days';
      case 'last_15_days':
        return 'last_30_days';
      case 'last_30_days':
        return 'last_90_days';
      case 'last_90_days':
        return 'last_180_days';
      case 'last_180_days':
        return 'last_365_days';
      case 'current_month':
        return 'previous_month';
      case 'current_quarter':
        return 'previous_quarter';
      case 'current_year':
        return 'previous_year';
      default:
        return periode;
    }
  }

  void _handlePeriodChange(String newPeriod) {
    setState(() {
      _selectedPeriodType = newPeriod;
    });
    _loadGlobalReports();
  }

  void _navigateToMagasinDetails(String magasinId) {
    print('Naviguer vers les détails du magasin: $magasinId');
    // Implémentation à compléter
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(
    //     builder: (context) => MagasinDetailsScreen(magasinId: magasinId),
    //   ),
    // );
  }

  void _navigateToProduitDetails(String produitId) {
    print('Naviguer vers les détails du produit: $produitId');
    // Implémentation à compléter
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(
    //     builder: (context) => ProduitDetailsScreen(produitId: produitId),
    //   ),
    // );
  }

  void _generatePDFReport() {
    // Extraire ou calculer les dates en fonction du type de période
    DateTime dateDebut, dateFin;

    // Essayer d'extraire les dates du rapport global en premier
    if (_rapportGlobal.isNotEmpty && _rapportGlobal['metadata'] != null) {
      // Si les dates sont disponibles au format Timestamp
      if (_rapportGlobal['metadata']['dateDebut'] is Timestamp) {
        dateDebut =
            (_rapportGlobal['metadata']['dateDebut'] as Timestamp).toDate();
        dateFin = (_rapportGlobal['metadata']['dateFin'] is Timestamp)
            ? (_rapportGlobal['metadata']['dateFin'] as Timestamp).toDate()
            : DateTime.now();
      } else {
        // Si les dates ne sont pas disponibles au bon format, les calculer
        final dates = _calculateDatesFromPeriodType(_selectedPeriodType);
        dateDebut = dates['debut']!;
        dateFin = dates['fin']!;
      }
    } else {
      // Si les métadonnées ne sont pas disponibles, calculer les dates
      final dates = _calculateDatesFromPeriodType(_selectedPeriodType);
      dateDebut = dates['debut']!;
      dateFin = dates['fin']!;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RapportGlobalPDF(
          rapportGlobal: _rapportGlobal,
          periodeType: _selectedPeriodType,
          dateDebut: dateDebut,
          dateFin: dateFin,
        ),
      ),
    );
  }

// Méthode pour calculer les dates en fonction du type de période
  Map<String, DateTime> _calculateDatesFromPeriodType(String periodeType) {
    final now = DateTime.now();
    late DateTime debut;
    DateTime fin = DateTime(now.year, now.month, now.day, 23, 59, 59);

    switch (periodeType) {
      case 'today':
        debut = DateTime(now.year, now.month, now.day);
        break;
      case 'yesterday':
        debut = DateTime(now.year, now.month, now.day - 1);
        fin = DateTime(now.year, now.month, now.day - 1, 23, 59, 59);
        break;
      case 'day_before_yesterday':
        debut = DateTime(now.year, now.month, now.day - 2);
        fin = DateTime(now.year, now.month, now.day - 2, 23, 59, 59);
        break;
      case 'last_3_days':
        debut = DateTime(now.year, now.month, now.day - 2);
        break;
      case 'last_5_days':
        debut = DateTime(now.year, now.month, now.day - 4);
        break;
      case 'last_7_days':
        debut = DateTime(now.year, now.month, now.day - 6);
        break;
      case 'last_15_days':
        debut = DateTime(now.year, now.month, now.day - 14);
        break;
      case 'last_30_days':
        debut = DateTime(now.year, now.month, now.day - 29);
        break;
      case 'last_90_days':
        debut = DateTime(now.year, now.month, now.day - 89);
        break;
      case 'last_180_days':
        debut = DateTime(now.year, now.month, now.day - 179);
        break;
      case 'last_365_days':
        debut = DateTime(now.year, now.month, now.day - 364);
        break;
      case 'current_month':
        debut = DateTime(now.year, now.month, 1);
        break;
      case 'previous_month':
        if (now.month == 1) {
          debut = DateTime(now.year - 1, 12, 1);
          fin = DateTime(now.year - 1, 12, 31, 23, 59, 59);
        } else {
          debut = DateTime(now.year, now.month - 1, 1);
          fin = DateTime(now.year, now.month, 0, 23, 59, 59);
        }
        break;
      case 'current_quarter':
        final currentQuarter = (now.month - 1) ~/ 3;
        debut = DateTime(now.year, currentQuarter * 3 + 1, 1);
        break;
      case 'previous_quarter':
        final currentQuarter = (now.month - 1) ~/ 3;
        if (currentQuarter == 0) {
          debut = DateTime(now.year - 1, 10, 1);
          fin = DateTime(now.year - 1, 12, 31, 23, 59, 59);
        } else {
          debut = DateTime(now.year, (currentQuarter - 1) * 3 + 1, 1);
          fin = DateTime(now.year, currentQuarter * 3 + 1, 0, 23, 59, 59);
        }
        break;
      case 'current_year':
        debut = DateTime(now.year, 1, 1);
        break;
      case 'previous_year':
        debut = DateTime(now.year - 1, 1, 1);
        fin = DateTime(now.year - 1, 12, 31, 23, 59, 59);
        break;
      default:
        // Si c'est une période personnalisée (custom_YYYY-MM-DD_YYYY-MM-DD)
        if (periodeType.startsWith('custom_')) {
          try {
            final parts = periodeType.replaceFirst('custom_', '').split('_');
            if (parts.length == 2) {
              debut = DateTime.parse(parts[0]);
              fin = DateTime.parse('${parts[1]}T23:59:59');
            } else {
              debut = DateTime(now.year, now.month,
                  now.day - 29); // Par défaut 30 derniers jours
            }
          } catch (e) {
            print('Erreur lors du parsing de période personnalisée: $e');
            debut = DateTime(now.year, now.month,
                now.day - 29); // Par défaut 30 derniers jours
          }
        } else {
          // Période par défaut (30 derniers jours)
          debut = DateTime(now.year, now.month, now.day - 29);
        }
    }

    return {'debut': debut, 'fin': fin};
  }

  // Nouvelle méthode pour gérer la sélection de magasin
  void _handleMagasinSelection(String? magasinId) {
    setState(() {
      _selectedMagasinId = magasinId;
    });
    // Recharger les mouvements pour ce magasin
    _loadMouvementsStock(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isLargeScreen = size.width > 1200;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec boutons d'action
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      if (_isLoading || _isLoadingMouvements)
                        Padding(
                          padding: const EdgeInsets.only(right: 16.0),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.orange,
                            ),
                          ),
                        ),
                      ElevatedButton.icon(
                        onPressed: _loadGlobalReports,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Actualiser'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  // Ajout du bouton de téléchargement PDF
                  IconButton(
                    onPressed: _generatePDFReport,
                    icon: const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.red,
                      size: 24,
                    ),
                    tooltip: 'Télécharger en PDF',
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Sélecteur de période
              OptimiziPeriodeSelector(
                initialPeriodType: _selectedPeriodType,
                onPeriodChanged: _handlePeriodChange,
                compactMode: !isLargeScreen,
              ),

              const SizedBox(height: 20),

              // Contenu principal avec défilement
              Expanded(
                child: _isLoading
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: AppColors.orange),
                            const SizedBox(height: 16),
                            const Text('Chargement des données...'),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadGlobalReports,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            children: [
                              // Widget des KPIs globaux
                              EntrepriseKPIWidget(
                                rapportGlobal: _rapportGlobal,
                                compactMode: !isLargeScreen,
                              ),

                              const SizedBox(height: 20),

                              // Widget d'évolution des ventes
                              GlobalVenteEvolutionWidget(
                                ventesParJour: _rapportGlobal['graphiques']
                                        ?['evolutionVentesGlobale'] ??
                                    [],
                                isLoading: _isLoading,
                                periodType: _selectedPeriodType,
                                totalPreviousPeriod: _rapportPrecedent['totaux']
                                            ?['ventes']?['montant'] !=
                                        null
                                    ? (_rapportPrecedent['totaux']?['ventes']
                                            ?['montant'] as num)
                                        .toDouble()
                                    : null,
                              ),

                              const SizedBox(height: 20),

                              // Widget de performance des magasins
                              MagasinsPerformanceWidget(
                                magasinsData:
                                    _rapportGlobal['performances'] ?? [],
                                isLoading: _isLoading,
                                onMagasinSelected: _navigateToMagasinDetails,
                              ),

                              const SizedBox(height: 20),

                              // Widget de performances des vendeurs
                              VendeursPerformanceWidget(
                                performanceData: {
                                  'vendeurs': _rapportGlobal['graphiques']
                                          ?['topVendeursGlobal'] ??
                                      [],
                                },
                                isLoading: _isLoading,
                                onRefresh: _loadGlobalReports,
                              ),

                              const SizedBox(height: 20),
// Widget de mouvements de produits
                              MouvementsProduitsWidget(
                                mouvementsData: _mouvementsStock,
                                isLoading: _isLoadingMouvements,
                                onRefresh: () =>
                                    _loadMouvementsStock(forceRefresh: true),
                                onMagasinSelected: _handleMagasinSelection,
                                onProduitSelected: _navigateToProduitDetails,
                                selectedMagasinId: _selectedMagasinId,
                              ),
                              // NOUVEAU: TABLEAU MOUVEMENTS DE STOCK
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
