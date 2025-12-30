import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/selecteur_de_periode.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/service_donnees_details_produits_entreprise_yedie.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget%20rapport%20par%20produit%20yedie/widget_rapport_par_produit_ordi_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/rapport/imprimer_rapport_yedie.dart';
import 'package:intl/intl.dart';

class RapportYedieOrdi extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String entrepotId; // ID de l'entrepôt actuel

  const RapportYedieOrdi({
    super.key,
    required this.userData,
    required this.entrepotId,
  });

  @override
  State<RapportYedieOrdi> createState() => _RapportYedieOrdiState();
}

class _RapportYedieOrdiState extends State<RapportYedieOrdi> {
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

  @override
  void initState() {
    super.initState();
    _selectedEntrepotId = widget.entrepotId;
    _loadInitialData();
  }

  // Charger les données initiales (entrepôts de stockage)
  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Récupérer la liste des entrepôts de stockage
      final entrepotsResultat =
          await _stockageService.getListeEntrepotsStockage();

      if (entrepotsResultat['success'] == true) {
        setState(() {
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
        if (_selectedEntrepotId != null) {
          await _loadEntreprisesForEntrepot(_selectedEntrepotId);
        }
      } else {
        setState(() {
          _errorMessage =
              'Erreur lors du chargement des entrepôts: ${entrepotsResultat['message']}';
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

  // Charger les entreprises pour un entrepôt spécifique
  Future<void> _loadEntreprisesForEntrepot(String? entrepotId) async {
    if (entrepotId == null) {
      setState(() {
        _entreprises = [];
        _selectedEntrepriseId = null;
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final entreprisesResultat =
          await _stockageService.getEntreprisesParEntrepot(
        idEntrepot: entrepotId,
      );

      if (entreprisesResultat['success'] == true) {
        setState(() {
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
        if (_selectedEntrepriseId != null) {
          await _loadProduitsForEntreprise(
              _selectedEntrepotId, _selectedEntrepriseId);
        }
      } else {
        setState(() {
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
      setState(() {
        _errorMessage = 'Erreur lors du chargement des entreprises: $e';
        _entreprises = [];
        _selectedEntrepriseId = null;
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Charger les produits pour une entreprise spécifique dans un entrepôt
  Future<void> _loadProduitsForEntreprise(
      String? entrepotId, String? entrepriseId) async {
    if (entrepotId == null || entrepriseId == null) {
      setState(() {
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final produitsResultat =
          await _stockageService.getProduitsEntrepriseParEntrepot(
        idEntrepot: entrepotId,
        idEntreprise: entrepriseId,
      );

      if (produitsResultat['success'] == true) {
        setState(() {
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
        if (_selectedProduitId != null) {
          await _loadRapportData();
        }
      } else {
        setState(() {
          _errorMessage =
              'Erreur lors du chargement des produits: ${produitsResultat['message']}';
          _produits = [];
          _selectedProduitId = null;
          _rapportData = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors du chargement des produits: $e';
        _produits = [];
        _selectedProduitId = null;
        _rapportData = null;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Charger les données du rapport
  Future<void> _loadRapportData() async {
    if (_selectedEntrepotId == null ||
        _selectedEntrepriseId == null ||
        _selectedProduitId == null) {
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
      final rapportResultat = await _stockageService
          .getMouvementsQuotidiensProduitEntrepriseEntrepot(
        idEntrepot: _selectedEntrepotId!,
        idEntreprise: _selectedEntrepriseId!,
        idProduit: _selectedProduitId!,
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

  // Mettre à jour l'entrepôt sélectionné
  void _updateSelectedEntrepot(String? entrepotId) {
    if (_selectedEntrepotId == entrepotId)
      return; // Éviter de recharger si c'est le même entrepôt

    setState(() {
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

    setState(() {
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

  // Méthode pour imprimer le rapport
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
                const SizedBox(height: 4),

                // Filtres (période, entrepôt, entreprise, produit)
                Row(
                  children: [
                    // Sélecteur de période
                    SelecteurDePeriode(
                      borderRadius: 6,
                      height: 48,
                      startDate: _startDate,
                      endDate: _endDate,
                      onPeriodSelected: _updatePeriod,
                      selectedColor: AppColors.vert,
                      firstDate: DateTime(2020, 1, 1),
                      lastDate: DateTime.now(),
                    ),

                    const SizedBox(width: 16),
                   
                    ElevatedButton.icon(
                      onPressed: _rapportData != null ? _imprimerRapport : null,
                      icon: const Icon(Icons.print, size: 18),
                      label: const Text('Imprimer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.vert,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 22),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Sélecteur d'entrepôt
                    Expanded(
                      child: _buildEntrepotDropdown(theme),
                    ),

                    const SizedBox(width: 16),

                    // Sélecteur d'entreprise
                    Expanded(
                      child: _buildEntrepriseDropdown(theme),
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
                color: AppColors.vert,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.vert.withOpacity(0.3),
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

  // Construction des informations du produit (maintenant dans l'en-tête fixe)
  Widget _buildHeaderInfos(ThemeData theme) {
    if (_rapportData == null) return const SizedBox.shrink();

    final infosProduit =
        Map<String, dynamic>.from(_rapportData!['infosProduit']);
    final entrepriseInfo =
        Map<String, dynamic>.from(_rapportData!['entreprise']);
    final entrepotInfo = Map<String, dynamic>.from(_rapportData!['entrepot']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.warehouse, color: theme.colorScheme.onPrimary),
            const SizedBox(width: 4),
            Text(
              infosProduit['nom'] ?? 'Produit',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '• ${entrepriseInfo['nom']} • ${entrepotInfo['nom']}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onPrimary.withOpacity(0.8),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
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
                Icons.inventory,
                theme,
                warning: (infosProduit['stockActuel'] ?? 0) <=
                    (infosProduit['seuilCritique'] ?? 0),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                'Seuil Critique',
                '${infosProduit['seuilCritique']} ${infosProduit['unite']}',
                Icons.warning_amber,
                theme,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoCard(
                'Marque/Modèle',
                '${infosProduit['marque'] ?? ''} ${infosProduit['modele'] ?? ''}'
                        .trim()
                        .isEmpty
                    ? 'Non spécifié'
                    : '${infosProduit['marque'] ?? ''} ${infosProduit['modele'] ?? ''}'
                        .trim(),
                Icons.branding_watermark,
                theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // En-tête du tableau
        Container(
          decoration: BoxDecoration(
            color: theme.primaryColor.withOpacity(0.1),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
          child: Row(
            children: [
              _buildHeaderCell('Date', flex: 2),
              _buildHeaderCell('Stock Initial', flex: 2),
              _buildHeaderCell('Entrées', flex: 2),
              _buildHeaderCell('Sorties', flex: 2),
              _buildHeaderCell('Ajustements', flex: 2),
              _buildHeaderCell('Mouvement\nNet', flex: 2),
              _buildHeaderCell('Nombre\nOpérations', flex: 2),
              _buildHeaderCell('Stock Final', flex: 2),
            ],
          ),
        ),
      ],
    );
  }

  // Construction d'une carte d'information
  Widget _buildInfoCard(
      String title, String value, IconData icon, ThemeData theme,
      {bool warning = false}) {
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 8, top: 2, bottom: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: warning
                ? Colors.amber[700]
                : theme.colorScheme.onPrimary.withOpacity(0.8),
            size: 16,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimary.withOpacity(0.8),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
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

  // Construction du contenu scrollable (uniquement le tableau)
  Widget _buildScrollableContent(ThemeData theme) {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.vert),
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
                backgroundColor: MaterialStateProperty.all(AppColors.vert),
              ),
              onPressed: _loadInitialData,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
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

    // Afficher le tableau des mouvements (maintenant scrollable)
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: WidgetRapportParProduitOrdiYedie(
        mouvements: mouvementsFiltres,
        infosProduit: Map<String, dynamic>.from(_rapportData!['infosProduit']),
        periode: DateTimeRange(start: _startDate, end: _endDate),
        onJourSelectionne: (jour) {
          // Action lors de la sélection d'un jour (pour afficher plus de détails)
          print('Jour sélectionné: $jour');
          _showJourDetails(jour, mouvementsFiltres);
        },
      ),
    );
  }

  // Construction du dropdown pour sélectionner un entrepôt
  Widget _buildEntrepotDropdown(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedEntrepotId,
          hint: const Text("Sélectionner un entrepôt"),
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
              child: RichText(
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text:
                          entreprise['nomEntreprise'] ?? 'Entreprise sans nom',
                      style: theme.textTheme.bodyLarge,
                    ),
                    TextSpan(
                      text: ' (${entreprise['nombreProduits']} produits)',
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
              value: produit['idProduit'],
              child: RichText(
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: produit['nomProduit'] ?? 'Produit sans nom',
                      style: theme.textTheme.bodyLarge,
                    ),
                    TextSpan(
                      text:
                          ' (${produit['categorieNom']}) - ${produit['quantiteEnStock']} ${produit['unite']}',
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

  // Afficher les détails d'un jour spécifique
  void _showJourDetails(DateTime jour, List<Map<String, dynamic>> mouvements) {
    // Trouver le mouvement pour ce jour
    final mouvementJour = mouvements.firstWhere(
      (m) => DateUtils.isSameDay(m['date'] as DateTime, jour),
      orElse: () => <String, dynamic>{},
    );

    if (mouvementJour.isEmpty) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.calendar_today, color: AppColors.vert),
              const SizedBox(width: 8),
              Text(
                'Détails du ${DateFormat('dd/MM/yyyy').format(jour)}',
                style: TextStyle(color: AppColors.vert),
              ),
            ],
          ),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Stock Initial',
                    '${mouvementJour['stockDebut']} ${_rapportData!['infosProduit']['unite']}'),
                _buildDetailRow('Entrées',
                    '${mouvementJour['entrees']} ${_rapportData!['infosProduit']['unite']}',
                    isPositive: (mouvementJour['entrees'] ?? 0) > 0),
                _buildDetailRow('Sorties',
                    '${mouvementJour['sorties']} ${_rapportData!['infosProduit']['unite']}',
                    isNegative: (mouvementJour['sorties'] ?? 0) > 0),
                _buildDetailRow('Ajustements',
                    '${mouvementJour['ajustements']} ${_rapportData!['infosProduit']['unite']}',
                    isPositive: (mouvementJour['ajustements'] ?? 0) > 0,
                    isNegative: (mouvementJour['ajustements'] ?? 0) < 0),
                _buildDetailRow('Mouvement Net',
                    '${mouvementJour['mouvementNet']} ${_rapportData!['infosProduit']['unite']}',
                    isPositive: (mouvementJour['mouvementNet'] ?? 0) > 0,
                    isNegative: (mouvementJour['mouvementNet'] ?? 0) < 0),
                _buildDetailRow('Nombre d\'Opérations',
                    '${mouvementJour['nombreOperations']}'),
                _buildDetailRow('Stock Final',
                    '${mouvementJour['stockFin']} ${_rapportData!['infosProduit']['unite']}',
                    isWarning: (mouvementJour['stockFin'] ?? 0) <=
                        (_rapportData!['infosProduit']['seuilCritique'] ?? 0)),

                // Détails des opérations si disponibles
                if (mouvementJour['details'] != null) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text('Détails des Opérations',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: AppColors.vert)),
                  const SizedBox(height: 8),
                  _buildOperationsDetails(mouvementJour['details']),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Fermer', style: TextStyle(color: AppColors.vert)),
            ),
          ],
        );
      },
    );
  }

  // Construire une ligne de détail
  Widget _buildDetailRow(String label, String value,
      {bool isPositive = false,
      bool isNegative = false,
      bool isWarning = false}) {
    Color valueColor = Colors.black87;
    if (isPositive) valueColor = Colors.green[700]!;
    if (isNegative) valueColor = Colors.red[700]!;
    if (isWarning) valueColor = Colors.amber[800]!;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value,
              style: TextStyle(color: valueColor, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // Construire les détails des opérations
  Widget _buildOperationsDetails(Map<String, dynamic> details) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (details['entreesDetails'] != null &&
            (details['entreesDetails'] as List).isNotEmpty) ...[
          Text('Entrées:',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.green[700])),
          ...((details['entreesDetails'] as List).map((entree) => Padding(
                padding: const EdgeInsets.only(left: 16, top: 2),
                child: Text(
                    '• ${entree['quantite']} ${_rapportData!['infosProduit']['unite']} - ${entree['codeEntree']} (${entree['fournisseur'] ?? 'N/A'})'),
              ))),
          const SizedBox(height: 8),
        ],
        if (details['sortiesDetails'] != null &&
            (details['sortiesDetails'] as List).isNotEmpty) ...[
          Text('Sorties:',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.red[700])),
          ...((details['sortiesDetails'] as List).map((sortie) => Padding(
                padding: const EdgeInsets.only(left: 16, top: 2),
                child: Text(
                    '• ${sortie['quantite']} ${_rapportData!['infosProduit']['unite']} - ${sortie['codeSortie']} (${sortie['destinataire'] ?? 'N/A'})'),
              ))),
          const SizedBox(height: 8),
        ],
        if (details['ajustementsDetails'] != null &&
            (details['ajustementsDetails'] as List).isNotEmpty) ...[
          Text('Ajustements:',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.orange[700])),
          ...((details['ajustementsDetails'] as List)
              .map((ajustement) => Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2),
                    child: Text(
                        '• ${ajustement['quantiteAjustee']} ${_rapportData!['infosProduit']['unite']} - ${ajustement['codeAjustement']} (${ajustement['motifAjustement']})'),
                  ))),
        ],
      ],
    );
  }
}
