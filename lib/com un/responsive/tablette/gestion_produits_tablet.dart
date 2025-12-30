import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/com%20un/models/model_produit_ecran_produit.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/ajouter_produit_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/modifier_produit_tablet.dart';

import 'package:gestion_apps/variable/couleur.dart';

class GestionProduitsTablet extends StatefulWidget {
  const GestionProduitsTablet({super.key});

  @override
  State<GestionProduitsTablet> createState() => _GestionProduitsTabletState();
}

class _GestionProduitsTabletState extends State<GestionProduitsTablet> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'Tous';
  String _searchQuery = '';
  final DonneesProduitEcranDeGestionEtCategoriproduit _appData =
      DonneesProduitEcranDeGestionEtCategoriproduit();
  final DonneesTableau _donneesunites = DonneesTableau();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Initialiser _isLoading à false pour éviter l'écran de chargement
  bool _isLoading = false;

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;

  bool _isControleur = false;
  bool _canManageProducts = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Charger les données en arrière-plan sans bloquer l'interface
    _loadDataFromFirebase();
    _verifierRole();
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

          'isControleur': false,
          'canManageProducts': false,
          // Autres permissions...
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;

        _isControleur = _roleFlags['isControleur'] ?? false;
        _canManageProducts = _roleFlags['canManageProducts'] ?? false;
      });

      // Charger les données une fois les rôles vérifiés
      _loadDataFromFirebase();
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      // Charger quand même les données en cas d'erreur
      _loadDataFromFirebase();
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

  /// Charge toutes les données nécessaires depuis Firebase
  Future<void> _loadDataFromFirebase() async {
    try {
      // 1. D'abord charger les catégories
      await _loadCategoriesFromFirebase();

      // 2. Ensuite charger les produits
      await _loadProductsFromFirebase();

      // Si besoin, mettre à jour l'état après chargement pour forcer un rebuild
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      // Gérer l'erreur sans changer l'état de _isLoading

      // Utiliser une référence locale au ScaffoldMessenger
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des données: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Charge les catégories depuis Firebase
  Future<void> _loadCategoriesFromFirebase() async {
    try {
      final QuerySnapshot querySnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'categories',
      );

      // Convertir les documents en objets CategorieProduit
      final List<CategorieProduit> categories = [];

      for (final doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        // Récupérer l'IconData à partir du nom de l'icône stocké
        final String iconName = data['iconName'] ?? '';
        IconData icon;

        try {
          // Utiliser l'extension String pour convertir le nom en IconData
          icon = iconName.toIconDataWithFallback();
        } catch (e) {
          // Si erreur, utiliser une icône par défaut
          icon = Icons.category;
        }

        categories.add(CategorieProduit(
          idCategorie: doc.id,
          nomCategorie: data['nomCategorie'] ?? '',
          date: data['date'] ?? Timestamp.now(),
          icon: icon,
          iconName: iconName,
        ));
      }

      // Si aucune catégorie n'existe encore, créer des catégories par défaut
      if (categories.isEmpty) {
        // Ajouter des catégories par défaut
        await _createDefaultCategories();
        return await _loadCategoriesFromFirebase(); // Recharger après création
      }

      // Mettre à jour l'état avec les catégories récupérées
      if (mounted) {
        setState(() {
          _appData.categories.clear();
          _appData.categories.addAll(categories);
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des catégories: $e');
      throw Exception('Erreur lors du chargement des catégories: $e');
    }
  }

  /// Crée des catégories par défaut si aucune n'existe encore
  Future<void> _createDefaultCategories() async {
    final List<Map<String, dynamic>> defaultCategories = [
      {
        'nomCategorie': 'Produits Chimiques',
        'iconName': 'Produits Chimiques',
        'date': Timestamp.now(),
      },
      {
        'nomCategorie': 'Équipement',
        'iconName': 'Appareil',
        'date': Timestamp.now(),
      },
      {
        'nomCategorie': 'Protection',
        'iconName': 'Protection',
        'date': Timestamp.now(),
      },
    ];

    for (final category in defaultCategories) {
      await _firebaseHelper.addDocument(
        collectionPath: 'categories',
        data: category,
      );
    }
  }

  /// Charge les produits depuis Firebase
  Future<void> _loadProductsFromFirebase() async {
    try {
      final QuerySnapshot querySnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'produits',
      );

      // Convertir les documents en objets ModelPorduitEcranDeLecranDeGestion
      final List<ModelPorduitEcranDeLecranDeGestion> produits = [];

      for (final doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        // Récupérer l'état actif (par défaut à true si non spécifié)
        final bool isActif = data['isActif'] ?? true;

        // Trouver la catégorie correspondante à partir de l'ID stocké
        final String categorieId = data['categorieId'] ?? '';
        CategorieProduit? categorie;

        if (categorieId.isNotEmpty) {
          try {
            categorie = _appData.categories.firstWhere(
              (cat) => (cat as CategorieProduit).idCategorie == categorieId,
            );
          } catch (e) {
            // Si la catégorie n'est pas trouvée, utiliser le nom comme fallback
            final String categorieNom = data['categorieNom'] ?? '';
            if (categorieNom.isNotEmpty) {
              try {
                categorie = _appData.categories.firstWhere(
                  (cat) =>
                      (cat as CategorieProduit).nomCategorie == categorieNom,
                );
              } catch (e) {
                // Si toujours pas trouvée, ne pas assigner de catégorie
                print(
                    'Catégorie non trouvée pour le produit: ${data['nomProduit']}');
              }
            }
          }
        }

        // Ne créer le produit que si une catégorie valide est trouvée
        if (categorie != null) {
          produits.add(ModelPorduitEcranDeLecranDeGestion(
            id: doc.id,
            nomProduit: data['nomProduit'] ?? '',
            qteCritique: data['qteCritique'] ?? 0,
            unites: data['unites'] ?? '',
            categorieproduit: [categorie],
            imageProduit: data['imageProduit'] ?? '',
            date: data['date'] ?? Timestamp.now(),
            isActif: data['isActif'] ?? true, // Ajoutez cette ligne
          ));
        } else {
          // Si pas de catégorie trouvée mais qu'il y a des catégories disponibles
          if (_appData.categories.isNotEmpty) {
            produits.add(ModelPorduitEcranDeLecranDeGestion(
              id: doc.id,
              nomProduit: data['nomProduit'] ?? '',
              qteCritique: data['qteCritique'] ?? 0,
              unites: data['unites'] ?? '',
              categorieproduit: [
                _appData.categories.first
              ], // Assigner première catégorie par défaut
              imageProduit: data['imageProduit'] ?? '',
              date: data['date'] ?? Timestamp.now(),
              isActif: data['isActif'] ?? true, // Ajoutez cette ligne
            ));
          }
        }
      }

      // Mettre à jour l'état avec les produits récupérés
      if (mounted) {
        setState(() {
          _appData.produits.clear();
          _appData.produits.addAll(produits);
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des produits: $e');
      throw Exception('Erreur lors du chargement des produits: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // En-tête avec recherche et bouton d'ajout
            _buildHeaderWithSearch(),

            const SizedBox(height: 16),

            // Filtres de catégories
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListeDesFiltres(
                options: _appData.getCategoriesNames(),
                selectedOption: _selectedFilter,
                onOptionSelected: (filter) {
                  setState(() {
                    _selectedFilter = filter;
                  });
                },
              ),
            ),

            // Grille de produits
            Expanded(
              child: _buildProductsGrid(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          bool canEdit = _isAdmin || _isControleur || _canManageProducts;

          if (!canEdit) {
            _afficherMessagePermission();
            return;
          }
          _navigateToAddProductScreen();
        },
        backgroundColor: AppColors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // Entête avec le champ de recherche et bouton d'ajout
  Widget _buildHeaderWithSearch() {
    return Row(
      children: [
        // Champ de recherche
        Expanded(
          child: ModelChampsDeRecherche(
            controller: _searchController,
            hintText: 'Rechercher un produit...',
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
        ),

        // Bouton d'ajout à côté du champ de recherche
        Container(
          margin: const EdgeInsets.only(left: 16),
          child: ElevatedButton.icon(
            onPressed: () {
              _navigateToAddProductScreen();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.vert,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 2,
            ),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              'Ajouter',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductsGrid() {
    final filteredProducts = _getFilteredProducts();

    return filteredProducts.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inventory_2,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun produit trouvé',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedFilter != 'Tous'
                      ? 'Essayez de sélectionner une autre catégorie'
                      : 'Commencez par ajouter des produits',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          )
        : GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 1.2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: filteredProducts.length,
            itemBuilder: (context, index) {
              final product = filteredProducts[index];

              final String imageUrl = product.imageProduit.isNotEmpty
                  ? product.imageProduit
                  : 'assets/images/author.jpg';

              return ModelProduitEcranProduit(
                  title: product.nomProduit.toUpperCase(),
                  imageUrl: imageUrl,
                  isActif: product.isActif,
                  onTap: () {
                    _showProductDetails(product);
                  },
                  onMenuTap: (action) {
                    if (action == 'edit') {
                      bool canEdit = _isAdmin || _canManageProducts;
                      if (canEdit) {
                        _showModifierProduit(product);
                      } else {
                        _afficherMessagePermission();
                      }
                    } else if (action == 'toggle_status') {
                      // MODIFIÉ
                      bool canManage = _isAdmin || _canManageProducts;
                      if (canManage) {
                        _showToggleStatusConfirmation(
                            product); // RENOMMER CETTE FONCTION
                      } else {
                        _afficherMessagePermission();
                      }
                    }
                  });
            },
          );
  }

  // Méthodes auxiliaires
  List<ModelPorduitEcranDeLecranDeGestion> _getFilteredProducts() {
    if (_searchQuery.isNotEmpty) {
      return _appData.getProduitsBySearch(_searchQuery);
    }

    return _appData.getProduitsByCategorie(
        _selectedFilter != 'Tous' ? _selectedFilter : null);
  }

  void _showProductDetails(ModelPorduitEcranDeLecranDeGestion product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(product.nomProduit),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quantité critique: ${product.qteCritique}'),
            Text('Unités: ${product.unites}'),
            Text(
                'Catégories: ${product.categorieproduit.map((c) => c.nomCategorie).join(', ')}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _navigateToAddProductScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AjouterProduitTablet(
          appData: _appData,
          onProductAdded: () {
            // Rafraîchir la liste après l'ajout d'un produit
            setState(() {});
          },
        ),
      ),
    );
  }

  // Méthode pour afficher le panneau de modification du produit
  void _showModifierProduit(ModelPorduitEcranDeLecranDeGestion produit) {
    bool canEdit = _isAdmin || _isControleur || _canManageProducts;

    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }
    // Déclarer la variable sans l'initialiser
    late OverlayEntry overlayEntry;

    // Initialiser ensuite avec une référence à elle-même si nécessaire
    overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Overlay semi-transparent sur tout l'écran
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                // Ne rien faire ici car la fermeture est gérée par le widget
              },
              child: Container(
                color: Colors.black.withOpacity(0.3),
              ),
            ),
          ),

          // Panneau de modification du produit
          ModifierProduitTablet(
            produit: produit,
            categories: _appData.categories,
            unites: _donneesunites.unites,
            onClose: () {
              // Cette fonction est appelée une fois l'animation de fermeture terminée
              overlayEntry.remove();
            },
            onModified: (modifiedProduct) async {
              try {
                // Préparer les données à mettre à jour
                final Map<String, dynamic> produitData = {
                  'nomProduit': modifiedProduct.nomProduit,
                  'qteCritique': modifiedProduct.qteCritique,
                  'unites': modifiedProduct.unites,
                  'categorieId': modifiedProduct.categorieproduit.isNotEmpty
                      ? modifiedProduct.categorieproduit.first.idCategorie
                      : '',
                  'categorieNom': modifiedProduct.categorieproduit.isNotEmpty
                      ? modifiedProduct.categorieproduit.first.nomCategorie
                      : '',
                  'imageProduit': modifiedProduct.imageProduit,
                  // Ne pas mettre à jour la date de création
                };

                // Mettre à jour dans Firestore
                await _firebaseHelper.updateDocument(
                  collectionPath: 'produits',
                  documentId: modifiedProduct.id ?? '',
                  data: produitData,
                  merge: true,
                );

                // Mettre à jour le produit dans la liste locale
                if (mounted) {
                  setState(() {
                    final index = _appData.produits.indexWhere((p) =>
                        (p as ModelPorduitEcranDeLecranDeGestion).id ==
                        produit.id);

                    if (index != -1) {
                      _appData.produits[index] = modifiedProduct;
                    }
                  });

                  // Afficher confirmation
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Produit mis à jour avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                // Afficher l'erreur
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la mise à jour: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );

    // Ajouter l'overlay à l'arbre des widgets
    Overlay.of(context).insert(overlayEntry);
  }

  void _showToggleStatusConfirmation(
      ModelPorduitEcranDeLecranDeGestion product) {
    bool canEdit = _isAdmin || _canManageProducts;

    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    final BuildContext dialogContext = context;
    final bool isActivating = !product.isActif;

    showDialog(
      context: dialogContext,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: Text(
          isActivating ? 'Activer le produit' : 'Désactiver le produit',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.6,
          constraints: BoxConstraints(
            maxWidth: 400,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icône d'avertissement adaptée
              Center(
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: (isActivating ? Colors.green : Colors.red)
                        .withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isActivating
                        ? Icons.check_circle_outline
                        : Icons.do_not_disturb_alt,
                    color: isActivating ? Colors.green : Colors.red,
                    size: 40,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Message de confirmation
              Text(
                isActivating
                    ? 'Êtes-vous sûr de vouloir activer le produit :'
                    : 'Êtes-vous sûr de vouloir désactiver le produit :',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.gris,
                ),
              ),

              const SizedBox(height: 8),

              // Nom du produit en évidence
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  product.nomProduit,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.gris,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Informations supplémentaires si nécessaire
              if (product.unites.isNotEmpty ||
                  product.categorieproduit.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.orange.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (product.categorieproduit.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Icon(Icons.category,
                                  size: 16, color: Colors.orange),
                              SizedBox(width: 8),
                              Text(
                                'Catégorie : ${product.categorieproduit.map((c) => c.nomCategorie).join(', ')}',
                                style: TextStyle(
                                  color: AppColors.gris,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (product.unites.isNotEmpty)
                        Row(
                          children: [
                            Icon(Icons.straighten,
                                size: 16, color: Colors.orange),
                            SizedBox(width: 8),
                            Text(
                              'Unités : ${product.unites}',
                              style: TextStyle(
                                color: AppColors.gris,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

              const SizedBox(height: 8),

              // Message adapté
              Text(
                isActivating
                    ? 'Ce produit sera à nouveau disponible dans tous les magasins.'
                    : 'Ce produit ne sera plus visible pour les utilisateurs mais pourra être réactivé ultérieurement.',
                style: TextStyle(
                  color: isActivating ? Colors.green : Colors.orange,
                  fontStyle: FontStyle.italic,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Bouton Annuler
              Expanded(
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 10.0,
                    ),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'ANNULER',
                    style: TextStyle(
                      color: AppColors.gris,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Bouton d'action adapté
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // Fermer la boîte de dialogue
                    _toggleProductStatus(product, dialogContext);
                  },
                  icon: Icon(
                      isActivating
                          ? Icons.check_circle_outline
                          : Icons.do_not_disturb_alt,
                      color: Colors.white,
                      size: 18),
                  label: Text(
                    isActivating ? 'ACTIVER' : 'DÉSACTIVER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isActivating ? Colors.green : Colors.red,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 10.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 2. Renommer et modifier _deleteProduct en _toggleProductStatus
  Future<void> _toggleProductStatus(ModelPorduitEcranDeLecranDeGestion product,
      BuildContext dialogContext) async {
    try {
      // Déterminer le nouvel état (inverse de l'état actuel)
      final bool newStatus = !(product.isActif);

      // Afficher indicateur de chargement
      if (mounted) {
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          SnackBar(
            content: Text(newStatus
                ? 'Activation en cours...'
                : 'Désactivation en cours...'),
            duration: Duration(seconds: 1),
          ),
        );
      }

      // Mettre à jour le statut du produit dans Firebase
      await _firebaseHelper.updateDocument(
        collectionPath: 'produits',
        documentId: product.id ?? '',
        data: {'isActif': newStatus},
        merge: true,
      );

      // Mettre à jour également dans tous les magasins
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      if (magasinsSnapshot.docs.isNotEmpty) {
        for (final magasinDoc in magasinsSnapshot.docs) {
          final magasinId = magasinDoc.id;

          // Vérifier si le produit existe dans le magasin
          final docRef = FirebaseFirestore.instance
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .doc(product.id);

          final docSnapshot = await docRef.get();

          if (docSnapshot.exists) {
            await docRef.update({'isActif': newStatus});
          }
        }
      }

      // Mettre à jour la liste locale
      if (mounted) {
        setState(() {
          final index = _appData.produits.indexWhere((p) =>
              (p as ModelPorduitEcranDeLecranDeGestion).id == product.id);
          if (index != -1) {
            // Créer une copie mise à jour du produit
            _appData.produits[index] = ModelPorduitEcranDeLecranDeGestion(
              id: product.id,
              nomProduit: product.nomProduit,
              qteCritique: product.qteCritique,
              unites: product.unites,
              categorieproduit: product.categorieproduit,
              imageProduit: product.imageProduit,
              date: product.date,
              isActif: newStatus,
            );
          }
        });

        // Afficher confirmation
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          SnackBar(
            content: Text(newStatus
                ? 'Produit activé avec succès'
                : 'Produit désactivé avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Afficher l'erreur
      if (mounted) {
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du changement d\'état: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
