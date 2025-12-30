import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_produit_magasin.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_produit_centre_controle_ordi.dart';
import 'package:gestion_apps/com%20un/models/model_selecteur_date.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CentreDeControleProduitsOrdi extends StatefulWidget {
  final Map<String, dynamic> userData; // Ajout des données utilisateur

  const CentreDeControleProduitsOrdi({
    Key? key,
    required this.userData, // Nécessaire pour déterminer le magasin
  }) : super(key: key);

  @override
  State<CentreDeControleProduitsOrdi> createState() =>
      _CentreDeControleProduitsOrdiState();
}

class _CentreDeControleProduitsOrdiState
    extends State<CentreDeControleProduitsOrdi> {
  // Contrôleur pour la recherche
  final TextEditingController _searchController = TextEditingController();

  // Magasin sélectionné (sera initialisé en fonction de l'utilisateur)
  String _selectedMagasinId = '';

  // Filtre actif/inactif
  bool _showActiveOnly = true;
// Dans la classe _CentreDeControleProduitsOrdiState
  String _userId = '';
  String _userName = '';

// Ajouter cette méthode pour initialiser les infos utilisateur
  void _initUserInfo() {
    setState(() {
      _userId = widget.userData['userId'] ?? '';
      _userName = widget.userData['nom'] ?? 'Utilisateur';
    });
  }

  // Catégorie sélectionnée
  String? _selectedCategory;

  // Terme de recherche
  String _searchTerm = '';

  // Instance du gestionnaire de données des magasins
  final _donneesMagasins = DonneesMagasins();

  // Instance du nouveau gestionnaire de produits
  final _gestionnaireProduits = GestionnaireProduitsMagasin();
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _isGerant = false;

  // Liste des produits du magasin
  List<ProduitMagasin> _produitsMagasin = [];
  bool _isLoading = true;

  // Obtenir les catégories uniques des produits pour le magasin sélectionné
  List<String> _getCategories() {
    // Collecter toutes les catégories uniques
    final Set<String> categories = {};
    for (final produit in _produitsMagasin) {
      categories.add(produit.categorie);
    }

    return ['Toutes les catégories', ...categories.toList()];
  }

  // Filtrer les produits selon les critères actuels
// Filtrer les produits selon les critères actuels
  List<ProduitMagasin> _getFilteredProducts() {
    return _produitsMagasin.where((product) {
      // Filtrer par état (actif/inactif)
      // Si on affiche seulement les actifs, on exclut les inactifs
      // Si on affiche les inactifs, on exclut les actifs
      if (_showActiveOnly != product.isActif) {
        return false;
      }

      // Filtrer par catégorie si une catégorie est sélectionnée
      if (_selectedCategory != null &&
          _selectedCategory != 'Toutes les catégories' &&
          product.categorie != _selectedCategory) {
        return false;
      }

      // Filtrer par terme de recherche
      if (_searchTerm.isNotEmpty &&
          !product.nomProduit
              .toLowerCase()
              .contains(_searchTerm.toLowerCase())) {
        return false;
      }

      return true;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _initMagasin();
    _verifierRole();
    _initUserInfo(); // Ajouter cette ligne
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
          'isGerant': false,
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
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

  // Initialisation du magasin en fonction de l'utilisateur
  Future<void> _initMagasin() async {
    // Utiliser Utils pour vérifier le statut de l'utilisateur dans un magasin
    final magasinStatus = Utils.checkUserMagasinStatus(widget.userData);

    // Si l'utilisateur est dans un magasin, utiliser cet ID
    if (magasinStatus['isInMagasin'] && magasinStatus['magasinId'] != null) {
      _selectedMagasinId = magasinStatus['magasinId'];
      // Charger les produits du magasin
      await _loadProduits();
    } else {
      // Fallback: utiliser le premier magasin disponible
      final magasins = _donneesMagasins.getTousMagasins();
      if (magasins.isNotEmpty) {
        _selectedMagasinId = magasins.first.id;
        // Charger les produits du magasin
        await _loadProduits();
      }
    }

    setState(() {
      _isLoading = false;
    });
  }

  // Charger les produits du magasin sélectionné
  Future<void> _loadProduits() async {
    if (_selectedMagasinId.isEmpty) return;

    try {
      // Utiliser le nouveau gestionnaire pour récupérer les produits
      final produits = await _gestionnaireProduits
          .getToutProduitsMagasin(_selectedMagasinId);

      setState(() {
        _produitsMagasin = produits;
      });
    } catch (e) {
      print('Erreur lors du chargement des produits: $e');
      // Afficher une notification d'erreur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              "Erreur lors du chargement des produits. Veuillez réessayer."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearch(String value) {
    setState(() {
      _searchTerm = value;
    });
  }

  void _handlepermission() {
    bool canUpdate = _isAdmin || _isGerant;
    if (!canUpdate) {
      _afficherMessagePermission();
      return;
    }
  }

  // Fonction pour mettre à jour la quantité critique
  void _updateQteCritique(
      String idProduit, String idMagasin, int nouvelleQteCritique) async {
    bool canUpdate = _isAdmin || _isGerant;
    if (!canUpdate) {
      _afficherMessagePermission();
      return;
    }
    final success = await _gestionnaireProduits.updateQteCritiqueProduit(
      idMagasin, idProduit, nouvelleQteCritique,
      _userId, // Ajouter l'ID utilisateur
      _userName,
    );

    if (success) {
      // Recharger les produits
      await _loadProduits();

      // Notification de succès
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Quantité critique mise à jour avec succès"),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      // Notification d'erreur
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text("Erreur lors de la mise à jour de la quantité critique"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _toggleProductStatus(String idProduit, bool currentStatus) {
    bool canUpdate = _isAdmin || _isGerant;
    if (!canUpdate) {
      _afficherMessagePermission();
      return;
    }
    // Si on va désactiver le produit, montrer une confirmation
    if (currentStatus) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirmation',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content:
              const Text('Êtes-vous sûr de vouloir désactiver ce produit ?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Fermer l'alerte sans action
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 10.0),
              ),
              child:
                  const Text('Annuler', style: TextStyle(color: Colors.black)),
            ),
            ElevatedButton(
              onPressed: () async {
                // Fermer l'alerte
                Navigator.pop(context);

                // Utiliser le gestionnaire pour désactiver le produit
                final success =
                    await _gestionnaireProduits.desactiverProduitDansMagasin(
                  _selectedMagasinId, idProduit,
                  _userId, // Ajouter l'ID utilisateur
                  _userName,
                );

                if (success) {
                  // Recharger les produits
                  await _loadProduits();

                  // Notification de succès
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Produit désactivé avec succès"),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  // Notification d'erreur
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text("Erreur lors de la désactivation du produit"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 10.0),
              ),
              child: const Text('Désactiver',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      );
    } else {
      // Si on va activer le produit, pas besoin de confirmation
      _gestionnaireProduits.ajouterProduitAuMagasin(_selectedMagasinId,
          idProduit, {'isActif': true}).then((success) async {
        if (success) {
          // Recharger les produits
          await _loadProduits();

          // Notification de succès
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Produit activé avec succès"),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Notification d'erreur
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Erreur lors de l'activation du produit"),
              backgroundColor: Colors.red,
            ),
          );
        }
      });
    }
  }

  // Fonction pour éditer un produit
  void _editProduct(ProduitMagasin produit) {
    bool canUpdate = _isAdmin || _isGerant;
    if (!canUpdate) {
      _afficherMessagePermission();
      return;
    }
    // Récupérer le dernier prix d'achat
    final dernierPrixAchat = _gestionnaireProduits.getDernierPrixAchat(produit);

    // Récupérer le dernier prix de vente
    final dernierPrixVenteObj =
        _gestionnaireProduits.getDernierPrixVente(produit);
    final dernierPrixVente =
        dernierPrixVenteObj != null ? dernierPrixVenteObj['prixVente'] : 0;

    final TextEditingController prixVenteController =
        TextEditingController(text: dernierPrixVente.toString());

    // Date d'entrée en vigueur (par défaut aujourd'hui)
    DateTime dateEntreeVigueur = DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setState) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text('Modifier le prix de vente',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: Container(
            width: MediaQuery.of(context).size.width * 0.8,
            constraints: BoxConstraints(
              maxWidth: 400,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Informations du produit (non modifiables)
                Text(
                  produit.nomProduit,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),

                Text(
                  'Catégorie: ${produit.categorie}',
                  style: TextStyle(
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 4),

                Text(
                  'Quantité: ${produit.qte} ${produit.unite ?? "kg"}',
                  style: TextStyle(
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 4),

                if (dernierPrixAchat != null)
                  Text(
                    'Prix d\'achat: ${dernierPrixAchat['prixAchat']} cfa / ${produit.unite ?? "kg"}',
                    style: TextStyle(
                      color: Colors.grey[700],
                    ),
                  ),

                SizedBox(height: 20),

                // Champ de saisie pour le prix de vente (modifiable)
                Text(
                  'Prix de vente (cfa):',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8),

                TextField(
                  controller: prixVenteController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8.0),
                      borderSide: BorderSide(
                        color: const Color(0xFFEEEEEE),
                        width: 1.0,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 14.0),
                    filled: true,
                    fillColor: Colors.grey[50],
                    suffixText: 'cfa / ${produit.unite ?? "kg"}',
                  ),
                  autofocus: true,
                ),

                SizedBox(height: 20),

                // Date d'entrée en vigueur
                Text(
                  'Date d\'entrée en vigueur:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8),

                // Sélecteur de date
                ModelSelecteurDateSimple(
                  selectedDate: dateEntreeVigueur,
                  onDateSelected: (date) {
                    setState(() {
                      dateEntreeVigueur = date;
                    });
                  },
                  hintText: 'Sélectionner une date',
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                ),
              ],
            ),
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 10.0),
                    backgroundColor: Colors.black,
                  ),
                  child: const Text(
                    'Annuler',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    // Valider que le prix est un nombre
                    final prixText = prixVenteController.text.trim();
                    if (prixText.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Le prix de vente est obligatoire"),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    num? nouveauPrix = num.tryParse(prixText);
                    if (nouveauPrix == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Le prix doit être un nombre valide"),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    // Mettre à jour le prix de vente
                    final success =
                        await _gestionnaireProduits.updatePrixVenteProduit(
                      _selectedMagasinId,
                      produit.idProduit,
                      nouveauPrix,
                      dateEntreeVigueur,
                      _userId, // Ajouter l'ID utilisateur
                      _userName,
                    );

                    // Fermer le dialogue
                    Navigator.pop(context);

                    if (success) {
                      // Recharger les produits
                      await _loadProduits();

                      // Notification de succès avec la date
                      final dateFormat = DateFormat('dd/MM/yyyy');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Prix de vente modifié avec succès. En vigueur à partir du ${dateFormat.format(dateEntreeVigueur)}",
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      // Notification d'erreur
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text("Erreur lors de la mise à jour du prix"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 10.0),
                  ),
                  child: const Text('Enregistrer',
                      style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final magasin = _donneesMagasins.getMagasinParId(_selectedMagasinId);
    final categories = _getCategories();
    final filteredProducts = _getFilteredProducts();

    return Scaffold(
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec nom du magasin
                  Row(
                    children: [
                      Text(
                        magasin?.nom ?? 'MAGASIN',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(
                        width: 30,
                      ),
                      // Onglets Actifs/Inactifs
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _showActiveOnly = true;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _showActiveOnly
                                  ? AppColors.orange
                                  : Colors.grey.shade200,
                              foregroundColor: _showActiveOnly
                                  ? Colors.white
                                  : Colors.black87,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Text('ACTIFS'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _showActiveOnly = false;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: !_showActiveOnly
                                  ? AppColors.orange
                                  : Colors.grey.shade200,
                              foregroundColor: !_showActiveOnly
                                  ? Colors.white
                                  : Colors.black87,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Text('INACTIFS'),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Barre de recherche
                  ModelChampsDeRecherche(
                    controller: _searchController,
                    hintText: 'Rechercher...',
                    onChanged: _handleSearch,
                  ),

                  const SizedBox(height: 16),

                  // Filtres de catégorie
                  ListeDesFiltres(
                    options: categories,
                    selectedOption:
                        _selectedCategory ?? 'Toutes les catégories',
                    onOptionSelected: (category) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  ),

                  const SizedBox(height: 8),

                  // En-têtes de colonne
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      children: [
                        // Point vert (pour l'alignement avec l'indicateur de disponibilité)
                        const SizedBox(width: 10),
                        const SizedBox(width: 14),

                        // PRODUITS (ajusté pour inclure la catégorie dans la même colonne)
                        const Expanded(
                          flex: 4, // 2+2 pour inclure la catégorie
                          child: Text(
                            'PRODUITS',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ),

                        // QUANTITÉ
                        Expanded(
                          flex: 2,
                          child: Text(
                            'QUANTITÉ',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.orange,
                            ),
                          ),
                        ),

                        // // PRIX ACHAT
                        // Expanded(
                        //   flex: 2,
                        //   child: Text(
                        //     'PRIX ACHAT',
                        //     style: TextStyle(
                        //       fontWeight: FontWeight.bold,
                        //       color: AppColors.orange,
                        //     ),
                        //   ),
                        // ),

                        // PRIX DE VENTE
                        Expanded(
                          flex: 2,
                          child: Text(
                            'PRIX DE VENTE',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.orange,
                            ),
                          ),
                        ),

                        // Espace pour les actions
                        const SizedBox(width: 120),
                      ],
                    ),
                  ),

                  const Divider(),

                  // Liste des produits
                  Expanded(
                    child: filteredProducts.isEmpty
                        ? Center(child: Text('Aucun produit trouvé'))
                        : ListView.builder(
                            itemCount: filteredProducts.length,
                            itemBuilder: (context, index) {
                              final produit = filteredProducts[index];

                              // Obtenir le dernier prix d'achat et de vente
                              final dernierPrixAchat = _gestionnaireProduits
                                  .getDernierPrixAchat(produit);
                              final prixAchatValue = dernierPrixAchat != null
                                  ? dernierPrixAchat['prixAchat']
                                  : 0;

                              // Calculer le dernier prix de vente
                              final dernierPrixVenteObj = _gestionnaireProduits
                                  .getDernierPrixVente(produit);
                              final dernierPrixVente =
                                  dernierPrixVenteObj != null
                                      ? dernierPrixVenteObj['prixVente']
                                      : 0;

                              return ModelLigneProduitCentreControleOrdi(
                                idProduit: produit.idProduit,
                                idMagasin: _selectedMagasinId,
                                nomProduit: produit.nomProduit,
                                categorie: produit.categorie,
                                quantite: produit.qte.toDouble(),
                                quantiteCritique: produit.qteCritique?.toDouble() ?? 0.0,
                                unite: produit.unite ?? 'kg',
                                prixAchat: '${prixAchatValue} cfa',
                                prixVente: '${dernierPrixVente} cfa',
                                disponible: produit.isActif,
                                onEdit: () => _editProduct(produit),
                                onToggleStatus: () => _toggleProductStatus(
                                    produit.idProduit, produit.isActif),
                                onUpdateQteCritique: _updateQteCritique,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
