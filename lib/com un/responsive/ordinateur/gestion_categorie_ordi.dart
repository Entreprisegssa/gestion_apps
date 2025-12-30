import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_categorie.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_selection_icone.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionCategorieOrdi extends StatefulWidget {
  const GestionCategorieOrdi({super.key});

  @override
  State<GestionCategorieOrdi> createState() => _GestionCategorieOrdiState();
}

class _GestionCategorieOrdiState extends State<GestionCategorieOrdi> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _categorieNomController = TextEditingController();
  final DonneesProduitEcranDeGestionEtCategoriproduit _appData =
      DonneesProduitEcranDeGestionEtCategoriproduit();

  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();

  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Constante pour le chemin de la collection Firebase
  static const String _categoriesCollectionPath = 'categories';

  String _searchQuery = '';
  IconData _selectedIcon = Icons.science;

  // État de chargement et Stream pour les mises à jour en temps réel
  bool _isLoading = true;
  late Stream<QuerySnapshot> _categoriesStream;

  // Ajout des variables pour le contrôle des permissions
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageProducts = false;

  @override
  void initState() {
    super.initState();
    // Commencer par initialiser l'état de chargement
    _isLoading = true;
    // Vérifier d'abord les rôles, puis configurer l'écouteur de catégories
    _verifierRoleThenSetupListener();
  }

// Nouvelle méthode pour séquencer l'initialisation
  Future<void> _verifierRoleThenSetupListener() async {
    try {
      // Vérifier d'abord les rôles
      await _verifierRole();
      // Puis configurer l'écouteur
      _setupCategoriesListener();
    } catch (e) {
      print("Erreur lors de l'initialisation: $e");
      // En cas d'erreur, configurer quand même l'écouteur
      _setupCategoriesListener();
    }
  }

  // Vérifier le rôle de l'utilisateur et ses permissions
  // Vérifier le rôle de l'utilisateur et ses permissions
  Future<void> _verifierRole() async {
    try {
      // _isLoading est déjà à true depuis initState()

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
          'canManageProducts': false,
        };
      }

      // Mettre à jour les variables principales
      if (mounted) {
        setState(() {
          _isAdmin = _roleFlags['isAdmin'] ?? false;
          _canManageProducts = _roleFlags['canManageProducts'] ?? false;
        });
      }

      // Ne pas désactiver _isLoading ici, cela sera fait par l'écouteur
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      // Ne pas désactiver _isLoading en cas d'erreur non plus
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

  // Configuration de l'écouteur en temps réel pour Firebase
  // Configuration de l'écouteur en temps réel pour Firebase
  void _setupCategoriesListener() {
    _categoriesStream = _firebaseHelper.listenToCollection(
      collectionPath: _categoriesCollectionPath,
      queryBuilder: (query) => query.orderBy('nomCategorie'),
    );

    // S'abonner aux changements
    _categoriesStream.listen((snapshot) {
      // Vider d'abord la liste pour éviter toute contamination
      final List<CategorieProduit> updatedCategories = [];

      // Convertir uniquement les documents Firebase en objets CategorieProduit
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;

        // Récupérer les données de l'icône
        IconData? iconData;
        if (data.containsKey('iconName') && data['iconName'] != null) {
          // Utiliser le nom de l'icône pour récupérer l'IconData correspondant
          iconData = _iconesData.getIconByName(data['iconName']);
        }

        updatedCategories.add(CategorieProduit(
          idCategorie: doc.id,
          nomCategorie: data['nomCategorie'] ?? '',
          date: data['date'] ?? Timestamp.now(),
          icon: iconData ?? Icons.science,
          iconName: data['iconName'],
          isActif: data['isActif'] ?? true,
        ));
      }

      if (mounted) {
        setState(() {
          _appData.categories.clear(); // Vider complètement
          _appData.categories
              .addAll(updatedCategories); // Ajouter les nouvelles catégories
          _isLoading = false; // IMPORTANT: Désactiver l'état de chargement ici
        });
      }
    }, onError: (error) {
      print('Erreur dans l\'écouteur des catégories: $error');

      if (mounted) {
        setState(() {
          _isLoading =
              false; // Désactiver l'état de chargement même en cas d'erreur
        });

        // Afficher une notification d'erreur
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de connexion à la base de données: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _categorieNomController.dispose();
    super.dispose();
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
                // Partie gauche - Liste des catégories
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
                            offset: const Offset(0, 0),
                          ),
                        ],
                        color: AppColors.gris.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: _buildCategoriesList(),
                    ),
                  ),
                ),

                // Séparateur vertical
                Container(
                  width: 20,
                ),

                // Partie droite - Formulaire d'ajout
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding:
                          const EdgeInsets.only(right: 10, bottom: 10, top: 10),
                      child: Container(
                        height: 380,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withOpacity(0.09),
                              spreadRadius: 5,
                              blurRadius: 2,
                              offset: const Offset(0, 0),
                            ),
                          ],
                          color: AppColors.gris.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: (_isAdmin || _canManageProducts)
                            ? _buildAddCategoryForm()
                            : Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.no_encryption_gmailerrorred,
                                        size: 48, color: Colors.grey[400]),
                                    SizedBox(height: 16),
                                    Text(
                                      'Vous n\'avez pas les permissions nécessaires pour ajouter des catégories',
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

  // Widget pour la liste des catégories
  Widget _buildCategoriesList() {
    final filteredCategories = _getFilteredCategories();

    return Column(
      children: [
        // Champ de recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: ModelChampsDeRecherche(
            controller: _searchController,
            hintText: 'Rechercher une catégorie...',
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
        ),

        // En-tête de la liste
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Text(
                'CATÉGORIES DE PRODUITS ',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gris,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${filteredCategories.length} catégorie(s)',
                  style: const TextStyle(
                    color: AppColors.vert,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Liste des catégories
        Expanded(
          child: filteredCategories.isEmpty
              ? _buildEmptyState()
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.5,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                  ),
                  itemCount: filteredCategories.length,
                  itemBuilder: (context, index) {
                    final categorie = filteredCategories[index];

                    // Utiliser l'icône de la catégorie ou une icône par défaut
                    final IconData categorieIcon =
                        categorie.icon ?? Icons.science;

                    return ModelCategorie(
                      nom: categorie.nomCategorie,
                      icon: categorieIcon,
                      backgroundColor: Colors.white,
                      iconColor: AppColors.vert,
                      textColor: AppColors.gris,
                      isActif: categorie.isActif,
                      categorieId:
                          categorie.idCategorie, // Ajout de l'ID pour Firebase
                      onTap: () {
                        _showCategorieDetails(categorie);
                      },
                      // Ajoutez cette case à l'intérieur de onMenuTap dans le widget ModelCategorie
                      onMenuTap: (action) {
                        if (action == 'edit') {
                          bool canEdit = _isAdmin || _canManageProducts;
                          if (canEdit) {
                            _showEditCategorieDialog(categorie);
                          } else {
                            _afficherMessagePermission();
                          }
                        } else if (action == 'toggle_status') {
                          bool canManage = _isAdmin || _canManageProducts;
                          if (canManage) {
                            _showToggleStatusConfirmation(categorie);
                          } else {
                            _afficherMessagePermission();
                          }
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

// Nouvelle méthode pour afficher la confirmation de changement de statut
  void _showToggleStatusConfirmation(CategorieProduit categorie) {
    bool canEdit = _isAdmin || _canManageProducts;

    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    final BuildContext dialogContext = context;
    final bool isActivating = !categorie.isActif;

    // Compter le nombre de produits associés à cette catégorie - avant le showDialog
    int produitCount = _appData.produits.where((produit) {
      // Cast vers ModelPorduitEcranDeLecranDeGestion
      if (produit is ModelPorduitEcranDeLecranDeGestion) {
        return produit.categorieproduit
                ?.any((cat) => cat?.idCategorie == categorie.idCategorie) ??
            false;
      }
      return false;
    }).length;
    
    showDialog(
      context: dialogContext,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: Text(
          isActivating ? 'Activer la catégorie' : 'Désactiver la catégorie',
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
                    ? 'Êtes-vous sûr de vouloir activer la catégorie :'
                    : 'Êtes-vous sûr de vouloir désactiver la catégorie :',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.gris,
                ),
              ),

              const SizedBox(height: 8),

              // Nom de la catégorie en évidence
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  categorie.nomCategorie,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.gris,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Avertissement sur les produits associés
              if (produitCount > 0)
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
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cette action affectera $produitCount produit(s) utilisant cette catégorie.',
                          style: const TextStyle(
                            color: AppColors.gris,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 8),

              // Message adapté
              Text(
                isActivating
                    ? 'Cette catégorie sera à nouveau disponible pour tous les produits associés.'
                    : 'Les produits associés à cette catégorie seront également désactivés.',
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
                    _toggleCategoryStatus(categorie, dialogContext);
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

// Nouvelle méthode pour mettre à jour le statut de la catégorie et des produits associés
  Future<void> _toggleCategoryStatus(
      CategorieProduit category, BuildContext dialogContext) async {
    try {
      // Déterminer le nouvel état (inverse de l'état actuel)
      final bool newStatus = !(category.isActif);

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

      // 1. Mettre à jour le statut de la catégorie dans Firebase
      await _firebaseHelper.updateDocument(
        collectionPath: _categoriesCollectionPath,
        documentId: category.idCategorie,
        data: {'isActif': newStatus},
        merge: true,
      );

      // 2. Mettre à jour également les produits dans la collection principale
      final QuerySnapshot produitsSnapshot = await FirebaseFirestore.instance
          .collection('produits')
          .where('categorieId', isEqualTo: category.idCategorie)
          .get();

      for (final produitDoc in produitsSnapshot.docs) {
        await FirebaseFirestore.instance
            .collection('produits')
            .doc(produitDoc.id)
            .update({'isActif': newStatus});
      }

      // 3. Mettre à jour les produits dans tous les magasins
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      if (magasinsSnapshot.docs.isNotEmpty) {
        for (final magasinDoc in magasinsSnapshot.docs) {
          final magasinId = magasinDoc.id;

          // Récupérer tous les produits de ce magasin qui utilisent cette catégorie
          final QuerySnapshot produitsMagasinSnapshot = await FirebaseFirestore
              .instance
              .collection('magasins')
              .doc(magasinId)
              .collection('produits')
              .where('categorieId', isEqualTo: category.idCategorie)
              .get();

          // Mettre à jour chaque produit de cette catégorie
          for (final produitMagasinDoc in produitsMagasinSnapshot.docs) {
            await FirebaseFirestore.instance
                .collection('magasins')
                .doc(magasinId)
                .collection('produits')
                .doc(produitMagasinDoc.id)
                .update({'isActif': newStatus});
          }
        }
      }

      // L'état local sera mis à jour automatiquement via l'écouteur

      // Afficher confirmation
      if (mounted) {
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          SnackBar(
            content: Text(newStatus
                ? 'Catégorie activée avec succès'
                : 'Catégorie désactivée avec succès'),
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

  // Widget pour le formulaire d'ajout de catégorie
  Widget _buildAddCategoryForm() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Titre du formulaire
          const Text(
            'AJOUTER UNE CATÉGORIE',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.gris,
            ),
          ),

          const SizedBox(height: 25),
          Center(
            child: ModelSelectionIcone(
              selectedIcon: _selectedIcon,
              onIconSelected: (icon) {
                setState(() {
                  _selectedIcon = icon;
                });
              },
              availableIcons: _iconesData.getAllIconsData(),
            ),
          ),
          const SizedBox(height: 25),
          // Champ nom de catégorie
          ModelChampsAvecSuffixe(
            controller: _categorieNomController,
            hint: 'Nom de la catégorie',
            prefixIcon: Icons.category,
            onTap: () {},
          ),

          const SizedBox(height: 20),

          const Spacer(),

          // Bouton d'enregistrement
          SizedBox(
              width: double.infinity,
              height: 40,
              child: // Bouton Enregistrer ou Modifier avec indicateur de chargement
                  SafeActionButtons.custom(
                text: 'ENREGISTRER',
                onPressed: _saveCategorie,
                color: AppColors.orange,
                processingText: 'En cours...',
                icon: Icons.save,
                height: 36,
                width: double.infinity,
                borderRadius: 8,
                onError: (error) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la modification: $error'),
                      backgroundColor: Colors.red,
                    ),
                  );
                },
                onSuccess: () {
                  // Les actions de succès sont déjà incluses dans _saveModifications
                },
              )),
        ],
      ),
    );
  }

  // Méthodes auxiliaires
  List<CategorieProduit> _getFilteredCategories() {
    if (_searchQuery.isEmpty) {
      return _appData.categories;
    }

     final String searchLower = _searchQuery.toLowerCase();

    return _appData.categories.where((categorie) {
      // Cast vers CategorieProduit pour accéder aux propriétés
      if (categorie is CategorieProduit) {
        return categorie.nomCategorie.toLowerCase().contains(searchLower);
      }
      return false;
    }).toList();
  }

  // Afficher les détails de la catégorie
  void _showCategorieDetails(CategorieProduit categorie) {
    // Compter le nombre de produits associés à cette catégorie
    int produitCount = _appData.produits.where((produit) {
      // Cast vers ModelPorduitEcranDeLecranDeGestion pour accéder aux propriétés
      if (produit is ModelPorduitEcranDeLecranDeGestion) {
        return produit.categorieproduit
                ?.any((cat) => cat?.idCategorie == categorie.idCategorie) ??
            false;
      }
      return false;
    }).length;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: Text(
          categorie.nomCategorie,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.vert.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Icon(
                    categorie.icon ?? Icons.science,
                    size: 48,
                    color: AppColors.vert,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    categorie.nomCategorie,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.gris,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: AppColors.vert,
                ),
                const SizedBox(width: 8),
                Text(
                  '$produitCount produit(s) associé(s) pour entretien/pulvérisation',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.gris,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 18,
                  color: AppColors.vert,
                ),
                const SizedBox(width: 8),
                Text(
                  'Créée le ${_formatDate(categorie.date)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.gris,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 18,
                  color: AppColors.vert,
                ),
                const SizedBox(width: 8),
                Text(
                  'ID: ${categorie.idCategorie}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.gris,
                  ),
                ),
              ],
            ),
            if (categorie.iconName != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Row(
                  children: [
                    const Icon(
                      Icons.image,
                      size: 18,
                      color: AppColors.vert,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Icône: ${categorie.iconName}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.gris,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              backgroundColor: Colors.grey.shade200,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'FERMER',
              style: TextStyle(
                color: AppColors.gris,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // Modifier une catégorie existante avec Firebase
  void _showEditCategorieDialog(CategorieProduit categorie) {
    bool canAdd = _isAdmin || _canManageProducts;
    if (!canAdd) {
      _afficherMessagePermission();
      return;
    }

    final TextEditingController editController =
        TextEditingController(text: categorie.nomCategorie);
    IconData selectedEditIcon = categorie.icon ?? Icons.science;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: AppColors.blanc,
            title: const Text(
              'Modifier la catégorie',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
            ),
            content: Container(
              width: MediaQuery.of(context).size.width * 0.8,
              constraints: const BoxConstraints(
                maxWidth: 400,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Champ nom
                  TextField(
                    controller: editController,
                    decoration: InputDecoration(
                      hintText: 'Nom de la catégorie',
                      prefixIcon:
                          const Icon(Icons.category, color: AppColors.vert),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: const Color(0xFFEEEEEE),
                          width: 1.0,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 14.0,
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    autofocus: true,
                  ),

                  const SizedBox(height: 16),

                  // Sélection d'icône
                  ModelSelectionIcone(
                    selectedIcon: selectedEditIcon,
                    onIconSelected: (icon) {
                      setState(() {
                        selectedEditIcon = icon;
                      });
                    },
                    availableIcons: _iconesData.getAllIconsData(),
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
                          horizontal: 16,
                          vertical: 10,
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

                  // Bouton Enregistrer avec Firebase
                  Expanded(
                    child: SafeActionButtons.custom(
                      onPressed: () async {
                        if (editController.text.isNotEmpty) {
                          try {
                            // Afficher un indicateur de chargement
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Mise à jour en cours...'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            }

                            // Obtenir le nom de l'icône
                            final String iconName =
                                _iconesData.getIconName(selectedEditIcon);

                            // Préparer les données à mettre à jour
                            final Map<String, dynamic> updateData = {
                              'nomCategorie': editController.text,
                              'iconName': iconName,
                            };

                            // 1. Mise à jour dans la collection 'categories'
                            await _firebaseHelper.updateDocument(
                              collectionPath: _categoriesCollectionPath,
                              documentId: categorie.idCategorie,
                              data: updateData,
                              merge: true,
                            );

                            // 2. Mise à jour dans la collection 'produits'
                            final QuerySnapshot produitsSnapshot =
                                await FirebaseFirestore.instance
                                    .collection('produits')
                                    .where('categorieId',
                                        isEqualTo: categorie.idCategorie)
                                    .get();

                            for (final produitDoc in produitsSnapshot.docs) {
                              await FirebaseFirestore.instance
                                  .collection('produits')
                                  .doc(produitDoc.id)
                                  .update({
                                'categorieNom': editController.text,
                                'iconName': iconName,
                              });
                            }

                            // 3. Mise à jour dans les sous-collections 'produits' de chaque 'magasin'
                            final QuerySnapshot magasinsSnapshot =
                                await FirebaseFirestore.instance
                                    .collection('magasins')
                                    .get();

                            for (final magasinDoc in magasinsSnapshot.docs) {
                              final String magasinId = magasinDoc.id;

                              // Récupérer tous les produits de ce magasin qui utilisent cette catégorie
                              final QuerySnapshot produitsMagasinSnapshot =
                                  await FirebaseFirestore.instance
                                      .collection('magasins')
                                      .doc(magasinId)
                                      .collection('produits')
                                      .where('categorieId',
                                          isEqualTo: categorie.idCategorie)
                                      .get();

                              // Mettre à jour chaque produit
                              for (final produitMagasinDoc
                                  in produitsMagasinSnapshot.docs) {
                                await FirebaseFirestore.instance
                                    .collection('magasins')
                                    .doc(magasinId)
                                    .collection('produits')
                                    .doc(produitMagasinDoc.id)
                                    .update({
                                  'categorie': editController.text,
                                });
                              }
                            }

                            // L'état local sera mis à jour automatiquement via l'écouteur

                            // Afficher une confirmation
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Catégorie modifiée avec succès dans tous les produits et magasins'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              Navigator.pop(context);
                            }
                          } catch (e) {
                            // Gérer l'erreur
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text('Erreur lors de la mise à jour: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        }
                      },
                      text: 'MODIFIER',
                      color: AppColors.orange,
                      processingText: 'En cours...',
                      icon: Icons.update,
                      height: 36,
                      width: double.infinity,
                      borderRadius: 8,
                      onError: (error) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('Erreur lors de la modification: $error'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      },
                      onSuccess: () {
                        // Les actions de succès sont déjà incluses dans _saveModifications
                      },
                    ),
                  ),
                ],
              ),
            ],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
          );
        },
      ),
    );
  }

  // Nouveau widget pour afficher un état vide élégant
  Widget _buildEmptyState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.gris.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.category_outlined,
                size: 56,
                color: AppColors.blanc,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Aucune catégorie disponible',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isEmpty
                  ? 'Créez votre première catégorie en utilisant le formulaire à droite.'
                  : 'Aucun résultat ne correspond à votre recherche. Essayez d\'autres termes ou créez une nouvelle catégorie.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (_searchQuery.isNotEmpty)
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _searchQuery = '';
                    _searchController.clear();
                  });
                },
                icon: const Icon(Icons.clear, size: 18),
                label: const Text('Effacer la recherche'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.vert,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Enregistrer une nouvelle catégorie avec Firebase
// Enregistrer une nouvelle catégorie avec Firebase
  Future<void> _saveCategorie() async {
    bool canAdd = _isAdmin || _canManageProducts;
    if (!canAdd) {
      _afficherMessagePermission();
      return;
    }

    // Vérifier que le nom n'est pas vide
    if (_categorieNomController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez entrer un nom de catégorie'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Obtenir le nom de l'icône
      final String iconName = _iconesData.getIconName(_selectedIcon);

      // Préparer les données à enregistrer
      final Map<String, dynamic> categorieData = {
        'nomCategorie': _categorieNomController.text,
        'date': Timestamp.now(),
        'iconName': iconName,
        'isActif': true,
      };

      // Ajouter à Firebase
      final String documentId = await _firebaseHelper.addDocument(
        collectionPath: _categoriesCollectionPath,
        data: categorieData,
      );

      // L'état local sera mis à jour automatiquement via l'écouteur

      // Réinitialiser les champs
      _categorieNomController.clear();
      setState(() {
        _selectedIcon = Icons.science; // Réinitialiser à l'icône par défaut
      });

      // Afficher confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Catégorie enregistrée avec succès'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      // Gérer l'erreur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'enregistrement: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Formater la date pour l'affichage
  String _formatDate(Timestamp timestamp) {
    final DateTime dateTime = timestamp.toDate();
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
  }
}

// Extension pour CategorieProduit qui facilite l'interaction avec Firebase
extension CategorieProduitFirebase on CategorieProduit {
  // Convertir en Map pour Firebase
  Map<String, dynamic> toFirebaseMap() {
    final IconesProduitsForestiersPulverisation iconesData =
        IconesProduitsForestiersPulverisation();

    // Obtenir le nom de l'icône à partir de l'IconData
    String? iconNameToStore;
    if (icon != null) {
      iconNameToStore = iconesData.getIconName(icon!);
    } else if (iconName != null && iconName!.isNotEmpty) {
      // Si un nom d'icône est déjà stocké, l'utiliser
      iconNameToStore = iconName;
    }

    return {
      'nomCategorie': nomCategorie,
      'date': date,
      'iconName': iconNameToStore,
    };
  }

  // Créer une instance à partir d'un document Firebase
  static CategorieProduit fromFirebaseDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final iconesData = IconesProduitsForestiersPulverisation();

    // Récupérer l'IconData à partir du nom d'icône stocké
    IconData? iconData;
    if (data.containsKey('iconName') && data['iconName'] != null) {
      iconData = iconesData.getIconByName(data['iconName'] as String);
    }

    return CategorieProduit(
      idCategorie: doc.id,
      nomCategorie: data['nomCategorie'] ?? 'Sans nom',
      date: data['date'] ?? Timestamp.now(),
      icon: iconData ?? Icons.science,
      iconName: data['iconName'],
    );
  }
}
