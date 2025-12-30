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
import 'package:gestion_apps/com%20un/responsive/ordinateur/ajouter_produits_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/modifier_produit_ordi.dart';

import 'package:gestion_apps/variable/couleur.dart';

class GestionProduitsOrdi extends StatefulWidget {
  const GestionProduitsOrdi({super.key});

  @override
  State<GestionProduitsOrdi> createState() => _GestionProduitsOrdiState();
}

class _GestionProduitsOrdiState extends State<GestionProduitsOrdi> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'Tous';
  String _searchQuery = '';
  final DonneesProduitEcranDeGestionEtCategoriproduit _appData =
      DonneesProduitEcranDeGestionEtCategoriproduit();

  final DonneesTableau _donneesunites = DonneesTableau();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  // Mettre _isLoading à false directement pour éviter le chargement initial
  bool _isLoading = true;

  // Ajout des variables pour le contrôle des permissions
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;

  bool _canManageProducts = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Appeler quand même _loadDataFromFirebase pour charger les données en arrière-plan
    // _loadDataFromFirebase();
    _verifierRole();
  }

  /// Charge toutes les données nécessaires depuis Firebase
  /// Charge toutes les données nécessaires depuis Firebase
  Future<void> _loadDataFromFirebase() async {
    try {
      // Assurer que _isLoading est à true au début du chargement
      if (mounted) {
        setState(() {
          _isLoading = true;
        });
      }

      // 1. D'abord charger les catégories
      await _loadCategoriesFromFirebase();

      // 2. Ensuite charger les produits
      await _loadProductsFromFirebase();

      // Une fois toutes les données chargées, désactiver l'état de chargement
      if (mounted) {
        setState(() {
          _isLoading = false; // IMPORTANT: Désactivation du chargement ici
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');

      // Même en cas d'erreur, désactiver l'état de chargement
      if (mounted) {
        setState(() {
          _isLoading =
              false; // Désactivation du chargement même en cas d'erreur
        });

        // Afficher un message d'erreur
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des données: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadCategoriesFromFirebase() async {
    try {
      // Vider d'abord la liste des catégories pour éviter toute contamination
      setState(() {
        _appData.categories
            .clear(); // Important: assurez-vous que la liste est vide
      });

      final QuerySnapshot querySnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'categories',
      );

      // Liste temporaire pour stocker les catégories valides
      final List<CategorieProduit> validCategories = [];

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

        validCategories.add(CategorieProduit(
          idCategorie: doc.id,
          nomCategorie: data['nomCategorie'] ?? '',
          date: data['date'] ?? Timestamp.now(),
          icon: icon,
          iconName: iconName,
          isActif: data['isActif'] ?? true,
        ));
      }

      // Mettre à jour l'état avec les catégories récupérées
      if (mounted) {
        setState(() {
          // Important: utiliser uniquement les catégories valides
          _appData.categories.addAll(validCategories);

          // Débogage: afficher les catégories chargées
          print("=== CATÉGORIES CHARGÉES DEPUIS FIREBASE ===");
          for (var cat in _appData.categories) {
            print("Catégorie: ${cat.nomCategorie}, ID: ${cat.idCategorie}");
          }
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des catégories: $e');
      throw Exception('Erreur lors du chargement des catégories: $e');
    }
  }

  // Vérifier le rôle de l'utilisateur et ses permissions
  // Vérifier le rôle de l'utilisateur et ses permissions
  void _verifierRole() async {
    // S'assurer que l'interface montre l'état de chargement
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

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
      if (mounted) {
        setState(() {
          _isAdmin = _roleFlags['isAdmin'] ?? false;
          _canManageProducts = _roleFlags['canManageProducts'] ?? false;
        });
      }

      // Charger les données après vérification des rôles
      await _loadDataFromFirebase();
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      // Charger quand même les données en cas d'erreur
      await _loadDataFromFirebase();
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

  /// Crée des catégories par défaut si aucune n'existe encore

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
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.vert),
            )
          : Row(
              children: [
                // Partie gauche - Liste des produits (2/3 de l'écran)
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding:
                        const EdgeInsets.only(left: 10, bottom: 10, top: 10),
                    child: Container(
                        decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.vert.withOpacity(0.09),
                                spreadRadius: 5,
                                blurRadius: 2,
                                offset: Offset(0, 0),
                              ),
                            ],
                            color: AppColors.gris.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(10)),
                        child: _buildProductsList()),
                  ),
                ),

                // Séparateur vertical
                Container(
                  width: 20,
                ),

                // Partie droite - Formulaire d'ajout (1/3 de l'écran)
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding:
                          const EdgeInsets.only(left: 10, bottom: 10, top: 10),
                      child: Container(
                        height: 410,
                        decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Colors.green.withOpacity(0.09),
                                spreadRadius: 5,
                                blurRadius: 2,
                                offset: Offset(0, 0),
                              ),
                            ],
                            color: AppColors.gris.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(10)),
                        child: (_isAdmin || _canManageProducts)
                            ? AjouterProduitsOrdi(
                                categories: _appData.categories,
                                onProductCreated: _handleProductCreated,
                                onCategoryAdded: (newCategory) {
                                  if (mounted) {
                                    // Cette vérification est cruciale
                                    setState(() {
                                      _appData.categories.add(newCategory);
                                    });
                                  }
                                })
                            : Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.no_encryption_rounded,
                                        size: 48, color: Colors.grey[400]),
                                    SizedBox(height: 16),
                                    Text(
                                      'Vous n\'avez pas les permissions nécessaires pour ajouter des produits',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // Gère la création d'un nouveau produit
  void _handleProductCreated(ModelPorduitEcranDeLecranDeGestion newProduct) {
    setState(() {
      _appData.produits.add(newProduct);
    });
  }

  // Fonction pour afficher le panneau de modification du produit
  void _showModifierProduit(ModelPorduitEcranDeLecranDeGestion produit) {
    // Vérifier si l'utilisateur a le droit de modifier les produits
    bool canEdit = _isAdmin || _canManageProducts;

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
          // Overlay semi-transparent sur la partie gauche pour indiquer que cette zone est inactive
          Positioned(
            left: 0,
            top: 0,
            width: MediaQuery.of(context).size.width * 0.5,
            height: MediaQuery.of(context).size.height,
            child: GestureDetector(
              onTap: () {
                // Assurez-vous que l'animation de fermeture est gérée par le ModifierProduitOrdi
                // et ne supprimez pas directement l'overlay ici
              },
              child: Container(
                color: Colors.black.withOpacity(0.3),
              ),
            ),
          ),

          // Panneau de modification du produit
          ModifierProduitOrdi(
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

  // Fonction pour afficher la confirmation de suppression d'un produit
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

  // Séparer la fonction de suppression pour éviter les problèmes de contexte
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

  // Widget de la liste des produits
  Widget _buildProductsList() {
    final filteredProducts = _getFilteredProducts();

    return Column(
      children: [
        // Champ de recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ModelChampsDeRecherche(
            controller: _searchController,
            hintText: 'Rechercher...',
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
        ),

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
          child: filteredProducts.isEmpty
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
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.3,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                  ),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];

                    // Utiliser directement l'image du produit ou une image par défaut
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
                ),
        ),
      ],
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
    // Afficher les détails du produit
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
}
