import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_donnees_details_produits.dart';
import 'package:gestion_apps/com%20un/models/selecteur_de_periode.dart';
import 'package:gestion_apps/com%20un/models/widget%20rapport%20par%20produit/imprimer_rapport_produit_detaille.dart';
import 'package:gestion_apps/com%20un/models/widget%20rapport%20par%20produit/widget_rapport_par_produit_ordi.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class RapportParProduitOrdi extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel

  const RapportParProduitOrdi({
    Key? key,
    required this.userData,
    required this.magasinId,
  }) : super(key: key);

  @override
  State<RapportParProduitOrdi> createState() => _RapportParProduitOrdiState();
}

class _RapportParProduitOrdiState extends State<RapportParProduitOrdi> {
  // Service pour récupérer les données
  final MouvementsStockService _stockService = MouvementsStockService();

  // États pour les sélecteurs
  String? _selectedMagasinId;
  String? _selectedProduitId;

  // Par défaut: mois en cours
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime.now();

  // États pour les listes de données
  List<Map<String, dynamic>> _magasins = [];
  List<Map<String, dynamic>> _produits = [];

  // État pour les données de rapport
  Map<String, dynamic>? _rapportData;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedMagasinId = widget.magasinId;
    _loadInitialData();
  }

  // Charger les données initiales (magasins, produits)
  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Récupérer la liste des magasins
      final magasinsResultat = await _stockService.getListeMagasinsEtProduits();

      if (magasinsResultat['success'] == true) {
        setState(() {
          _magasins =
              List<Map<String, dynamic>>.from(magasinsResultat['magasins']);
        });

        // Vérifier si le magasin sélectionné existe dans la liste
        if (_selectedMagasinId != null &&
            !_magasins.any((m) => m['id'] == _selectedMagasinId)) {
          // Si non, prendre le premier magasin de la liste
          if (_magasins.isNotEmpty) {
            _selectedMagasinId = _magasins.first['id'];
          } else {
            _selectedMagasinId = null;
          }
        }

        // Charger les produits du magasin sélectionné
        if (_selectedMagasinId != null) {
          await _loadProduitsForMagasin(_selectedMagasinId);
        }
      } else {
        setState(() {
          _errorMessage =
              'Erreur lors du chargement des magasins: ${magasinsResultat['message']}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur inattendue: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Charger les produits pour un magasin spécifique
  Future<void> _loadProduitsForMagasin(String? magasinId) async {
    if (magasinId == null) {
      setState(() {
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null; // Réinitialiser les données de rapport
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Trouver le magasin sélectionné dans la liste
      final magasin = _magasins.firstWhere(
        (m) => m['id'] == magasinId,
        orElse: () => <String, dynamic>{},
      );

      if (magasin.isNotEmpty) {
        final List<Map<String, dynamic>> allProduits = [];

        // Parcourir les catégories et leurs produits
        final List<dynamic> categories = magasin['categories'] ?? [];
        for (var categorie in categories) {
          final List<dynamic> produits = categorie['produits'] ?? [];
          for (var produit in produits) {
            allProduits.add({
              ...Map<String, dynamic>.from(produit),
              'categorie': categorie['nom'],
            });
          }
        }

        setState(() {
          _produits = allProduits;

          // Si le produit sélectionné n'existe pas dans ce magasin,
          // prendre le premier produit de la liste
          if (_selectedProduitId == null ||
              !_produits.any((p) => p['id'] == _selectedProduitId)) {
            _selectedProduitId =
                _produits.isNotEmpty ? _produits.first['id'] : null;
          }
        });

        // Charger les données du premier produit automatiquement
        if (_selectedProduitId != null) {
          await _loadRapportData();
        }
      } else {
        setState(() {
          _produits = [];
          _selectedProduitId = null;
          _rapportData = null; // Réinitialiser les données de rapport
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors du chargement des produits: $e';
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null; // Réinitialiser les données de rapport
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Charger les données du rapport
  Future<void> _loadRapportData() async {
    if (_selectedMagasinId == null || _selectedProduitId == null) {
      setState(() {
        _rapportData = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final rapportResultat =
          await _stockService.getMouvementsQuotidiensProduit(
        magasinId: _selectedMagasinId!,
        produitId: _selectedProduitId!,
        dateDebut: _startDate,
        dateFin: _endDate,
      );

      if (rapportResultat['success'] == true) {
        setState(() {
          _rapportData = rapportResultat;
        });
      } else {
        setState(() {
          _errorMessage =
              'Erreur lors de la récupération des données: ${rapportResultat['message']}';
          _rapportData = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur inattendue: $e';
        _rapportData = null;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Mettre à jour la période et recharger les données
  void _updatePeriod(DateTime start, DateTime end) {
    setState(() {
      _startDate = start;
      _endDate = end;
    });
    _loadRapportData();
  }

  // Mettre à jour le magasin sélectionné
  void _updateSelectedMagasin(String? magasinId) {
    if (_selectedMagasinId == magasinId)
      return; // Éviter de recharger si c'est le même magasin

    setState(() {
      _selectedMagasinId = magasinId;
      _selectedProduitId = null; // Réinitialiser le produit sélectionné
      _rapportData = null; // Réinitialiser les données du rapport
    });
    _loadProduitsForMagasin(magasinId);
  }

  // Mettre à jour le produit sélectionné
  void _updateSelectedProduit(String? produitId) {
    if (_selectedProduitId == produitId)
      return; // Éviter de recharger si c'est le même produit

    setState(() {
      _selectedProduitId = produitId;
      _rapportData = null; // Réinitialiser les données du rapport
    });
    _loadRapportData();
  }

  // Filtrer les mouvements pour n'afficher que les jours déjà passés
  List<Map<String, dynamic>> _filtrerMouvementsDejaRealises(
      List<Map<String, dynamic>> mouvements) {
    final DateTime maintenant = DateTime.now();
    final DateTime aujourdhui =
        DateTime(maintenant.year, maintenant.month, maintenant.day);

    return mouvements.where((mouvement) {
      final DateTime dateJour = (mouvement['date'] as DateTime);
      return !dateJour.isAfter(aujourdhui);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          // EN-TÊTE FIXE - Titre et filtres
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre de l'écran
                Text(
                  'Rapport de Stock par Produit',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),

                // Filtres (période, magasin, produit)
                Row(
                  children: [
                    // Sélecteur de période
                    SelecteurDePeriode(
                      startDate: _startDate,
                      endDate: _endDate,
                      height: 48,
                      borderRadius: 6,
                      onPeriodSelected: _updatePeriod,
                      selectedColor: Colors.orange,
                      // Permettre la sélection des dates passées jusqu'à aujourd'hui
                      firstDate: DateTime(2020, 1,
                          1), // Date de début libre mais pas avant 2020
                      lastDate: DateTime.now(), // Pas de date future
                    ),

                    const SizedBox(width: 16),
                    // Bouton d'impression PDF
                    ElevatedButton.icon(
                      onPressed: _rapportData != null ? _imprimerRapport : null,
                      icon: const Icon(Icons.print, size: 18),
                      label: const Text('Imprimer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 22),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),

                    const SizedBox(width: 16),
                    // Sélecteur de magasin
                    Expanded(
                      child: _buildMagasinDropdown(theme),
                    ),

                    const SizedBox(width: 16),

                    // Sélecteur de produit
                    Expanded(
                      flex: 2,
                      child: _buildProduitDropdown(theme),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // INFORMATIONS PRODUIT FIXE
          if (_rapportData != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange,
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _buildHeaderInfos(theme),
            ),

          // CONTENU SCROLLABLE
          Expanded(
            child: _buildScrollableContent(theme),
          ),
        ],
      ),
    );
  }

// Méthode pour imprimer le rapport
  void _imprimerRapport() {
    if (_rapportData == null || _selectedMagasinId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Aucun rapport à imprimer'),
          backgroundColor: Colors.red[600],
        ),
      );
      return;
    }

    // Obtenir le nom du magasin sélectionné
    final magasinSelectionne = _magasins.firstWhere(
      (m) => m['id'] == _selectedMagasinId,
      orElse: () => {'nom': 'Magasin inconnu'},
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImprimerRapportProduitDetaille(
          rapportData: _rapportData!,
          periode: DateTimeRange(start: _startDate, end: _endDate),
          magasinNom: magasinSelectionne['nom'] ?? 'Magasin',
          title: 'Rapport de Stock - ${_rapportData!['infosProduit']['nom']}',
          logoPath: 'assets/images/ilhami.png', // Optionnel : ajustez le chemin
        ),
      ),
    );
  }

  // Construction des informations du produit (maintenant dans l'en-tête fixe)
  Widget _buildHeaderInfos(ThemeData theme) {
    if (_rapportData == null) return const SizedBox.shrink();

    final infosProduit =
        Map<String, dynamic>.from(_rapportData!['infosProduit']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.inventory_2, color: theme.colorScheme.onPrimary),
            const SizedBox(width: 4),
            Text(
              infosProduit['nom'] ?? 'Produit',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                'Période',
                '${DateFormat('dd/MM/yyyy').format(_startDate)} - ${DateFormat('dd/MM/yyyy').format(_endDate)}',
                Icons.date_range,
                theme,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                'Catégorie',
                infosProduit['categorie'] ?? 'Non catégorisé',
                Icons.category,
                theme,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                'Stock Actuel',
                '${infosProduit['stockActuel']} ${infosProduit['unite']}',
                Icons.assessment,
                theme,
                warning: (infosProduit['stockActuel'] ?? 0) <=
                    (infosProduit['seuilAlerte'] ?? 0),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                'Seuil d\'Alerte',
                '${infosProduit['seuilAlerte']} ${infosProduit['unite']}',
                Icons.warning_amber,
                theme,
              ),
            ),
          ],
        ),
        SizedBox(
          height: 4,
        ),
        // En-tête du tableau
        Container(
          decoration: BoxDecoration(
            color: theme.primaryColor.withOpacity(0.1),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
          child: Row(
            children: [
              _buildHeaderCell('Date', flex: 2),
              _buildHeaderCell('Stock Initial', flex: 2),
              _buildHeaderCell('Entrées', flex: 2),
              _buildHeaderCell('Ventes', flex: 2),
              _buildHeaderCell('Ajustements', flex: 2),
              _buildHeaderCell('Transferts\nSortants', flex: 2),
              _buildHeaderCell('Transferts\nEntrants', flex: 2),
              _buildHeaderCell('Prix de Vente', flex: 2),
              _buildHeaderCell('Stock Final', flex: 2),
            ],
          ),
        ),
      ],
    );
  }

  // Card d'information pour l'en-tête
  Widget _buildInfoCard(
      String title, String value, IconData icon, ThemeData theme,
      {bool warning = false}) {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 12, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: warning
                ? Colors.amber[700]
                : theme.colorScheme.onPrimary.withOpacity(0.8),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimary.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Construction du contenu scrollable (uniquement le tableau)
  Widget _buildScrollableContent(ThemeData theme) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.orange),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Erreur',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ButtonStyle(
                backgroundColor: MaterialStateProperty.all(Colors.orange),
              ),
              onPressed: _loadInitialData,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    if (_selectedMagasinId == null) {
      return _buildEmptyState(
        theme,
        'Aucun magasin sélectionné',
        'Veuillez sélectionner un magasin pour afficher les données.',
        Icons.store,
      );
    }

    if (_selectedProduitId == null) {
      return _buildEmptyState(
        theme,
        'Aucun produit sélectionné',
        'Veuillez sélectionner un produit pour afficher les données.',
        Icons.inventory,
      );
    }

    if (_rapportData == null) {
      return _buildEmptyState(
        theme,
        'Aucune donnée disponible',
        'Aucune donnée n\'a été trouvée pour ce produit dans la période sélectionnée.',
        Icons.dataset,
      );
    }

    // Récupérer les mouvements
    List<Map<String, dynamic>> mouvements =
        List<Map<String, dynamic>>.from(_rapportData!['tableauMouvements']);

    // Filtrer les mouvements pour n'afficher que les jours déjà passés
    List<Map<String, dynamic>> mouvementsFiltres =
        _filtrerMouvementsDejaRealises(mouvements);

    // Afficher le tableau des mouvements (maintenant scrollable)
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: MouvementsStockTableDesktop(
        mouvements: mouvementsFiltres,
        infosProduit: Map<String, dynamic>.from(_rapportData!['infosProduit']),
        periode: DateTimeRange(start: _startDate, end: _endDate),
        onJourSelectionne: (jour) {
          // Action lors de la sélection d'un jour (pour afficher plus de détails)
          print('Jour sélectionné: $jour');
        },
      ),
    );
  }

// Cellule d'en-tête du tableau
  Widget _buildHeaderCell(String text, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style:
            const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
      ),
    );
  }

  // Construction du dropdown pour sélectionner un magasin
  Widget _buildMagasinDropdown(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedMagasinId,
          hint: const Text("Sélectionner un magasin"),
          isExpanded: true,
          icon: const Icon(Icons.store, size: 18),
          elevation: 4,
          style: theme.textTheme.bodyLarge,
          dropdownColor: Colors.white,
          onChanged: (String? newValue) {
            _updateSelectedMagasin(newValue);
          },
          items: _magasins
              .map<DropdownMenuItem<String>>((Map<String, dynamic> magasin) {
            return DropdownMenuItem<String>(
              value: magasin['id'],
              child: Text(
                magasin['nom'] ?? 'Magasin sans nom',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Construction du dropdown pour sélectionner un produit
  Widget _buildProduitDropdown(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedProduitId,
          hint: const Text("Sélectionner un produit"),
          isExpanded: true,
          icon: const Icon(Icons.inventory, size: 18),
          elevation: 4,
          style: theme.textTheme.bodyLarge,
          dropdownColor: Colors.white,
          onChanged: (String? newValue) {
            _updateSelectedProduit(newValue);
          },
          items: _produits
              .map<DropdownMenuItem<String>>((Map<String, dynamic> produit) {
            return DropdownMenuItem<String>(
              value: produit['id'],
              child: RichText(
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: produit['nom'] ?? 'Produit sans nom',
                      style: theme.textTheme.bodyLarge,
                    ),
                    TextSpan(
                      text: ' (${produit['categorie']})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Construction d'un état vide avec un message et une icône
  Widget _buildEmptyState(
      ThemeData theme, String title, String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
