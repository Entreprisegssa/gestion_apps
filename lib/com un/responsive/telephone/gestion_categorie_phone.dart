import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/iconss.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/model_categorie.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/ajouter_categorie_phone.dart';

import 'package:gestion_apps/variable/couleur.dart';

class GestionCategoriePhone extends StatefulWidget {
  const GestionCategoriePhone({super.key});

  @override
  State<GestionCategoriePhone> createState() => _GestionCategoriePhoneState();
}

class _GestionCategoriePhoneState extends State<GestionCategoriePhone> {
  final TextEditingController _searchController = TextEditingController();
  final DonneesProduitEcranDeGestionEtCategoriproduit _appData =
      DonneesProduitEcranDeGestionEtCategoriproduit();
  final IconesProduitsForestiersPulverisation _iconesData =
      IconesProduitsForestiersPulverisation();
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Constante pour le chemin de la collection Firebase
  static const String _categoriesCollectionPath = 'categories';

  String _searchQuery = '';

  // État de chargement et Stream pour les mises à jour en temps réel
  bool _isLoading = true;
  late Stream<QuerySnapshot> _categoriesStream;
  // Add a StreamSubscription to track and cancel the listener
  StreamSubscription<QuerySnapshot>? _categoriesSubscription;
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageProducts = false;
  @override
  void initState() {
    super.initState();
    _setupCategoriesListener();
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
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;

        _canManageProducts = _roleFlags['canManageProducts'] ?? false;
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

  // Configuration de l'écouteur en temps réel pour Firebase
  void _setupCategoriesListener() {
    _categoriesStream = _firebaseHelper.listenToCollection(
      collectionPath: _categoriesCollectionPath,
      queryBuilder: (query) => query.orderBy('nomCategorie'),
    );

    // S'abonner aux changements et STORE the subscription
    _categoriesSubscription = _categoriesStream.listen((snapshot) {
      // Check if widget is still mounted
      if (!mounted) return;

      final List<CategorieProduit> updatedCategories = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;

        // Récupérer les données de l'icône
        IconData? iconData;
        if (data.containsKey('iconName') && data['iconName'] != null) {
          // Utiliser le nom de l'icône pour récupérer l'IconData correspondant
          iconData = _iconesData.getIconByName(data['iconName']);
        }

        return CategorieProduit(
          idCategorie: doc.id,
          nomCategorie: data['nomCategorie'] ?? '',
          date: data['date'] ?? Timestamp.now(),
          icon: iconData ?? Icons.science,
          iconName: data['iconName'],
        );
      }).toList();

      // Check mounted again right before setState
      if (mounted) {
        setState(() {
          _appData.categories.clear();
          _appData.categories.addAll(updatedCategories);
          _isLoading = false;
        });
      }
    }, onError: (error) {
      print('Erreur dans l\'écouteur des catégories: $error');

      // Check mounted before setState
      if (mounted) {
        setState(() {
          _isLoading = false;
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
    // IMPORTANT: Cancel the stream subscription
    _categoriesSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,

      body: Container(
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
        child: Column(
          children: [
            // Barre de recherche
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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

            // En-tête avec le nombre de catégories et bouton d'ajout
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Text(
                    'CATÉGORIES',
                    style: TextStyle(
                      fontSize: 16,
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
                      '${_getFilteredCategories().length} catégorie(s)',
                      style: const TextStyle(
                        color: AppColors.vert,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Liste des catégories
            Expanded(
              child: _buildCategoriesList(),
            ),
          ],
        ),
      ),
      // Bouton d'ajout flottant
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCategorieBottomSheet,
        backgroundColor: AppColors.vert,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // Widget pour afficher la liste des catégories
  Widget _buildCategoriesList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.vert),
      );
    }

    final filteredCategories = _getFilteredCategories();

    if (filteredCategories.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.category_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Aucune catégorie trouvée',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (_searchQuery.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Modifiez votre recherche ou ajoutez-en une nouvelle',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: filteredCategories.length,
      itemBuilder: (context, index) {
        final categorie = filteredCategories[index];
        final IconData categorieIcon = categorie.icon ?? Icons.science;

        return ModelCategorie(
          nom: categorie.nomCategorie,
          icon: categorieIcon,
          backgroundColor: Colors.white,
          iconColor: AppColors.vert,
          textColor: AppColors.gris,
          isActif: categorie.isActif,
          categorieId: categorie.idCategorie, // Ajout de l'ID pour Firebase
          onTap: () {
            _showCategorieDetails(categorie);
          },

          // Ajoutez cette case à l'intérieur de onMenuTap dans le widget ModelCategorie
          onMenuTap: (action) {
            if (action == 'edit') {
              bool canEdit = _isAdmin || _canManageProducts;
              if (canEdit) {
                _showEditCategorieBottomSheet(categorie);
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
    );
  }

  // Filtrer les catégories selon la recherche
  // 1. Correction pour _getFilteredCategories()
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

  // Afficher le bottom sheet pour ajouter une catégorie
  void _showAddCategorieBottomSheet() {
    bool canAdd = _isAdmin || _canManageProducts;
    if (!canAdd) {
      _afficherMessagePermission();
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: const AjouterCategoriePhone(),
      ),
    ).then((value) {
      // Pas besoin de setState car l'écouteur Firebase s'en chargera
    });
  }

  // Afficher le bottom sheet pour modifier une catégorie
  void _showEditCategorieBottomSheet(CategorieProduit categorie) {
    bool canAdd = _isAdmin || _canManageProducts;
    if (!canAdd) {
      _afficherMessagePermission();
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: AjouterCategoriePhone(
          categorieToEdit: categorie,
          isEditMode: true,
        ),
      ),
    ).then((value) {
      // Pas besoin de setState car l'écouteur Firebase s'en chargera
    });
  }

// Afficher les détails de la catégorie
  void _showCategorieDetails(CategorieProduit categorie) {
    // Compter le nombre de produits associés à cette catégorie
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.blanc,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titre et icône drag
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Entête avec nom de la catégorie
            Row(
              children: [
                Text(
                  categorie.nomCategorie,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gris,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.gris),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // Détails de la catégorie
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

                  // Afficher un badge "Inactif" si la catégorie est désactivée
                  if (!categorie.isActif)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade700,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        "INACTIF",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Informations sur la catégorie
            Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: AppColors.vert,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$produitCount produit(s) associé(s)',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.gris,
                    ),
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

            const SizedBox(height: 20),

            // Boutons d'action
            Row(
              children: [
                // Bouton Éditer
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showEditCategorieBottomSheet(categorie);
                    },
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                    ),
                    label: const Text('ÉDITER'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.vert,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Bouton Activer/Désactiver (remplace le bouton Supprimer)
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showToggleStatusConfirmation(categorie);
                    },
                    icon: Icon(
                      categorie.isActif
                          ? Icons.do_not_disturb_alt
                          : Icons.check_circle_outline,
                      size: 18,
                      color: categorie.isActif ? Colors.red : Colors.green,
                    ),
                    label: Text(
                      categorie.isActif ? 'DÉSACTIVER' : 'ACTIVER',
                      style: TextStyle(
                        color: categorie.isActif ? Colors.red : Colors.green,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor:
                          (categorie.isActif ? Colors.red : Colors.green)
                              .withOpacity(0.1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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

  // Formater la date pour l'affichage
  String _formatDate(Timestamp timestamp) {
    final DateTime dateTime = timestamp.toDate();
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
  }
}
