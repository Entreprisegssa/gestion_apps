import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/models/Model_stat_ecran_p_u.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_prix_u_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/ajouter_prix_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/historique_prix_ordi.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionPrixOrdi extends StatefulWidget {
  const GestionPrixOrdi({super.key});

  @override
  State<GestionPrixOrdi> createState() => _GestionPrixOrdiState();
}

class _GestionPrixOrdiState extends State<GestionPrixOrdi> {
  // Contrôleurs et variables d'état
  final TextEditingController _searchController = TextEditingController();
  final _donneesProduit = DonneesProduitEcranDeGestionEtCategoriproduit();
  final _prixUtils = PrixUtils();

  // Méthode pour gérer l'affichage et la fermeture du panneau d'ajout de prix
  OverlayEntry? _overlayEntry;

  // Variables pour le filtrage et le tri
  String _categorieSelectionnee = 'Tous';
  String _sortBy = 'Nom';
  bool _sortAscending = true;
  List<ModelPorduitEcranDeLecranDeGestion> _produitsFiltres = [];

  // Variable pour vérifier si des produits sont disponibles
  bool _produitsDisponibles = false;

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManagePrices = false;

  @override
  void initState() {
    super.initState();
    // Vérifier si des produits existent dans la base de données
    _verifierRole();
    _chargerDonnees();
  }

  // Vérifier le rôle de l'utilisateur et ses permissions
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

  Future<void> _chargerDonnees() async {
    try {
      // Charger les catégories d'abord
      await _donneesProduit.chargerCategories();
      print("Catégories chargées: ${_donneesProduit.categories.length}");

      // Puis charger les produits
      await _donneesProduit.chargerProduits();
      print("Produits chargés: ${_donneesProduit.produits.length}");

      // Vérifier les catégories pour chaque produit
      for (var produit in _donneesProduit.produits) {
        print(
            "Produit ${produit.nomProduit} - Catégories: ${produit.categorieproduit.length}");
        for (var cat in produit.categorieproduit) {
          print("  - ${cat.nomCategorie}");
        }
      }

      setState(() {
        _produitsDisponibles = _donneesProduit.produits.isNotEmpty;
        _applyFilters();
      });
    } catch (e) {
      print("Erreur lors du chargement des données: $e");
      setState(() {
        _produitsDisponibles = false;
        _produitsFiltres = [];
      });
    }
  }

  // Fermer proprement l'overlay
  void _closeOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
  }

  @override
  void dispose() {
    _closeOverlay();
    _searchController.dispose();
    super.dispose();
  }

  // Méthode pour appliquer les filtres (recherche et catégorie)
  void _applyFilters() {
    setState(() {
      // Si aucun produit n'est disponible, ne pas appliquer de filtres
      if (!_produitsDisponibles) {
        _produitsFiltres = [];
        return;
      }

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

  // Méthode pour afficher l'historique des prix d'un produit
  void _showPriceHistory(ModelPorduitEcranDeLecranDeGestion produit) {
    // Fermer le panneau s'il est déjà ouvert
    _closeOverlay();

    // Créer un nouvel OverlayEntry pour l'historique des prix
    _overlayEntry = OverlayEntry(
      builder: (context) => HistoriquePrixOrdi(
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
    // Fermer le panneau s'il est déjà ouvert
    _closeOverlay();

    // Pour le débogage
    print(
        'Affichage du panneau pour ${isPrixVente ? "prix de vente" : "prix d\'achat"}');

    if (!mounted) return;

    // Créer un nouvel OverlayEntry
    _overlayEntry = OverlayEntry(
      builder: (context) => AjouterPrixOrdi(
        onPriceAdded: (priceData) async {
          // Traiter les données du prix ajouté
          print('Nouveau prix ajouté: $priceData');
          await _chargerDonnees();

          // Mettre à jour les données et l'UI
          setState(() {
            // Après avoir ajouté un prix, des produits sont disponibles
            _produitsDisponibles = true;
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
          final double prixA =
              a.prixAchatActuel != null ? a.prixAchatActuel!.prixAchat : 0;
          final double prixB =
              b.prixAchatActuel != null ? b.prixAchatActuel!.prixAchat : 0;
          return _sortAscending
              ? prixA.compareTo(prixB)
              : prixB.compareTo(prixA);
        });
        break;
      case 'Prix de vente':
        _produitsFiltres.sort((a, b) {
          final double prixA =
              a.prixVenteActuel != null ? a.prixVenteActuel!.prixVente : 0;
          final double prixB =
              b.prixVenteActuel != null ? b.prixVenteActuel!.prixVente : 0;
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

    // Si aucun produit n'est disponible, réinitialiser les statistiques à zéro
    if (!_produitsDisponibles) {
      stats['totalPrixAchat'] = 0;
      stats['totalPrixVente'] = 0;
      stats['totalMarge'] = 0;
      stats['margeMoyenne'] = 0;
      stats['produitsAvecPrix'] = 0;
      stats['totalProduits'] = 0;
    }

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

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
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
                        fontSize: 24,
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
                            size: 20,
                          ),
                          label: const Text('Ajouter prix de vente'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.vert,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                          onPressed: () {
                            _showAddPricePanel(isPrixVente: true);
                          },
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          icon: const Icon(
                            Icons.shopping_cart_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                          label: const Text('Ajouter prix d\'achat'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                          onPressed: () {
                            _showAddPricePanel(isPrixVente: false);
                          },
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Statistiques
                Row(
                  children: [
                    Expanded(
                      child: ModelStatEcranPU(
                        title: 'Produits',
                        value: !_produitsDisponibles
                            ? "0"
                            : "${statistics['produitsAvecPrix']}",
                        icon: Icons.inventory_2,
                        color: AppColors.vert,
                        subtitle: !_produitsDisponibles
                            ? "Aucun produit disponible"
                            : "${statistics['produitsAffiches']} produits affichés",
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ModelStatEcranPU(
                        title: 'Marge Moyenne',
                        value: statistics['margeMoyenne'].toStringAsFixed(1),
                        icon: Icons.trending_up,
                        color: Colors.orange,
                        unit: '%',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ModelStatEcranPU(
                        title: 'Total Prix d\'Achat',
                        value: _prixUtils.formatPrice(
                            (statistics['totalPrixAchat'] as num).toDouble()),
                        icon: Icons.shopping_cart,
                        color: Colors.blue,
                        unit: 'F',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ModelStatEcranPU(
                        title: 'Total Prix de Vente',
                        value: _prixUtils.formatPrice(
                            (statistics['totalPrixVente'] as num).toDouble()),
                        icon: Icons.point_of_sale,
                        color: Colors.teal,
                        unit: 'F',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Filtres (Recherche et Catégories)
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
                    const SizedBox(width: 16),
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
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Tableau des prix
                Expanded(
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        // En-tête du tableau
                        ModelHeaderTableauPrix(
                          sortBy: _sortBy,
                          sortAscending: _sortAscending,
                          onSortByPrixAchat: () {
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
                          onSortByPrixVente: () {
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
                          onSortByMarge: () {
                            setState(() {
                              if (_sortBy == 'Marge') {
                                _sortAscending = !_sortAscending;
                              } else {
                                _sortBy = 'Marge';
                                _sortAscending = true;
                              }
                              _sortProducts();
                            });
                          },
                          onSortByPourcentageMarge: () {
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
                        ),

                        // Corps du tableau
                        Expanded(
                          child: _produitsFiltres.isEmpty
                              ? ModelEtatVideProduits(
                                  produitsExistent: _produitsDisponibles,
                                )
                              : ListView.builder(
                                  itemCount: _produitsFiltres.length,
                                  itemBuilder: (context, index) {
                                    final produit = _produitsFiltres[index];
                                    return _buildProductPriceRow(produit);
                                  },
                                ),
                        ),

                        // Pied de page du tableau
                        ModelFooterTableauPrix(
                          nombreProduits: _produitsFiltres.length,
                          onExport: _exportData,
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

  // Construction d'une ligne de produit pour le tableau
  Widget _buildProductPriceRow(ModelPorduitEcranDeLecranDeGestion produit) {
    final prixAchat = produit.prixAchatActuel?.prixAchat ?? 0;
    final prixVente = produit.prixVenteActuel?.prixVente ?? 0;
    final margin = produit.marge;
    final marginPercent = produit.pourcentageMarge;

    // Dans _buildProductPriceRow
    print(
        "Catégories pour ${produit.nomProduit}: ${produit.categorieproduit.length}");

    final categorie = produit.categorieproduit.isNotEmpty
        ? produit.categorieproduit.first.nomCategorie
        : null;

    print("Catégorie sélectionnée: $categorie");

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
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 20.0),
        child: Row(
          children: [
            // Nom du produit et référence
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produit.nomProduit,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        produit.reference ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if (categorie != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _prixUtils
                                .getCategoryColor(categorie)
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            categorie,
                            style: TextStyle(
                              fontSize: 10,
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
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (prixAchat == 0)
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle_outline,
                        size: 16,
                        color: Colors.deepOrange,
                      ),
                      onPressed: (_isAdmin || _canManagePrices)
                          ? () {
                              _showAddPricePanel(
                                  isPrixVente: false,
                                  produitInitial: produit.nomProduit);
                            }
                          : () {
                              _afficherMessagePermission();
                            },
                      tooltip: 'Ajouter un prix d\'achat',
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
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
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (prixVente == 0)
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle_outline,
                        size: 16,
                        color: AppColors.vert,
                      ),
                      onPressed: (_isAdmin || _canManagePrices)
                          ? () {
                              _showAddPricePanel(
                                  isPrixVente: true,
                                  produitInitial: produit.nomProduit);
                            }
                          : () {
                              _afficherMessagePermission();
                            },
                      tooltip: 'Ajouter un prix de vente',
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),

            // Marge
            Expanded(
              flex: 2,
              child: Text(
                margin != 0 ? '${_prixUtils.formatPrice(margin)} F' : '—',
                style: TextStyle(
                  color: _prixUtils.getMarginColor(margin),
                  fontWeight: margin != 0 ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),

            // Pourcentage de marge
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  if (marginPercent > 0) ...[
                    Flexible(
                      flex: 3,
                      child: Container(
                        height: 6,
                        width: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: Colors.grey.shade200,
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: _prixUtils.getWidthFactor(marginPercent),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: _prixUtils
                                  .getMarginPercentColor(marginPercent),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                    ),
                  ),
                ],
              ),
            ),

            // Actions
            SizedBox(
              width: 80,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Bouton d'historique des prix
                  IconButton(
                    icon: const Icon(
                      Icons.history_outlined,
                      size: 20,
                      color: AppColors.vert,
                    ),
                    onPressed: () {
                      _showPriceHistory(produit);
                    },
                    tooltip: 'Historique des prix',
                  ),
                  // Menu d'options supplémentaires
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert,
                      size: 20,
                      color: AppColors.gris,
                    ),
                    onSelected: (value) {
                      bool canManagePrices = _isAdmin || _canManagePrices;
                      if (!canManagePrices) {
                        _afficherMessagePermission();
                        return;
                      }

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
                                color: AppColors.vert),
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
                                color: Colors.deepOrange),
                            SizedBox(width: 8),
                            Text('Ajouter prix d\'achat'),
                          ],
                        ),
                      ),
                    ],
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

// Widget pour afficher l'état vide des produits
class ModelEtatVideProduits extends StatelessWidget {
  final bool produitsExistent;

  const ModelEtatVideProduits({Key? key, this.produitsExistent = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 60,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            produitsExistent
                ? 'Aucun produit ne correspond à votre recherche'
                : 'Aucun produit disponible',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            produitsExistent
                ? 'Modifiez vos filtres pour voir plus de produits'
                : 'Veuillez ajouter des produits pour commencer à gérer vos prix',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
}
