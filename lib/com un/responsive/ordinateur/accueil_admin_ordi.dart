import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/magasin%20global%20admin/service_global_rapport.dart';
import 'package:gestion_apps/com%20un/models/global%20reporting/global_dashboard_widget.dart';
import 'package:gestion_apps/com%20un/models/global%20reporting/global_kpi_widget.dart';
import 'package:gestion_apps/com%20un/models/global%20reporting/magasin_performance_widget.dart';
import 'package:gestion_apps/com%20un/models/global%20reporting/product_mouvement_global_widget.dart';
import 'package:gestion_apps/com%20un/models/global%20reporting/stock_analysis_widget.dart';
import 'package:gestion_apps/com%20un/models/global%20reporting/wigdet_sel_trends.dart';
import 'package:gestion_apps/com%20un/models/reporting_section_codes.dart/periode_selection_section.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AccueilAdminOrdi extends StatefulWidget {
  const AccueilAdminOrdi({super.key});

  @override
  State<AccueilAdminOrdi> createState() => _AccueilAdminOrdiState();
}

class _AccueilAdminOrdiState extends State<AccueilAdminOrdi> {
  // Service de synthèse
  final ServiceSyntheseEntreprise _serviceSynthese =
      ServiceSyntheseEntreprise();

  // État du chargement
  bool _isLoading = true;
  String _errorMessage = '';

  // Données du tableau de bord
  Map<String, dynamic> _tableauBordData = {};

  // Dates pour la période
  DateTime _dateDebut = DateTime.now().subtract(const Duration(days: 30));
  DateTime _dateFin = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Utiliser WidgetsBinding pour s'assurer que le contexte est prêt
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _chargerDonnees();
    });
  }

  // Charger les données du tableau de bord
// Charger les données du tableau de bord
Future<void> _chargerDonnees() async {
  if (!mounted) return; // Vérifier si le widget est toujours monté

  setState(() {
    _isLoading = true;
    _errorMessage = '';
  });

  try {
    // Afficher un indicateur de progression avec message uniquement si le contexte est disponible
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                  'Chargement des données (${_dateDebut.day}/${_dateDebut.month} - ${_dateFin.day}/${_dateFin.month})...'),
            ],
          ),
          duration: const Duration(seconds: 10),
          backgroundColor: AppColors.orange,
        ),
      );
    }

    print(
        'Chargement des données pour la période: ${_dateDebut.toString()} - ${_dateFin.toString()}');

    // Optimisez la requête avec un timeout
    final resultat = await _serviceSynthese
        .getTableauBordEntreprise(
          dateDebut: _dateDebut,
          dateFin: _dateFin,
        )
        .timeout(
          const Duration(seconds: 30),
          onTimeout: () => {
            'success': false,
            'message':
                'Le chargement des données a pris trop de temps. Veuillez réessayer.'
          },
        );

    // Vérifier si les données principales sont bien chargées
    if (resultat['success'] == true) {
      // Charger les données de stock globales à la même date
      try {
        print('Chargement des données de stock globales...');
        final stockData = await _serviceSynthese.getSyntheseStockGlobaleADate(
          dateReference: _dateFin,
          dateDebut: _dateDebut,
        );
        
        print('Résultat chargement stock: ${stockData['success']}');
        
        if (stockData['success'] == true) {
          // Ajouter les données de stock au tableau de bord
          if (!resultat.containsKey('donnees')) {
            resultat['donnees'] = {};
          }
          
          // Stocker les données de stock dans le tableau de bord principal
          resultat['donnees']['stockMovements'] = stockData['donnees'];
          print('Données de stock intégrées au tableau de bord');
          
          // Vérifier si les mouvements sont présents pour le débogage
          if (stockData['donnees'] != null && 
              stockData['donnees'].containsKey('mouvementsPendant')) {
            print('mouvementsPendant est présent dans les données de stock');
            
            // Vérifier la structure des mouvements
            final mouvements = stockData['donnees']['mouvementsPendant'];
            if (mouvements != null) {
              print('Mouvements: ${mouvements.keys}');
              print('Entrées: ${mouvements['entrees']}');
              print('Sorties: ${mouvements['sorties']}');
            }
          } else {
            print('mouvementsPendant est ABSENT des données de stock');
          }
        } else {
          print('Échec du chargement des données de stock: ${stockData['message']}');
        }
      } catch (stockError) {
        print('Erreur lors du chargement des données de stock: $stockError');
      }
      
      // Analyser les données pour le débogage si nécessaire
      _analyserDonnees();
    }

    // Vérifier si le widget est toujours monté avant de mettre à jour l'état
    if (!mounted) return;

    // Fermer le snackbar si toujours affiché
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    // Mettre à jour l'état
    setState(() {
      _tableauBordData = resultat;
      _isLoading = false;
    });

    // Afficher un message de succès ou d'erreur
    if (resultat['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Données chargées avec succès'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              resultat['message'] ?? 'Erreur lors du chargement des données'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  } catch (e) {
    // Vérifier si le widget est toujours monté avant de continuer
    if (!mounted) return;

    // Fermer le snackbar si toujours affiché
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    print('Erreur lors du chargement des données: $e');
    setState(() {
      _isLoading = false;
      _errorMessage = e.toString();
      _tableauBordData = {'success': false, 'message': 'Erreur: $e'};
    });

    // Afficher l'erreur
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Erreur: $e'),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
  // Méthode appelée lorsque la période change
  void _onPeriodeChanged(DateTime debut, DateTime fin) {
    setState(() {
      _dateDebut = debut;
      _dateFin = fin;
    });
    _chargerDonnees();
  }

  // Le reste de votre code reste inchangé...

  void _analyserDonnees() {
    // Le code de cette méthode reste inchangé
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.blanc,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec titre et boutons
          _construireEntete(),

          // Contenu principal
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _construireContenuPrincipal(),
          ),
        ],
      ),
    );
  }

  // Ajoutez cette fonction dans _AccueilAdminOrdiState pour analyser les données en détail

  Widget _construireContenuPrincipal() {
    // Vérifier si les données sont vides ou en erreur
    if (_tableauBordData.isEmpty || _tableauBordData['success'] != true) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning_amber_rounded,
                size: 48, color: AppColors.orange),
            const SizedBox(height: 16),
            const Text(
              'Aucune donnée disponible pour cette période',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              // Correction de l'expression logique problématique
              _tableauBordData['message'] ??
                  (_errorMessage.isNotEmpty
                      ? _errorMessage
                      : 'Veuillez vérifier les paramètres ou réessayer'),
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _chargerDonnees,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white,
              ),
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    // Affichage normal quand les données sont disponibles
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Widget de sélection de période
          PeriodSelectorWidget(
            initialStartDate: _dateDebut,
            initialEndDate: _dateFin,
            onPeriodChanged: _onPeriodeChanged,
          ),
          const SizedBox(height: 16),

          // Widget des KPI globaux
          GlobalKPIWidget(
            tableauBordData: _tableauBordData,
          ),

          // Espace entre les widgets
          const SizedBox(height: 20),

          SalesTrendWidget(
            tableauBordData: _tableauBordData,
          ),

          const SizedBox(height: 20),

          // Ajouter notre nouveau widget StockMovementWidget ici
          StockMovementWidget(
            tableauBordData: _tableauBordData,
          ),

          // Espace entre les widgets
          const SizedBox(height: 20),

          // Widget d'analyse des tendances et prévisions de ventes
          // Widget des graphiques (à droite)
          DashboardChartSection(
            tableauBordData: _tableauBordData,
          ),
          // Espace pour les graphiques et autres widgets à venir
          const SizedBox(height: 20),
          MagasinPerformanceWidget(
            tableauBordData: _tableauBordData,
          ),
          const SizedBox(width: 20),

          // Espace entre les widgets
          const SizedBox(height: 20),

          // Nouvelle mise en page avec deux widgets côte à côte
          StockAnalysisWidget(
            tableauBordData: _tableauBordData,
          ),

          // Espace entre les widgets
          const SizedBox(width: 20),

          // Nouveau widget d'analyse des performances par magasin
        ],
      ),
    );
  }

  // Construire l'en-tête avec titre et boutons
  Widget _construireEntete() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Boutons d'action
          Row(
            children: [
              // Bouton d'actualisation
              IconButton(
                onPressed: _chargerDonnees,
                icon: const Icon(Icons.refresh),
                tooltip: 'Actualiser les données',
                color: AppColors.orange,
              ),

              // Bouton de téléchargement (rapport PDF ou Excel)
              IconButton(
                onPressed: () {
                  // Fonctionnalité de téléchargement à implémenter
                },
                icon: const Icon(Icons.download),
                tooltip: 'Télécharger le rapport',
                color: AppColors.orange,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
