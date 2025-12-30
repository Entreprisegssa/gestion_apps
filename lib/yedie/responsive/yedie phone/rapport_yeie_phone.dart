import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/selecteur_de_periode.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/service_donnees_details_produits_entreprise_yedie.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget%20rapport%20par%20produit%20yedie/widget_rapport_par_produit_phone_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/rapport/imprimer_rapport_yedie.dart';
import 'package:intl/intl.dart';

class RapportYediePhone extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String entrepotId; // ID de l'entrepôt actuel

  const RapportYediePhone({
    Key? key,
    required this.userData,
    required this.entrepotId,
  }) : super(key: key);

  @override
  State<RapportYediePhone> createState() => _RapportYediePhoneState();
}

class _RapportYediePhoneState extends State<RapportYediePhone> {
  // Service pour récupérer les données
  final MouvementsEntrepotStockageService _stockageService =
      MouvementsEntrepotStockageService();

  // États pour les sélecteurs
  String? _selectedEntrepotId;
  String? _selectedEntrepriseId;
  String? _selectedProduitId;

  // Par défaut: mois en cours
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime.now();

  // États pour les listes de données
  List<Map<String, dynamic>> _entrepots = [];
  List<Map<String, dynamic>> _entreprises = [];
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
    _selectedEntrepotId = widget.entrepotId;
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
  } // Charger les données initiales (entrepôts de stockage)

  // Méthode pour imprimer le rapport
  void _imprimerRapport() {
    if (_rapportData == null ||
        _selectedEntrepotId == null ||
        _selectedEntrepriseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Aucun rapport à imprimer'),
          backgroundColor: Colors.red[600],
        ),
      );
      return;
    }

    // Obtenir le nom de l'entrepôt sélectionné
    final entrepotSelectionne = _entrepots.firstWhere(
      (e) => e['id'] == _selectedEntrepotId,
      orElse: () => {'nom': 'Entrepôt inconnu'},
    );

    // Obtenir le nom de l'entreprise sélectionnée
    final entrepriseSelectionnee = _entreprises.firstWhere(
      (e) => e['idEntreprise'] == _selectedEntrepriseId,
      orElse: () => {'nomEntreprise': 'Entreprise inconnue'},
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImprimerPdfRapportYedie(
          rapportData: _rapportData!,
          periode: DateTimeRange(start: _startDate, end: _endDate),
          entrepotNom: entrepotSelectionne['nom'] ?? 'Entrepôt de Stockage',
          entrepriseNom:
              entrepriseSelectionnee['nomEntreprise'] ?? 'Entreprise inconnue',
          title: 'Rapport de Stock - ${_rapportData!['infosProduit']['nom']}',
          logoPath: 'assets/images/ilhami.png',
        ),
      ),
    );
  }

  Future<void> _loadInitialData() async {
    _setStateIfMounted(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Récupérer la liste des entrepôts de stockage
      final entrepotsResultat =
          await _stockageService.getListeEntrepotsStockage();

      if (!_mounted) return; // Vérifier si le widget est toujours monté

      if (entrepotsResultat['success'] == true) {
        _setStateIfMounted(() {
          _entrepots =
              List<Map<String, dynamic>>.from(entrepotsResultat['entrepots']);
        });

        // Vérifier si l'entrepôt sélectionné existe dans la liste
        if (_selectedEntrepotId != null &&
            !_entrepots.any((e) => e['id'] == _selectedEntrepotId)) {
          // Si non, prendre le premier entrepôt de la liste
          if (_entrepots.isNotEmpty) {
            _selectedEntrepotId = _entrepots.first['id'];
          } else {
            _selectedEntrepotId = null;
          }
        }

        // Charger les entreprises de l'entrepôt sélectionné
        if (_selectedEntrepotId != null && _mounted) {
          await _loadEntreprisesForEntrepot(_selectedEntrepotId);
        }
      } else {
        _setStateIfMounted(() {
          _errorMessage =
              'Erreur lors du chargement des entrepôts: ${entrepotsResultat['message']}';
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

  // Charger les entreprises pour un entrepôt spécifique
  Future<void> _loadEntreprisesForEntrepot(String? entrepotId) async {
    if (entrepotId == null) {
      _setStateIfMounted(() {
        _entreprises = [];
        _selectedEntrepriseId = null;
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null;
      });
      return;
    }

    _setStateIfMounted(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final entreprisesResultat =
          await _stockageService.getEntreprisesParEntrepot(
        idEntrepot: entrepotId,
      );

      if (!_mounted) return;

      if (entreprisesResultat['success'] == true) {
        _setStateIfMounted(() {
          _entreprises = List<Map<String, dynamic>>.from(
              entreprisesResultat['entreprises']);

          // Si l'entreprise sélectionnée n'existe pas dans cet entrepôt,
          // prendre la première entreprise de la liste
          if (_selectedEntrepriseId == null ||
              !_entreprises
                  .any((e) => e['idEntreprise'] == _selectedEntrepriseId)) {
            _selectedEntrepriseId = _entreprises.isNotEmpty
                ? _entreprises.first['idEntreprise']
                : null;
          }
        });

        // Charger les produits de l'entreprise sélectionnée
        if (_selectedEntrepriseId != null && _mounted) {
          await _loadProduitsForEntreprise(
              _selectedEntrepotId, _selectedEntrepriseId);
        }
      } else {
        _setStateIfMounted(() {
          _errorMessage =
              'Erreur lors du chargement des entreprises: ${entreprisesResultat['message']}';
          _entreprises = [];
          _selectedEntrepriseId = null;
          _produits = [];
          _selectedProduitId = null;
          _rapportData = null;
        });
      }
    } catch (e) {
      if (!_mounted) return;
      _setStateIfMounted(() {
        _errorMessage = 'Erreur lors du chargement des entreprises: $e';
        _entreprises = [];
        _selectedEntrepriseId = null;
        _produits = [];
        _selectedProduitId = null;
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

  // Charger les produits pour une entreprise spécifique dans un entrepôt
  Future<void> _loadProduitsForEntreprise(
      String? entrepotId, String? entrepriseId) async {
    if (entrepotId == null || entrepriseId == null) {
      _setStateIfMounted(() {
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null;
      });
      return;
    }

    _setStateIfMounted(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final produitsResultat =
          await _stockageService.getProduitsEntrepriseParEntrepot(
        idEntrepot: entrepotId,
        idEntreprise: entrepriseId,
      );

      if (!_mounted) return;

      if (produitsResultat['success'] == true) {
        _setStateIfMounted(() {
          _produits =
              List<Map<String, dynamic>>.from(produitsResultat['produits']);

          // Si le produit sélectionné n'existe pas pour cette entreprise,
          // prendre le premier produit de la liste
          if (_selectedProduitId == null ||
              !_produits.any((p) => p['idProduit'] == _selectedProduitId)) {
            _selectedProduitId =
                _produits.isNotEmpty ? _produits.first['idProduit'] : null;
          }
        });

        // Charger les données du premier produit automatiquement
        if (_selectedProduitId != null && _mounted) {
          await _loadRapportData();
        }
      } else {
        _setStateIfMounted(() {
          _errorMessage =
              'Erreur lors du chargement des produits: ${produitsResultat['message']}';
          _produits = [];
          _selectedProduitId = null;
          _rapportData = null;
        });
      }
    } catch (e) {
      if (!_mounted) return;
      _setStateIfMounted(() {
        _errorMessage = 'Erreur lors du chargement des produits: $e';
        _produits = [];
        _selectedProduitId = null;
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

  // Charger les données du rapport
  Future<void> _loadRapportData() async {
    if (_selectedEntrepotId == null ||
        _selectedEntrepriseId == null ||
        _selectedProduitId == null) {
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
      final rapportResultat = await _stockageService
          .getMouvementsQuotidiensProduitEntrepriseEntrepot(
        idEntrepot: _selectedEntrepotId!,
        idEntreprise: _selectedEntrepriseId!,
        idProduit: _selectedProduitId!,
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

  // Mettre à jour l'entrepôt sélectionné
  void _updateSelectedEntrepot(String? entrepotId) {
    if (_selectedEntrepotId == entrepotId)
      return; // Éviter de recharger si c'est le même entrepôt

    _setStateIfMounted(() {
      _selectedEntrepotId = entrepotId;
      _selectedEntrepriseId = null; // Réinitialiser l'entreprise sélectionnée
      _selectedProduitId = null; // Réinitialiser le produit sélectionné
      _rapportData = null; // Réinitialiser les données du rapport
    });
    _loadEntreprisesForEntrepot(entrepotId);
  }

  // Mettre à jour l'entreprise sélectionnée
  void _updateSelectedEntreprise(String? entrepriseId) {
    if (_selectedEntrepriseId == entrepriseId)
      return; // Éviter de recharger si c'est la même entreprise

    _setStateIfMounted(() {
      _selectedEntrepriseId = entrepriseId;
      _selectedProduitId = null; // Réinitialiser le produit sélectionné
      _rapportData = null; // Réinitialiser les données du rapport
    });
    _loadProduitsForEntreprise(_selectedEntrepotId, entrepriseId);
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
            // Filtres empilés pour mobile - Version Entrepôt de Stockage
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
                  // Titre mobile
                  Text(
                    'Rapport Stockage',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.vert,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Sélecteur de période pour mobile
                  // Sélecteur de période pour mobile
                  Row(
                    children: [
                      Expanded(
                        child: SelecteurDePeriode(
                          startDate: _startDate,
                          endDate: _endDate,
                          borderRadius: 6,
                          onPeriodSelected: _updatePeriod,
                          selectedColor: AppColors.vert,
                          firstDate: DateTime(2020, 1, 1),
                          lastDate: DateTime.now(),
                          compact: true, // Mode compact pour mobile
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed:
                            _rapportData != null ? _imprimerRapport : null,
                        icon: const Icon(Icons.print, size: 18),
                        label: const Text('PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.vert,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Sélecteur d'entrepôt
                  _buildEntrepotDropdown(theme),

                  const SizedBox(height: 8),

                  // Sélecteur d'entreprise
                  _buildEntrepriseDropdown(theme),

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

  // Construction du dropdown pour sélectionner un entrepôt
  Widget _buildEntrepotDropdown(ThemeData theme) {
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
          value: _selectedEntrepotId,
          hint: const Text("Sélectionner un entrepôt de stockage"),
          isExpanded: true,
          icon: const Icon(Icons.warehouse, size: 18),
          elevation: 4,
          style: theme.textTheme.bodyLarge,
          dropdownColor: Colors.white,
          onChanged: (String? newValue) {
            _updateSelectedEntrepot(newValue);
          },
          items: _entrepots
              .map<DropdownMenuItem<String>>((Map<String, dynamic> entrepot) {
            return DropdownMenuItem<String>(
              value: entrepot['id'],
              child: Text(
                entrepot['nom'] ?? 'Entrepôt sans nom',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Construction du dropdown pour sélectionner une entreprise
  Widget _buildEntrepriseDropdown(ThemeData theme) {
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
          value: _selectedEntrepriseId,
          hint: const Text("Sélectionner une entreprise"),
          isExpanded: true,
          icon: const Icon(Icons.business, size: 18),
          elevation: 4,
          style: theme.textTheme.bodyLarge,
          dropdownColor: Colors.white,
          onChanged: (String? newValue) {
            _updateSelectedEntreprise(newValue);
          },
          items: _entreprises
              .map<DropdownMenuItem<String>>((Map<String, dynamic> entreprise) {
            return DropdownMenuItem<String>(
              value: entreprise['idEntreprise'],
              child: Text(
                '${entreprise['nomEntreprise'] ?? 'Entreprise sans nom'} (${entreprise['nombreProduits']} produits)',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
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
              value: produit['idProduit'],
              child: Text(
                '${produit['nomProduit'] ?? 'Produit sans nom'} (${produit['categorieNom']}) - ${produit['quantiteEnStock']} ${produit['unite']}',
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
      return Center(
        child: CircularProgressIndicator(color: AppColors.vert),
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
                    backgroundColor: MaterialStateProperty.all(AppColors.vert),
                    foregroundColor: MaterialStateProperty.all(Colors.white),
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

    if (_selectedEntrepotId == null) {
      return _buildEmptyState(
        theme,
        'Aucun entrepôt sélectionné',
        'Veuillez sélectionner un entrepôt de stockage pour afficher les données.',
        Icons.warehouse,
      );
    }

    if (_selectedEntrepriseId == null) {
      return _buildEmptyState(
        theme,
        'Aucune entreprise sélectionnée',
        'Veuillez sélectionner une entreprise pour afficher les données.',
        Icons.business,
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
        child: WidgetRapportParProduitPhoneYedie(
          mouvements: mouvementsFiltres,
          infosProduit:
              Map<String, dynamic>.from(_rapportData!['infosProduit']),
          periode: DateTimeRange(start: _startDate, end: _endDate),
          onJourSelectionne: (jour) {
            // Action lors de la sélection d'un jour (pour afficher plus de détails)
            print('Jour sélectionné: $jour');
            _showJourDetails(jour, mouvementsFiltres);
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

  // Afficher les détails d'un jour spécifique (optimisé mobile)
  void _showJourDetails(DateTime jour, List<Map<String, dynamic>> mouvements) {
    // Trouver le mouvement pour ce jour
    final mouvementJour = mouvements.firstWhere(
      (m) => DateUtils.isSameDay(m['date'] as DateTime, jour),
      orElse: () => <String, dynamic>{},
    );

    if (mouvementJour.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle pour drag
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Titre
                  Row(
                    children: [
                      Icon(Icons.calendar_today, color: AppColors.vert),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Stockage du ${DateFormat('dd/MM/yyyy').format(jour)}',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppColors.vert,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Contenu scrollable
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        _buildDetailCard(
                            'Stock Initial',
                            '${mouvementJour['stockDebut']} ${_rapportData!['infosProduit']['unite']}',
                            Icons.inventory_2),
                        _buildDetailCard(
                            'Entrées',
                            '${mouvementJour['entrees']} ${_rapportData!['infosProduit']['unite']}',
                            Icons.add_circle_outline,
                            isPositive: (mouvementJour['entrees'] ?? 0) > 0),
                        _buildDetailCard(
                            'Sorties',
                            '${mouvementJour['sorties']} ${_rapportData!['infosProduit']['unite']}',
                            Icons.remove_circle_outline,
                            isNegative: (mouvementJour['sorties'] ?? 0) > 0),
                        _buildDetailCard(
                            'Ajustements',
                            '${mouvementJour['ajustements']} ${_rapportData!['infosProduit']['unite']}',
                            Icons.build_outlined,
                            isPositive: (mouvementJour['ajustements'] ?? 0) > 0,
                            isNegative:
                                (mouvementJour['ajustements'] ?? 0) < 0),
                        _buildDetailCard(
                            'Mouvement Net',
                            '${mouvementJour['mouvementNet']} ${_rapportData!['infosProduit']['unite']}',
                            Icons.calculate_outlined,
                            isPositive:
                                (mouvementJour['mouvementNet'] ?? 0) > 0,
                            isNegative:
                                (mouvementJour['mouvementNet'] ?? 0) < 0),
                        _buildDetailCard(
                            'Nombre d\'Opérations',
                            '${mouvementJour['nombreOperations']}',
                            Icons.assignment_outlined),
                        _buildDetailCard(
                            'Stock Final',
                            '${mouvementJour['stockFin']} ${_rapportData!['infosProduit']['unite']}',
                            Icons.inventory,
                            isWarning: (mouvementJour['stockFin'] ?? 0) <=
                                (_rapportData!['infosProduit']['seuilAlerte'] ??
                                    0)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Construire une carte de détail mobile
  Widget _buildDetailCard(String label, String value, IconData icon,
      {bool isPositive = false,
      bool isNegative = false,
      bool isWarning = false}) {
    Color valueColor = Colors.black87;
    Color iconColor = AppColors.vert;

    if (isPositive) {
      valueColor = Colors.green[700]!;
      iconColor = Colors.green[700]!;
    } else if (isNegative) {
      valueColor = Colors.red[700]!;
      iconColor = Colors.red[700]!;
    } else if (isWarning) {
      valueColor = Colors.amber[800]!;
      iconColor = Colors.amber[800]!;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
