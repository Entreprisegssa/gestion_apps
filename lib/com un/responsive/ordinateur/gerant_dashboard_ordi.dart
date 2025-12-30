import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/new_class_optimize.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/fournisseur_widget.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/magasin_kpi_widget.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/mouvement_history_widget.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/optimizi_periode_selectir.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/print_gerant_dashbord.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/stock_alert_widget.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/top_produits_widget.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/transfert_widget.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/vendeur_performance_widget.dart';
import 'package:gestion_apps/com%20un/models/Optimisize_rapport_widget/vente_evolution_widget.dart';
import 'package:gestion_apps/variable/couleur.dart';


class GerantDashboardOrdi extends StatefulWidget {
  final String magasinId;

  const GerantDashboardOrdi({super.key, required this.magasinId});

  @override
  State<GerantDashboardOrdi> createState() => _GerantDashboardOrdiState();
}

class _GerantDashboardOrdiState extends State<GerantDashboardOrdi> {
  // Service pour récupérer les données des rapports
  final ServiceReportingOptimiseNew _reportingService =
      ServiceReportingOptimiseNew();

  // État du widget
  String _selectedPeriodType = 'last_30_days'; // Période par défaut
  Map<String, dynamic> _rapportMagasin = {};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Initialiser le service de reporting
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      await _reportingService.initialize();
      // Charger le rapport initial
      _loadRapportMagasin();
    } catch (e) {
      setState(() {
        _error = 'Erreur d\'initialisation: $e';
        _isLoading = false;
      });
    }
  }

  // Méthode pour charger le rapport du magasin selon la période sélectionnée
  Future<void> _loadRapportMagasin() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final rapport = await _reportingService.getRapportMagasin(
        magasinId: widget.magasinId,
        periodeType: _selectedPeriodType,
      );

      setState(() {
        _rapportMagasin = rapport;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Erreur de chargement du rapport: $e';
        _isLoading = false;
      });
    }
  }

  // Méthode appelée quand la période change
  void _onPeriodChanged(String periodType) {
    setState(() {
      _selectedPeriodType = periodType;
    });
    _loadRapportMagasin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildMainContent(),
    );
  }

  Widget _buildMainContent() {
    if (_isLoading) {
      return _buildLoadingWidget();
    }

    if (_error != null) {
      return _buildErrorWidget();
    }
    // Extraire les données nécessaires pour les graphiques
    final ventesParJour =
        _rapportMagasin['ventes']?['graphiques']?['ventesParJour'] ?? [];
    final vendeurs = _rapportMagasin['vendeurs'] ?? [];
    final topProduits =
        _rapportMagasin['ventes']?['graphiques']?['topProduits'] ?? [];
    final stockData = _rapportMagasin['stock'] ?? {};
    final mouvementsData = {
      'produits': _prepareProduitsForMouvementsWidget(),
    };

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),

            // Sélecteur de période
            OptimiziPeriodeSelector(
              initialPeriodType: _selectedPeriodType,
              onPeriodChanged: _onPeriodChanged,
              compactMode: false, // Mode desktop/tablette
            ),

            const SizedBox(height: 16),

            // Widget de KPI du magasin
            MagasinKPIWidget(
              rapportMagasin: _rapportMagasin,
              compactMode: false, // Mode desktop/tablette
            ),

            const SizedBox(height: 24),

            // Graphiques en rangée
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Graphique d'évolution des ventes (60% de la largeur)
                Expanded(
                  flex: 5,
                  child: VentesEvolutionChart(
                    ventesParJour: ventesParJour,
                  ),
                ),
                const SizedBox(width: 16),
                // Graphique de performance des vendeurs (40% de la largeur)
                Expanded(
                  flex: 4,
                  child: VendeursPerformanceChart(
                    vendeursData: vendeurs,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Deuxième rangée: Alertes Stock et Top Produits
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Widget d'alertes de stock (50% de la largeur)
                Expanded(
                  flex: 1,
                  child: StockAlertWidget(
                    stockData: stockData,
                  ),
                ),
                const SizedBox(width: 16),
                // Widget des top produits (50% de la largeur)
                Expanded(
                  flex: 1,
                  child: TopProduitsWidget(
                    topProduits: topProduits,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Troisième rangée: Mouvements des produits (prend toute la largeur)
            MouvementsProduitsWidget(
              mouvementsData: mouvementsData,
              stockData: stockData,
              isLoading: false,
              onRefresh: _loadRapportMagasin,
            ),

            const SizedBox(height: 16),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: FournisseursWidget(
                    entreesData: _rapportMagasin['entrees'] ?? {},
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: TransfertsProduitsWidget(
                    transfertsData: _rapportMagasin['transferts'] ?? {},
                  ),
                )
              ],
            ),
            // Widget des fournisseurs (pleine largeur)

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // Fonction utilitaire à ajouter à GerantDashboardOrdi
  DateTime _formatMetadataDateToDateTime(dynamic dateValue) {
    try {
      if (dateValue is DateTime) {
        return dateValue;
      } else if (dateValue is Map && dateValue.containsKey('_seconds')) {
        // Si c'est un Timestamp Firestore en format JSON
        final seconds = dateValue['_seconds'] as int;
        return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      } else if (dateValue != null) {
        // Essayer de convertir en Timestamp Firestore
        try {
          final timestamp = dateValue as dynamic;
          return timestamp.toDate();
        } catch (e) {
          // En cas d'erreur, retourner la date actuelle
          return DateTime.now();
        }
      }
    } catch (e) {
      print('Erreur lors de la conversion de la date: $e');
    }
    // Par défaut, retourner la date actuelle
    return DateTime.now();
  }

  Widget _buildHeader() {
    final magasinNom = _rapportMagasin['metadata']?['magasinNom'] ?? 'Magasin';
    final dateDebut = _rapportMagasin['metadata']?['dateDebut'];
    final dateFin = _rapportMagasin['metadata']?['dateFin'];

    String periodeStr = 'Période d\'analyse';
    if (dateDebut != null && dateFin != null) {
      // Formater les dates correctement selon leur type
      String dateDebutStr = _formatMetadataDate(dateDebut);
      String dateFinStr = _formatMetadataDate(dateFin);
      periodeStr = 'Du $dateDebutStr au $dateFinStr';
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$magasinNom',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              periodeStr,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        // Boutons d'action
        Row(
          children: [
            // Bouton de téléchargement PDF
            ElevatedButton.icon(
              onPressed: () {
                // Récupérer les dates de début et fin du rapport
                final dateDebut =
                    _rapportMagasin['metadata']?['dateDebut'] != null
                        ? _formatMetadataDateToDateTime(
                            _rapportMagasin['metadata']['dateDebut'])
                        : DateTime.now().subtract(Duration(days: 30));
                final dateFin = _rapportMagasin['metadata']?['dateFin'] != null
                    ? _formatMetadataDateToDateTime(
                        _rapportMagasin['metadata']['dateFin'])
                    : DateTime.now();

                // Naviguer vers la page de génération du PDF
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RapportMagasinPDF(
                      rapportMagasin: _rapportMagasin,
                      magasinId: widget.magasinId,
                      periodeType: _selectedPeriodType,
                      dateDebut: dateDebut,
                      dateFin: dateFin,
                    ),
                  ),
                );
              }, // Vous devrez implémenter cette fonction
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Télécharger PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(width: 10), // Espacement entre les boutons
            // Bouton de rafraîchissement
            ElevatedButton.icon(
              onPressed: _loadRapportMagasin,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualiser'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLoadingWidget() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Chargement des données du magasin...'),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 60,
          ),
          const SizedBox(height: 16),
          Text(
            _error!,
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadRapportMagasin,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  // Fonction pour formater la date à partir des métadonnées du rapport
  String _formatMetadataDate(dynamic dateValue) {
    try {
      if (dateValue is DateTime) {
        return '${dateValue.day}/${dateValue.month}/${dateValue.year}';
      } else if (dateValue is Map && dateValue.containsKey('_seconds')) {
        // Si c'est un Timestamp Firestore en format JSON
        final seconds = dateValue['_seconds'] as int;
        final date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
        return '${date.day}/${date.month}/${date.year}';
      } else if (dateValue != null) {
        // Essayer de convertir en Timestamp Firestore
        try {
          final timestamp = dateValue as dynamic;
          final date = timestamp.toDate() as DateTime;
          return '${date.day}/${date.month}/${date.year}';
        } catch (e) {
          return 'Date inconnue';
        }
      }
    } catch (e) {
      print('Erreur lors du formatage de la date: $e');
    }
    return 'Date inconnue';
  }

  // Méthode pour préparer les données des produits pour le widget de mouvements
  List<Map<String, dynamic>> _prepareProduitsForMouvementsWidget() {
    // Si vous avez déjà les données formatées dans votre rapport, utilisez-les
    // Sinon, nous allons les construire à partir des différentes sections du rapport
    final List<dynamic> produitsStock =
        _rapportMagasin['stock']?['produits'] ?? [];
    final List<dynamic> topProduits =
        _rapportMagasin['ventes']?['graphiques']?['topProduits'] ?? [];
    final List<dynamic> transfertsEntrants =
        _rapportMagasin['transferts']?['entrants']?['produits'] ?? [];
    final List<dynamic> transfertsSortants =
        _rapportMagasin['transferts']?['sortants']?['produits'] ?? [];
    final List<dynamic> ajustements =
        _rapportMagasin['ajustements']?['parProduit'] ?? [];
    // Ajouter la récupération des entrées en stock
    final List<dynamic> entreesStock =
        _rapportMagasin['entrees']?['graphiques']?['topProduits'] ?? [];

    // Créer un map pour fusionner les données par ID de produit
    final Map<String, Map<String, dynamic>> produitsMap = {};

    // Ajouter les produits du stock
    for (var produit in produitsStock) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        produitsMap[id] = {
          'id': id,
          'nom': produit['nom'] ?? 'Inconnu',
          'categorie': produit['categorie'] ?? 'Non catégorisé',
          'mouvements': {
            'ventes': 0,
            'entrees': 0, // Ce champ existait déjà mais n'était pas rempli
            'ajustPlus': 0,
            'ajustMoins': 0,
            'transfertsPlus': 0,
            'transfertsMoins': 0,
          }
        };
      }
    }

    // Ajouter les données de ventes
    for (var produit in topProduits) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'categorie': produit['categorie'] ?? 'Non catégorisé',
            'mouvements': {
              'ventes': 0,
              'entrees': 0,
              'ajustPlus': 0,
              'ajustMoins': 0,
              'transfertsPlus': 0,
              'transfertsMoins': 0,
            }
          };
        }
       produitsMap[id]!['mouvements']['ventes'] = (produit['quantite'] ?? 0).round();
      }
    }

    // Ajouter les données de transferts entrants
    for (var produit in transfertsEntrants) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'categorie': 'Non catégorisé',
            'mouvements': {
              'ventes': 0,
              'entrees': 0,
              'ajustPlus': 0,
              'ajustMoins': 0,
              'transfertsPlus': 0,
              'transfertsMoins': 0,
            }
          };
        }
        produitsMap[id]!['mouvements']['transfertsPlus'] =
           (produit['quantiteTotale'] ?? 0).round() ;
      }
    }

    // Ajouter les données de transferts sortants
    for (var produit in transfertsSortants) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'categorie': 'Non catégorisé',
            'mouvements': {
              'ventes': 0,
              'entrees': 0,
              'ajustPlus': 0,
              'ajustMoins': 0,
              'transfertsPlus': 0,
              'transfertsMoins': 0,
            }
          };
        }
        produitsMap[id]!['mouvements']['transfertsMoins'] =
            ( produit['quantiteTotale'] ?? 0).round();
      }
    }

    // Ajouter les données d'ajustements
    for (var produit in ajustements) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'categorie': 'Non catégorisé',
            'mouvements': {
              'ventes': 0,
              'entrees': 0,
              'ajustPlus': 0,
              'ajustMoins': 0,
              'transfertsPlus': 0,
              'transfertsMoins': 0,
            }
          };
        }
        produitsMap[id]!['mouvements']['ajustPlus'] =
            produit['totalAugmentation'] ?? 0;
        produitsMap[id]!['mouvements']['ajustMoins'] =
            produit['totalDiminution'] ?? 0;
      }
    }
    for (var produit in entreesStock) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'categorie': produit['categorie'] ?? 'Non catégorisé',
            'mouvements': {
              'ventes': 0,
              'entrees': 0,
              'ajustPlus': 0,
              'ajustMoins': 0,
              'transfertsPlus': 0,
              'transfertsMoins': 0,
            }
          };
        }
        // S'assurer qu'on utilise le bon champ pour les entrées
       produitsMap[id]!['mouvements']['entrees'] = (produit['quantiteTotale'] ?? 0).round();

        // Vous pourriez aussi ajouter la valeur totale si vous voulez l'afficher
        produitsMap[id]!['valeurEntrees'] = produit['valeurTotale'] ?? 0;
      }
    }

    // Convertir le map en liste pour le retour
    return produitsMap.values.toList();
  }
}
