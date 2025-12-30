import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/models/Model_stat_ecran_p_u.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_prix_u_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/ajouter_prix_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/historique_prix_phone.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionPrixPhone extends StatefulWidget {
  const GestionPrixPhone({super.key});

  @override
  State<GestionPrixPhone> createState() => _GestionPrixPhoneState();
}

class _GestionPrixPhoneState extends State<GestionPrixPhone> {
  // Contrôleurs et variables d'état
  final TextEditingController _searchController = TextEditingController();
  final _donneesProduit = DonneesProduitEcranDeGestionEtCategoriproduit();
  final _prixUtils = PrixUtils();

  String _categorieSelectionnee = 'Tous';
  String _sortBy = 'Nom';
  bool _sortAscending = true;
  List<ModelPorduitEcranDeLecranDeGestion> _produitsFiltres = [];
  bool _isFiltersExpanded = false;

  // Pour la vue mobile
  final ScrollController _scrollController = ScrollController();
    final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManagePrices = false;

  @override
  void initState() {
    super.initState();
    // Initialiser la liste des produits filtrés
    _chargerDonnees();
    _verifierRole(); // This will load data and update _produitsFiltres properly
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _verifierRole() async {
    try {
      // Récupérer le profil de l'utilisateur connecté
      var profilResult = await _profilService.getCurrentUserProfile();

      if (profilResult['success'] &&
          profilResult['data'] != null &&
          profilResult['data']['roleFlags'] != null) {
        _roleFlags = Map<String, bool>.from(profilResult['data']['roleFlags']);
      } else {
        // Valeurs par défaut si impossible d'obtenir les roleFlags
        _roleFlags = {
          'isAdmin': false,
          'isControleur': false,
          'canManagePrices': false,
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;

        _canManagePrices = _roleFlags['canManagePrices'] ?? false;
      });
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
    }
  }

  // Afficher un message quand l'utilisateur n'a pas la permission
  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Vous n\'avez pas les droits pour effectuer cette action'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // Méthode pour appliquer les filtres (recherche et catégorie)
  void _applyFilters() {
    setState(() {
      // Filtrer par catégorie
      final List<ModelPorduitEcranDeLecranDeGestion> produitsCategorieFiltre =
          _donneesProduit.getProduitsByCategorie(_categorieSelectionnee);

      // Filtrer par recherche
      if (_searchController.text.isNotEmpty) {
        _produitsFiltres = _donneesProduit
            .getProduitsBySearch(_searchController.text)
            .where((p) => produitsCategorieFiltre.contains(p))
            .toList();
      } else {
        _produitsFiltres = produitsCategorieFiltre;
      }

      // Appliquer le tri
      _sortProducts();
    });
  }

  Future<void> _chargerDonnees() async {
    try {
      // Charger les catégories d'abord
      await _donneesProduit.chargerCategories();
      print("Catégories chargées: ${_donneesProduit.categories.length}");

      // Puis charger les produits
      await _donneesProduit.chargerProduits();
      print("Produits chargés: ${_donneesProduit.produits.length}");

      // Check if the widget is still mounted before calling setState
      if (mounted) {
        setState(() {
          _produitsFiltres = _donneesProduit.produits;
          _applyFilters();
        });
      }
    } catch (e) {
      print("Erreur lors du chargement des données: $e");
      // Also check mounted here
      if (mounted) {
        setState(() {
          _produitsFiltres = [];
        });
      }
    }
  }

  // Méthode pour trier les produits
  void _sortProducts() {
    switch (_sortBy) {
      case 'Nom':
        _produitsFiltres.sort((a, b) => _sortAscending
            ? a.nomProduit.compareTo(b.nomProduit)
            : b.nomProduit.compareTo(a.nomProduit));
        break;
      case 'Prix d\'achat':
        _produitsFiltres.sort((a, b) {
          final prixA = a.prixAchatActuel?.prixAchat ?? 0;
          final prixB = b.prixAchatActuel?.prixAchat ?? 0;
          return _sortAscending
              ? prixA.compareTo(prixB)
              : prixB.compareTo(prixA);
        });
        break;
      case 'Prix de vente':
        _produitsFiltres.sort((a, b) {
          final prixA = a.prixVenteActuel?.prixVente ?? 0;
          final prixB = b.prixVenteActuel?.prixVente ?? 0;
          return _sortAscending
              ? prixA.compareTo(prixB)
              : prixB.compareTo(prixA);
        });
        break;
      case 'Marge':
        _produitsFiltres.sort((a, b) {
          return _sortAscending
              ? a.marge.compareTo(b.marge)
              : b.marge.compareTo(a.marge);
        });
        break;
      case '% Marge':
        _produitsFiltres.sort((a, b) {
          return _sortAscending
              ? a.pourcentageMarge.compareTo(b.pourcentageMarge)
              : b.pourcentageMarge.compareTo(a.pourcentageMarge);
        });
        break;
    }
  }

  // Calculer les statistiques à afficher
  Map<String, dynamic> _getStatistics() {
    final stats = _donneesProduit.calculerStatistiquesPrix();
    stats['produitsAffiches'] = _produitsFiltres.length;
    stats['produitsSansPrix'] = _produitsFiltres
        .where((p) => p.prixVenteActuel == null || p.prixAchatActuel == null)
        .length;
    return stats;
  }

  // Méthode pour exporter les données
  void _exportData() {
    // Implémentation de l'exportation (CSV, PDF, etc.)
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Exportation des données en cours...'),
        backgroundColor: AppColors.vert,
      ),
    );
  }

  void _handleSort(String value) {
    setState(() {
      if (_sortBy == value) {
        _sortAscending = !_sortAscending;
      } else {
        _sortBy = value;
        _sortAscending = true;
      }
      _sortProducts();
    });
  }

  void _showPriceHistoryMobile(
      BuildContext context, ModelPorduitEcranDeLecranDeGestion produit) {
    // Naviguer vers l'écran d'historique des prix en mode plein écran
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HistoriquePrixMobile(
          produitInitial: produit.nomProduit,
        ),
      ),
    );
  }

  // Méthode pour afficher le formulaire d'ajout de prix de vente ou d'achat
  void _showAddPriceBottomSheet(
      {bool isPrixVente = true, String? produitInitial}) {
    bool canManagePrices = _isAdmin || _canManagePrices;
    if (!canManagePrices) {
      _afficherMessagePermission();
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Permet au bottomSheet de s'étendre
      backgroundColor:
          Colors.transparent, // Fond transparent pour les coins arrondis
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            // Ajuster pour le clavier
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: AjouterPrixMobile(
            onPriceAdded: (priceData) async {
              // Traiter les données du prix ajouté
              print('Nouveau prix ajouté: $priceData');
              await _chargerDonnees();
              // Mettre à jour les données et l'UI
              if (mounted) {
                setState(() {
                  _applyFilters();
                });
              }
            },
            isPrixVente: isPrixVente,
            produitInitial: produitInitial,
          ),
        );
      },
    );
  }

  // Menu contextuel pour choisir entre prix de vente et d'achat
  void _showPriceTypeMenu(BuildContext context, {String? produitInitial}) {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero),
            ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          value: 'vente',
          child: Row(
            children: [
              Icon(Icons.point_of_sale_outlined,
                  color: AppColors.vert, size: 20),
              const SizedBox(width: 8),
              const Text('Prix de vente'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'achat',
          child: Row(
            children: [
              Icon(Icons.shopping_cart_outlined,
                  color: Colors.deepOrange, size: 20),
              const SizedBox(width: 8),
              const Text('Prix d\'achat'),
            ],
          ),
        ),
      ],
      elevation: 8.0,
    ).then((value) {
      bool canManagePrices = _isAdmin || _canManagePrices;
      if (!canManagePrices) {
        _afficherMessagePermission();
        return;
      }
      if (value != null) {
        if (value == 'vente') {
          _showAddPriceBottomSheet(
              isPrixVente: true, produitInitial: produitInitial);
        } else if (value == 'achat') {
          _showAddPriceBottomSheet(
              isPrixVente: false, produitInitial: produitInitial);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final statistics = _getStatistics();

    return Scaffold(
      body: Column(
        children: [
          // Champ de recherche avec filtre
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: ModelChampsDeRecherche(
                    controller: _searchController,
                    hintText: 'Rechercher un produit...',
                    onChanged: (value) {
                      _applyFilters();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() {
                      _isFiltersExpanded = !_isFiltersExpanded;
                    });
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _isFiltersExpanded
                          ? AppColors.vert.withOpacity(0.1)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.filter_list,
                      color: _isFiltersExpanded
                          ? AppColors.vert
                          : Colors.grey.shade700,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Filtres étendus (catégorie et statistiques) - s'affiche/se cache au clic sur le bouton
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: _isFiltersExpanded ? 240 : 0,
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sélection de catégorie
                    const Text(
                      'Catégorie:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ChampsSelectionSinguliere(
                      availableUnits: _donneesProduit.getCategoriesNames(),
                      selectedUnit: _categorieSelectionnee,
                      onUnitSelected: (value) {
                        setState(() {
                          _categorieSelectionnee = value ?? 'Tous';
                          _applyFilters();
                        });
                      },
                      onAddNewUnit: () {
                        // Logique pour ajouter une nouvelle catégorie
                      },
                      hint: 'Catégorie',
                      showSuffixIcon: false,
                    ),

                    const SizedBox(height: 16),

                    // Statistiques
                    const Text(
                      'Résumé:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ModelStatEcranPU(
                            title: 'Produits',
                            value: statistics['produitsAvecPrix'].toString(),
                            icon: Icons.inventory_2,
                            color: AppColors.vert,
                            subtitle:
                                '${statistics['produitsAffiches']} affichés',
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ModelStatEcranPU(
                            title: 'Marge Moy.',
                            value:
                                statistics['margeMoyenne'].toStringAsFixed(1),
                            icon: Icons.trending_up,
                            color: Colors.orange,
                            unit: '%',
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // En-tête mobile avec tri
          ModelHeaderTableauPrixMobile(
            sortBy: _sortBy,
            sortAscending: _sortAscending,
            onSort: _handleSort,
          ),

          // Liste des produits sous forme de cartes
          Expanded(
            child: _produitsFiltres.isEmpty
                ? const ModelEtatVideProduitsMobile()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: _produitsFiltres.length,
                    itemBuilder: (context, index) {
                      final produit = _produitsFiltres[index];

                      // Obtenir les données du produit
                      final prixAchat = produit.prixAchatActuel?.prixAchat ?? 0;
                      final prixVente = produit.prixVenteActuel?.prixVente ?? 0;
                      final marge = produit.marge;
                      final marginPercent = produit.pourcentageMarge;

                      // Définir la catégorie principale à afficher
                      final categorie = produit.categorieproduit.isNotEmpty
                          ? produit.categorieproduit.first.nomCategorie
                          : null;

                      final categorieColor = categorie != null
                          ? _prixUtils.getCategoryColor(categorie)
                          : null;

                      // Créer la carte de produit
                      return CarteProduitMobile(
                        nomProduit: produit.nomProduit,
                        reference: produit.reference,
                        categorie: categorie,
                        categorieColor: categorieColor,
                        prixAchat: prixAchat,
                        prixVente: prixVente,
                        marge: marge,
                        pourcentageMarge: marginPercent,
                        onHistory: () =>
                            _showPriceHistoryMobile(context, produit),
                        onAddPrixVente: () => _showAddPriceBottomSheet(
                          isPrixVente: true,
                          produitInitial: produit.nomProduit,
                        ),
                        onAddPrixAchat: () => _showAddPriceBottomSheet(
                          isPrixVente: false,
                          produitInitial: produit.nomProduit,
                        ),
                        formatPrice: _prixUtils.formatPrice,
                        getMarginPercentColor: _prixUtils.getMarginPercentColor,
                        getWidthFactor: _prixUtils.getWidthFactor,
                      );
                    },
                  ),
          ),

          // Pied de page mobile avec exportation
          ModelFooterTableauPrixMobile(
            nombreProduits: _produitsFiltres.length,
            onExport: _exportData,
          ),
        ],
      ),
      floatingActionButton: Builder(
        builder: (context) => FloatingActionButton(
          onPressed: () {
            _showPriceTypeMenu(context);
          },
          backgroundColor: AppColors.vert,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// Widget CarteProduitMobile mis à jour avec les nouveaux callbacks
class CarteProduitMobile extends StatelessWidget {
  final String nomProduit;
  final String? reference;
  final String? categorie;
  final Color? categorieColor;
  final double prixAchat;
  final double prixVente;
  final double marge;
  final double pourcentageMarge;
  final VoidCallback onHistory;
  final VoidCallback onAddPrixVente;
  final VoidCallback onAddPrixAchat;
  final String Function(double) formatPrice;
  final Color Function(double) getMarginPercentColor;
  final double Function(double) getWidthFactor;

  const CarteProduitMobile({
    Key? key,
    required this.nomProduit,
    this.reference,
    this.categorie,
    this.categorieColor,
    required this.prixAchat,
    required this.prixVente,
    required this.marge,
    required this.pourcentageMarge,
    required this.onHistory,
    required this.onAddPrixVente,
    required this.onAddPrixAchat,
    required this.formatPrice,
    required this.getMarginPercentColor,
    required this.getWidthFactor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec nom du produit et actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nomProduit,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (reference != null || categorie != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              if (reference != null)
                                Text(
                                  reference!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              if (reference != null && categorie != null)
                                const SizedBox(width: 8),
                              if (categorie != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (categorieColor ?? AppColors.vert)
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    categorie!,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: categorieColor ?? AppColors.vert,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.history,
                        size: 20,
                        color: AppColors.vert,
                      ),
                      onPressed: onHistory,
                      tooltip: 'Historique des prix',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        size: 20,
                        color: Colors.grey,
                      ),
                      onSelected: (value) {
                        if (value == 'vente') {
                          onAddPrixVente();
                        } else if (value == 'achat') {
                          onAddPrixAchat();
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem<String>(
                          value: 'vente',
                          child: Row(
                            children: [
                              Icon(Icons.point_of_sale_outlined,
                                  color: AppColors.vert, size: 16),
                              SizedBox(width: 8),
                              Text('Ajouter prix de vente'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'achat',
                          child: Row(
                            children: [
                              Icon(Icons.shopping_cart_outlined,
                                  color: Colors.deepOrange, size: 16),
                              SizedBox(width: 8),
                              Text('Ajouter prix d\'achat'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Informations sur les prix
            Row(
              children: [
                // Prix d'achat
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Prix d\'achat',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            prixAchat > 0 ? '${formatPrice(prixAchat)} F' : '—',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color:
                                  prixAchat > 0 ? Colors.black87 : Colors.grey,
                            ),
                          ),
                          if (prixAchat == 0) ...[
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: onAddPrixAchat,
                              child: const Icon(
                                Icons.add_circle_outline,
                                size: 16,
                                color: Colors.deepOrange,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Prix de vente
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Prix de vente',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            prixVente > 0 ? '${formatPrice(prixVente)} F' : '—',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color:
                                  prixVente > 0 ? Colors.black87 : Colors.grey,
                            ),
                          ),
                          if (prixVente == 0) ...[
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: onAddPrixVente,
                              child: const Icon(
                                Icons.add_circle_outline,
                                size: 16,
                                color: AppColors.vert,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Informations sur la marge
            if (prixAchat > 0 && prixVente > 0) ...[
              Row(
                children: [
                  // Marge en valeur
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Marge',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatPrice(marge)} F',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Pourcentage de marge
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '% Marge',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 50,
                              height: 6,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: Colors.grey.shade200,
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: getWidthFactor(pourcentageMarge),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(3),
                                    color:
                                        getMarginPercentColor(pourcentageMarge),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${pourcentageMarge.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: getMarginPercentColor(pourcentageMarge),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
