import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_donnees_details_produits.dart';
import 'package:gestion_apps/com%20un/models/selecteur_de_periode.dart';
import 'package:gestion_apps/com%20un/models/widget%20rapport%20par%20produit/imprimer_rapport_produit_detaille.dart';
import 'package:gestion_apps/com%20un/models/widget%20rapport%20par%20produit/widget_rapport_par_produit_phone.dart';

import 'package:intl/intl.dart';

class RapportParProduitPhone extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel

  const RapportParProduitPhone({
    Key? key,
    required this.userData,
    required this.magasinId,
  }) : super(key: key);

  @override
  State<RapportParProduitPhone> createState() => _RapportParProduitPhoneState();
}

class _RapportParProduitPhoneState extends State<RapportParProduitPhone> {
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

  // Pour annuler les futures opérations asynchrones
  bool _mounted = true;

  @override
  void initState() {
    super.initState();
    _selectedMagasinId = widget.magasinId;
    _loadInitialData();
  }

  @override
  void dispose() {
    _mounted = false;
    super.dispose();
  }

  // Méthode sécurisée pour setState qui vérifie si le widget est toujours monté
  void _setStateIfMounted(VoidCallback fn) {
    if (_mounted && mounted) {
      setState(fn);
    }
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

  // Charger les données initiales (magasins, produits)
  Future<void> _loadInitialData() async {
    _setStateIfMounted(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Récupérer la liste des magasins
      final magasinsResultat = await _stockService.getListeMagasinsEtProduits();

      if (!_mounted) return; // Vérifier si le widget est toujours monté

      if (magasinsResultat['success'] == true) {
        _setStateIfMounted(() {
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
        if (_selectedMagasinId != null && _mounted) {
          await _loadProduitsForMagasin(_selectedMagasinId);
        }
      } else {
        _setStateIfMounted(() {
          _errorMessage =
              'Erreur lors du chargement des magasins: ${magasinsResultat['message']}';
        });
      }
    } catch (e) {
      if (!_mounted) return;
      _setStateIfMounted(() {
        _errorMessage = 'Erreur inattendue: $e';
      });
    } finally {
      if (_mounted) {
        _setStateIfMounted(() {
          _isLoading = false;
        });
      }
    }
  }

  // Charger les produits pour un magasin spécifique
  Future<void> _loadProduitsForMagasin(String? magasinId) async {
    if (magasinId == null) {
      _setStateIfMounted(() {
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null; // Réinitialiser les données de rapport
      });
      return;
    }

    _setStateIfMounted(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Trouver le magasin sélectionné dans la liste
      final magasin = _magasins.firstWhere(
        (m) => m['id'] == magasinId,
        orElse: () => <String, dynamic>{},
      );

      if (!_mounted) return;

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

        _setStateIfMounted(() {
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
        if (_selectedProduitId != null && _mounted) {
          await _loadRapportData();
        }
      } else {
        _setStateIfMounted(() {
          _produits = [];
          _selectedProduitId = null;
          _rapportData = null; // Réinitialiser les données de rapport
        });
      }
    } catch (e) {
      if (!_mounted) return;
      _setStateIfMounted(() {
        _errorMessage = 'Erreur lors du chargement des produits: $e';
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null; // Réinitialiser les données de rapport
      });
    } finally {
      if (_mounted) {
        _setStateIfMounted(() {
          _isLoading = false;
        });
      }
    }
  }

  // Charger les données du rapport
  Future<void> _loadRapportData() async {
    if (_selectedMagasinId == null || _selectedProduitId == null) {
      _setStateIfMounted(() {
        _rapportData = null;
      });
      return;
    }

    _setStateIfMounted(() {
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

      if (!_mounted) return;

      if (rapportResultat['success'] == true) {
        _setStateIfMounted(() {
          _rapportData = rapportResultat;
        });
      } else {
        _setStateIfMounted(() {
          _errorMessage =
              'Erreur lors de la récupération des données: ${rapportResultat['message']}';
          _rapportData = null;
        });
      }
    } catch (e) {
      if (!_mounted) return;
      _setStateIfMounted(() {
        _errorMessage = 'Erreur inattendue: $e';
        _rapportData = null;
      });
    } finally {
      if (_mounted) {
        _setStateIfMounted(() {
          _isLoading = false;
        });
      }
    }
  }

  // Mettre à jour la période et recharger les données
  void _updatePeriod(DateTime start, DateTime end) {
    _setStateIfMounted(() {
      _startDate = start;
      _endDate = end;
    });
    _loadRapportData();
  }

  // Mettre à jour le magasin sélectionné
  void _updateSelectedMagasin(String? magasinId) {
    if (_selectedMagasinId == magasinId)
      return; // Éviter de recharger si c'est le même magasin

    _setStateIfMounted(() {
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

    _setStateIfMounted(() {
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
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Filtres empilés pour mobile
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                  // Sélecteur de période pour mobile
                  Row(
                    children: [
                      SelecteurDePeriode(
                        startDate: _startDate,
                        endDate: _endDate,
                        borderRadius: 6,
                        onPeriodSelected: _updatePeriod,
                        selectedColor: Colors.orange,
                        firstDate: DateTime(2020, 1, 1),
                        lastDate: DateTime.now(),
                        compact: true, // Mode compact pour mobile
                      ),

                      SizedBox(width: 8),

                      ElevatedButton.icon(
                        onPressed:
                            _rapportData != null ? _imprimerRapport : null,
                        icon: const Icon(Icons.print, size: 18),
                        label: const Text('Imprimer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Sélecteur de magasin
                  _buildMagasinDropdown(theme),

                  const SizedBox(height: 8),

                  // Sélecteur de produit
                  _buildProduitDropdown(theme),
                ],
              ),
            ),

            // Contenu principal - utiliser Expanded avec SingleChildScrollView pour éviter l'overflow
            Expanded(
              child: _buildMainContent(theme),
            ),
          ],
        ),
      ),
    );
  }

  // Construction du dropdown pour sélectionner un magasin
  Widget _buildMagasinDropdown(ThemeData theme) {
    return Container(
      height: 48,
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
      height: 48,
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
              child: Text(
                '${produit['nom'] ?? 'Produit sans nom'} (${produit['categorie']})',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Construction du contenu principal (tableau ou message d'erreur)
  Widget _buildMainContent(ThemeData theme) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.orange),
      );
    }

    if (_errorMessage != null) {
      return SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline,
                    size: 48, color: theme.colorScheme.error),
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
          ),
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

    // Utiliser un SingleChildScrollView pour éviter l'overflow
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: MouvementsStockTableMobile(
          mouvements: mouvementsFiltres,
          infosProduit:
              Map<String, dynamic>.from(_rapportData!['infosProduit']),
          periode: DateTimeRange(start: _startDate, end: _endDate),
          onJourSelectionne: (jour) {
            // Action lors de la sélection d'un jour (pour afficher plus de détails)
            print('Jour sélectionné: $jour');
          },
        ),
      ),
    );
  }

  // Construction d'un état vide avec un message et une icône
  Widget _buildEmptyState(
      ThemeData theme, String title, String message, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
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
              textAlign: TextAlign.center,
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
      ),
    );
  }
}
