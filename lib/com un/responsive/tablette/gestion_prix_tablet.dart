import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/models/Model_stat_ecran_p_u.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_prix_u_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/ajouter_prix_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/historique_prix_tablet.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionPrixTablet extends StatefulWidget {
  const GestionPrixTablet({super.key});

  @override
  State<GestionPrixTablet> createState() => _GestionPrixTabletState();
}

class _GestionPrixTabletState extends State<GestionPrixTablet> {
  // Contrôleurs et variables d'état
  final TextEditingController _searchController = TextEditingController();
  final _donneesProduit = DonneesProduitEcranDeGestionEtCategoriproduit();
  final _prixUtils = PrixUtils();

  String _categorieSelectionnee = 'Tous';
  String _sortBy = 'Nom';
  bool _sortAscending = true;
  List<ModelPorduitEcranDeLecranDeGestion> _produitsFiltres = [];
  // Méthode pour gérer l'affichage et la fermeture du panneau d'ajout de prix
  OverlayEntry? _overlayEntry;
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;

  bool _canManagePrices = false;

  void _closeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  void initState() {
    super.initState();
    // Initialiser la liste des produits filtrés
    _produitsFiltres = _donneesProduit.produits;
    _applyFilters();
    _chargerDonnees();
    _verifierRole();
  }

  @override
  void dispose() {
    _closeOverlay();
    _searchController.dispose();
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

      setState(() {
        _produitsFiltres = _donneesProduit.produits;
        _applyFilters();
      });
    } catch (e) {
      print("Erreur lors du chargement des données: $e");
      setState(() {
        _produitsFiltres = [];
      });
    }
  }

  // Méthode pour afficher l'historique des prix d'un produit
  void _showPriceHistory(ModelPorduitEcranDeLecranDeGestion produit) {
    // Fermer le panneau s'il est déjà ouvert
    _closeOverlay();

    // Créer un nouvel OverlayEntry pour l'historique des prix
    _overlayEntry = OverlayEntry(
      builder: (context) => HistoriquePrixTablet(
        produitInitial: produit.nomProduit,
        onClose: _closeOverlay,
      ),
    );

    // Insérer l'overlay dans le contexte
    Overlay.of(context).insert(_overlayEntry!);
  }

  // Méthode pour afficher le panneau d'ajout de prix (vente ou achat)
  void _showAddPricePanel({bool isPrixVente = true, String? produitInitial}) {
    bool canManagePrices = _isAdmin || _canManagePrices;
    if (!canManagePrices) {
      _afficherMessagePermission();
      return;
    }
    //
    // Fermer le panneau s'il est déjà ouvert
    _closeOverlay();

    // Pour le débogage
    print(
        'Affichage du panneau pour ${isPrixVente ? "prix de vente" : "prix d\'achat"}');

    if (!mounted) return;

    // Créer un nouvel OverlayEntry
    _overlayEntry = OverlayEntry(
      builder: (context) => AjouterPrixTablet(
        onPriceAdded: (priceData) async {
          // Traiter les données du prix ajouté
          print('Nouveau prix ajouté: $priceData');
          await _chargerDonnees();

          // Mettre à jour les données et l'UI
          setState(() {
            _applyFilters();
          });
        },
        onClose: _closeOverlay,
        isPrixVente: isPrixVente,
        produitInitial: produitInitial,
      ),
    );

    // Insérer l'overlay dans le contexte
    Overlay.of(context).insert(_overlayEntry!);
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

  @override
  Widget build(BuildContext context) {
    final statistics = _getStatistics();
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(4.0), // Padding réduit pour tablette
        child: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: AppColors.vert.withOpacity(0.09),
                spreadRadius: 5,
                blurRadius: 2,
                offset: const Offset(0, 0),
              ),
            ],
            color: AppColors.gris.withOpacity(0.04),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En-tête avec titre et boutons d'action
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Gestion des Prix Unitaires',
                      style: TextStyle(
                        fontSize: 20, // Taille de police réduite pour tablette
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    // Deux boutons séparés pour les actions de prix
                    Row(
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(
                            Icons.point_of_sale_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: const Text('Prix de vente'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.vert,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                          ),
                          onPressed: (_isAdmin || _canManagePrices)
                              ? () {
                                  _showAddPricePanel(
                                    isPrixVente: true,
                                  );
                                }
                              : () {
                                  _afficherMessagePermission();
                                },
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          icon: const Icon(
                            Icons.shopping_cart_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: const Text('Prix d\'achat'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                          ),
                          onPressed: (_isAdmin || _canManagePrices)
                              ? () {
                                  _showAddPricePanel(
                                    isPrixVente: false,
                                  );
                                }
                              : () {
                                  _afficherMessagePermission();
                                },
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16), // Espacement réduit

                // Statistiques - 2 par ligne sur tablette
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 200,
                      child: ModelStatEcranPU(
                        title: 'Marge Moyenne',
                        value: statistics['margeMoyenne'].toStringAsFixed(1),
                        icon: Icons.trending_up,
                        color: Colors.orange,
                        unit: '%',
                        compact: true,
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: ModelStatEcranPU(
                        title: 'Total Prix d\'Achat',
                        value: _prixUtils
                            .formatPrice(statistics['totalPrixAchat']),
                        icon: Icons.shopping_cart,
                        color: Colors.blue,
                        unit: 'F',
                        compact: true,
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: ModelStatEcranPU(
                        title: 'Total Prix de Vente',
                        value: _prixUtils
                            .formatPrice(statistics['totalPrixVente']),
                        icon: Icons.point_of_sale,
                        color: Colors.teal,
                        unit: 'F',
                        compact: true,
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: ModelStatEcranPU(
                        title: 'Produits',
                        value: statistics['produitsAvecPrix'].toString(),
                        icon: Icons.inventory_2,
                        color: AppColors.vert,

                        compact: true, // Mode compact pour tablette
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Filtres (Recherche et Catégories) - alignés horizontalement
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ModelChampsDeRecherche(
                        controller: _searchController,
                        hintText: 'Rechercher un produit...',
                        onChanged: (value) {
                          _applyFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: ChampsSelectionSinguliere(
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
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Tableau des prix
                Expanded(
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                          12), // Rayon réduit pour tablette
                    ),
                    child: Column(
                      children: [
                        // En-tête du tableau - adaptation pour tablette
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(12),
                              topRight: Radius.circular(12),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                flex:
                                    4, // Plus d'espace pour le nom sur tablette
                                child: Text(
                                  'Produit',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.gris,
                                    fontSize: 13, // Taille de police réduite
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (_sortBy == 'Prix d\'achat') {
                                        _sortAscending = !_sortAscending;
                                      } else {
                                        _sortBy = 'Prix d\'achat';
                                        _sortAscending = true;
                                      }
                                      _sortProducts();
                                    });
                                  },
                                  child: Row(
                                    children: [
                                      const Text(
                                        'P. Achat',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.gris,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (_sortBy == 'Prix d\'achat')
                                        Icon(
                                          _sortAscending
                                              ? Icons.arrow_upward
                                              : Icons.arrow_downward,
                                          size: 12,
                                          color: AppColors.vert,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (_sortBy == 'Prix de vente') {
                                        _sortAscending = !_sortAscending;
                                      } else {
                                        _sortBy = 'Prix de vente';
                                        _sortAscending = true;
                                      }
                                      _sortProducts();
                                    });
                                  },
                                  child: Row(
                                    children: [
                                      const Text(
                                        'P. Vente',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.gris,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (_sortBy == 'Prix de vente')
                                        Icon(
                                          _sortAscending
                                              ? Icons.arrow_upward
                                              : Icons.arrow_downward,
                                          size: 12,
                                          color: AppColors.vert,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (_sortBy == '% Marge') {
                                        _sortAscending = !_sortAscending;
                                      } else {
                                        _sortBy = '% Marge';
                                        _sortAscending = true;
                                      }
                                      _sortProducts();
                                    });
                                  },
                                  child: Row(
                                    children: [
                                      const Text(
                                        '% Marge',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.gris,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (_sortBy == '% Marge')
                                        Icon(
                                          _sortAscending
                                              ? Icons.arrow_upward
                                              : Icons.arrow_downward,
                                          size: 12,
                                          color: AppColors.vert,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(
                                  width: 50), // Espace réduit pour les actions
                            ],
                          ),
                        ),

                        // Corps du tableau
                        Expanded(
                          child: _produitsFiltres.isEmpty
                              ? const ModelEtatVideProduits(
                                  suggestion:
                                      'Modifiez vos filtres ou ajoutez des prix',
                                )
                              : ListView.builder(
                                  itemCount: _produitsFiltres.length,
                                  itemBuilder: (context, index) {
                                    final produit = _produitsFiltres[index];
                                    return _buildProductPriceRowTablet(produit);
                                  },
                                ),
                        ),

                        // Pied de page du tableau
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '${_produitsFiltres.length} produit${_produitsFiltres.length > 1 ? 's' : ''} affiché${_produitsFiltres.length > 1 ? 's' : ''}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                icon: const Icon(Icons.file_download_outlined,
                                    size: 16),
                                label: const Text('Exporter',
                                    style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.vert,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                ),
                                onPressed: _exportData,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Construction d'une ligne de produit adaptée pour tablette
  Widget _buildProductPriceRowTablet(
      ModelPorduitEcranDeLecranDeGestion produit) {
    final prixAchat = produit.prixAchatActuel?.prixAchat ?? 0;
    final prixVente = produit.prixVenteActuel?.prixVente ?? 0;
    final marginPercent = produit.pourcentageMarge;

    // Définir la catégorie principale à afficher
    final categorie = produit.categorieproduit.isNotEmpty
        ? produit.categorieproduit.first.nomCategorie
        : null;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
        child: Row(
          children: [
            // Nom du produit et référence
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produit.nomProduit,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        produit.reference ?? '',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if (categorie != null) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: _prixUtils
                                .getCategoryColor(categorie)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            categorie,
                            style: TextStyle(
                              fontSize: 9,
                              color: _prixUtils.getCategoryColor(categorie),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Prix d'achat
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  Text(
                    prixAchat > 0
                        ? '${_prixUtils.formatPrice(prixAchat)} F'
                        : '—',
                    style: TextStyle(
                      color: prixAchat > 0 ? Colors.black87 : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 2),
                  if (prixAchat == 0)
                    InkWell(
                      onTap: () {
                        _showAddPricePanel(
                            isPrixVente: false,
                            produitInitial: produit.nomProduit);
                      },
                      child: const Icon(
                        Icons.add_circle_outline,
                        size: 14,
                        color: Colors.deepOrange,
                      ),
                    ),
                ],
              ),
            ),

            // Prix de vente
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  Text(
                    prixVente > 0
                        ? '${_prixUtils.formatPrice(prixVente)} F'
                        : '—',
                    style: TextStyle(
                      color: prixVente > 0 ? Colors.black87 : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 2),
                  if (prixVente == 0)
                    InkWell(
                      onTap: () {
                        _showAddPricePanel(
                            isPrixVente: true,
                            produitInitial: produit.nomProduit);
                      },
                      child: const Icon(
                        Icons.add_circle_outline,
                        size: 14,
                        color: AppColors.vert,
                      ),
                    ),
                ],
              ),
            ),

            // Pourcentage de marge avec barre visuelle
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  if (marginPercent > 0) ...[
                    Container(
                      height: 5,
                      width: 40, // Largeur réduite pour tablette
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2.5),
                        color: Colors.grey.shade200,
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: _prixUtils.getWidthFactor(marginPercent),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2.5),
                            color:
                                _prixUtils.getMarginPercentColor(marginPercent),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    marginPercent != 0
                        ? '${marginPercent.toStringAsFixed(1)}%'
                        : '—',
                    style: TextStyle(
                      color: _prixUtils.getMarginPercentColor(marginPercent),
                      fontWeight: marginPercent != 0
                          ? FontWeight.w500
                          : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            // Actions
            SizedBox(
              width: 50, // Largeur réduite pour tablette
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(
                        Icons.history_outlined,
                        size: 16,
                        color: AppColors.vert,
                      ),
                      onPressed: () {
                        // Afficher l'historique des prix
                        _showPriceHistory(produit);
                      },
                      tooltip: 'Historique des prix',
                    ),
                  ),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.more_vert,
                        size: 16,
                        color: AppColors.gris,
                      ),
                      onSelected: (value) {
                        if (value == 'vente') {
                          _showAddPricePanel(
                              isPrixVente: true,
                              produitInitial: produit.nomProduit);
                        } else if (value == 'achat') {
                          _showAddPricePanel(
                              isPrixVente: false,
                              produitInitial: produit.nomProduit);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem<String>(
                          value: 'vente',
                          child: Row(
                            children: [
                              Icon(Icons.point_of_sale_outlined,
                                  color: AppColors.vert, size: 16),
                              SizedBox(width: 8),
                              Text('Ajouter prix de vente',
                                  style: TextStyle(fontSize: 12)),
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
                              Text('Ajouter prix d\'achat',
                                  style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
