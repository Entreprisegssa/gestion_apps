import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_produit_magasin.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_fournisseurs.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_produit_entree_stock_phone.dart';
import 'package:gestion_apps/com%20un/models/model_selecteur_date.dart';

import 'package:gestion_apps/variable/couleur.dart';

class FormualaireEntreeEnStockPhone extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  // Callback pour la création d'un nouveau bon
  final Function(EntreeEnStock)? onBonCreated;

  const FormualaireEntreeEnStockPhone({
    Key? key,
    this.onBonCreated,
    required this.userData,
    required this.magasinId,
  }) : super(key: key);

  @override
  State<FormualaireEntreeEnStockPhone> createState() =>
      _FormualaireEntreeEnStockPhoneState();
}

class _FormualaireEntreeEnStockPhoneState
    extends State<FormualaireEntreeEnStockPhone> {
  // Instance de la base de données magasins
// Instance de la base de données magasins
  // Instance du gestionnaire de produits par magasin
  final GestionnaireProduitsMagasin _gestionnaireProduitsParMagasin =
      GestionnaireProduitsMagasin();

  // Service de gestion des fournisseurs
  final FournisseurService _fournisseurService = FournisseurService();
  final NotificationService _notificationService = NotificationService();

  // Données utilisateur et magasin
  Map<String, dynamic>? _userData;
  String? _magasinId;
  String? _userId;
  String _storeName = '';
  String _userID = '';
  String _userName = '';

// Ajouter cette méthode pour initialiser les infos utilisateur
  void _initUserInfo() {
    setState(() {
      _storeName = widget.userData['store'] ?? 'Magasin';
      _userID = widget.userData['userId'] ?? '';
      _userName = widget.userData['nom'] ?? 'Utilisateur';
    });
  }

  // Liste des produits du magasin actuel
  List<ProduitMagasin> _produitsMagasin = [];

  // Liste des fournisseurs
  List<Fournisseur> _fournisseurs = [];

  // Contrôleurs pour les champs
  final TextEditingController _numeroController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  // Pour la date
  DateTime? _dateSelection = DateTime.now();

  // Pour le fournisseur
  String? _selectedFournisseur;

  // Liste des produits pour les items
  List<ProductItem> _productItems = [];
  final DonneesTableau _donneespays = DonneesTableau();

  @override
  void initState() {
    super.initState();
    _initUserInfo();
    // Récupérer les données utilisateur et magasin
    _getUserAndMagasinData();

    // Générer un numéro de bon automatique
    _generateBonNumber();

    // Charger les fournisseurs
    _chargerFournisseurs();

    // Ajouter un produit initial
    _addNewProductItem();
  }

  // Dans la méthode _getUserAndMagasinData()
  Future<void> _getUserAndMagasinData() async {
    try {
      // Récupérer les données de l'utilisateur actuel
      _userData = await _getCurrentUserData();
      print("UserData récupérées: $_userData"); // Debug

      if (_userData != null) {
        final magasinStatus = Utils.checkUserMagasinStatus(_userData!);
        _magasinId = magasinStatus['magasinId'];
        _userId = magasinStatus['userId'];

        print("MagasinId: $_magasinId"); // Debug
        print("UserId: $_userId"); // Debug

        // Charger les produits du magasin si l'utilisateur est dans un magasin
        if (_magasinId != null) {
          await _chargerProduitsMagasin();
        } else {
          print("L'utilisateur n'est associé à aucun magasin!"); // Debug
        }
      }
    } catch (e) {
      print('Erreur lors de la récupération des données utilisateur: $e');
    }
  }

  // Créer une notification pour l'entrée en stock avec plus de détails
  Future<void> _createStockEntryNotification(EntreeEnStock bon) async {
    try {
      // Produit principal pour le message (premier produit du bon)
      final premierProduit = bon.produits.first;
      final nbProduits = bon.produits.length;

      // Calcul du montant total de l'entrée en stock
      num montantTotal = bon.produits
          .fold(0, (sum, produit) => sum + (produit.qte * produit.prixAchat));

      // Construction du message supplémentaire
      String additionalInfo = '';
      if (nbProduits > 1) {
        additionalInfo = "et ${nbProduits - 1} autre(s) produit(s)";
      }

      // Préparer les détails de tous les produits pour les données additionnelles
      List<Map<String, dynamic>> detailsProduits = bon.produits
          .map((produit) => {
                'id': produit.id,
                'nom': produit.nom,
                'unite': produit.unite,
                'quantite': produit.qte,
                'prixAchat': produit.prixAchat,
                'total': produit.qte * produit.prixAchat
              })
          .toList();

      // Créer la notification
      await _notificationService.createStockNotification(
        storeId: _magasinId!,
        storeName: _storeName,
        productName: premierProduit.nom,
        quantity: premierProduit.qte,
        operation: 'entry',
        userId: _userId,
        userName: _userName,
        additionalInfo: additionalInfo,
        additionalData: {
          'bonNumero': bon.numBon,
          'dateLivraison': bon.dateLivraison,
          'fournisseur': bon.fournisseur,
          'fournisseurId': bon.fournisseurId,
          'montantTotal': montantTotal,
          'detailsProduits': detailsProduits,
        },
      );

      // Créer également une notification pour le fournisseur
      await _notificationService.createSupplierNotification(
        storeId: _magasinId!,
        storeName: _storeName,
        supplierName: bon.fournisseur,
        action: 'delivery_received',
        userId: _userId,
        userName: _userName,
        supplierId: bon.fournisseurId,
        orderNumber: bon.numBon,
        orderAmount: montantTotal.toDouble(),
        additionalData: {
          'detailsProduits': detailsProduits,
          'dateLivraison': bon.dateLivraison.toDate().toString(),
          'nombreProduits': nbProduits,
        },
      );

      print(
          'Notifications détaillées créées avec succès pour l\'entrée en stock');
    } catch (e) {
      print('Erreur lors de la création des notifications détaillées: $e');
      // Ne pas bloquer le processus si la notification échoue
    }
  }

// Dans la méthode _chargerProduitsMagasin()
  Future<void> _chargerProduitsMagasin() async {
    if (_magasinId != null) {
      try {
        print("Chargement des produits pour le magasin: $_magasinId"); // Debug
        _produitsMagasin = await _gestionnaireProduitsParMagasin
            .getProduitsMagasin(_magasinId!);
        print(
            "Nombre de produits chargés: ${_produitsMagasin.length}"); // Debug

        // Afficher les noms des produits chargés pour déboguer
        if (_produitsMagasin.isNotEmpty) {
          print(
              "Produits chargés: ${_produitsMagasin.map((p) => p.nomProduit).join(', ')}");
        } else {
          print("Aucun produit actif trouvé dans ce magasin");
        }

        setState(() {});
      } catch (e) {
        print('Erreur lors du chargement des produits: $e');
      }
    }
  }

  // Récupérer les données de l'utilisateur actuel
  Future<Map<String, dynamic>?> _getCurrentUserData() async {
    // À remplacer par votre logique de récupération utilisateur
    // Par exemple, si vous utilisez Firebase Auth:
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        return {
          'id': user.uid,
          ...userDoc.data() as Map<String, dynamic>,
        };
      }
    }
    return null;
  }

  // Charger les fournisseurs
  Future<void> _chargerFournisseurs() async {
    try {
      _fournisseurs = await _fournisseurService.getTousLesFournisseurs();
      setState(() {});
    } catch (e) {
      print('Erreur lors du chargement des fournisseurs: $e');
    }
  }

  @override
  void dispose() {
    _numeroController.dispose();
    _searchController.dispose();
    // Nettoyer les contrôleurs des produits
    for (var item in _productItems) {
      item.qtyController.dispose();
      item.priceController.dispose();
    }
    super.dispose();
  }

  // Générer un numéro de bon automatique
  void _generateBonNumber() {
    // Format: B + numéro séquentiel + année/mois/jour
    final now = DateTime.now();
    final dateStr = now.toString().substring(2, 10).replaceAll('-', '');
    final randomNum = (1000 + now.millisecond + now.microsecond) % 9000 + 1000;
    _numeroController.text = 'B$randomNum';
  }

  // Ajouter un nouveau produit
  void _addNewProductItem() {
    setState(() {
      _productItems.add(
        ProductItem(
          selectedProduct: null,
          qtyController: TextEditingController(),
          priceController: TextEditingController(),
        ),
      );
    });
  }

  // Supprimer un produit
  void _removeProductItem(int index) {
    setState(() {
      final item = _productItems.removeAt(index);
      // Nettoyer les contrôleurs
      item.qtyController.dispose();
      item.priceController.dispose();
    });
  }

  // Vérifie si un produit est déjà sélectionné dans une autre ligne

  // Calculer le total des prix d'achat des produits
  num _calculateTotalPrice() {
    num total = 0;
    for (var item in _productItems) {
      if (item.selectedProduct != null &&
          item.qtyController.text.isNotEmpty &&
          item.priceController.text.isNotEmpty) {
        try {
          num qty = num.tryParse(item.qtyController.text) ?? 0;
          num price = num.tryParse(item.priceController.text) ?? 0;
          total += qty * price;
        } catch (e) {
          // Ignorer les erreurs de conversion
        }
      }
    }
    return total;
  }

  // Validation et sauvegarde
  // Validation et sauvegarde
  void _validateAndSave() {
    // Vérifier si l'utilisateur est dans un magasin
    if (_magasinId == null) {
      _showErrorDialog(
          'Vous n\'êtes pas associé à un magasin. Impossible de créer une entrée en stock.');
      return;
    }

    // Vérifier que les champs obligatoires sont remplis
    if (_numeroController.text.isEmpty) {
      _showErrorDialog('Veuillez entrer un numéro de bon');
      return;
    }

    if (_selectedFournisseur == null) {
      _showErrorDialog('Veuillez sélectionner un fournisseur');
      return;
    }

    if (_productItems.isEmpty) {
      _showErrorDialog('Veuillez ajouter au moins un produit');
      return;
    }

    // Vérifier chaque produit
    for (int i = 0; i < _productItems.length; i++) {
      final item = _productItems[i];

      if (item.selectedProduct == null || item.selectedProduct!.isEmpty) {
        _showErrorDialog(
            'Veuillez sélectionner un produit pour la ligne ${i + 1}');
        return;
      }

      if (item.qtyController.text.isEmpty) {
        _showErrorDialog(
            'Veuillez entrer une quantité pour ${item.selectedProduct}');
        return;
      }

      if (item.priceController.text.isEmpty) {
        _showErrorDialog(
            'Veuillez entrer un prix pour ${item.selectedProduct}');
        return;
      }
    }

    // Tous les champs sont valides, procéder à la sauvegarde
    _saveEntreeStock();
  }

  // Sauvegarde des données

  void _saveEntreeStock() {
    // Convertir les produits en format ModelProduitBon
    List<ModelProduitBon> produitsList = _productItems.map((item) {
      // Trouver le produit dans la liste des produits du magasin
      final produit = _produitsMagasin.firstWhere(
        (p) => p.nomProduit == item.selectedProduct,
        orElse: () => _produitsMagasin.first,
      );

      return ModelProduitBon(
        id: produit.idProduit,
        nom: item.selectedProduct!,
        unite: item.unitType,
        qte: num.tryParse(item.qtyController.text) ?? 0,
        prixAchat: num.tryParse(item.priceController.text) ?? 0,
      );
    }).toList();

    // Trouver l'ID du fournisseur sélectionné
    String? fournisseurId;
    for (var fournisseur in _fournisseurs) {
      if (fournisseur.nomFournisseur == _selectedFournisseur) {
        fournisseurId = fournisseur.idFournisseur;
        break;
      }
    }

    // Création de l'objet EntreeEnStock
    final EntreeEnStock nouveauBon = EntreeEnStock(
      numBon: _numeroController.text,
      fournisseur: _selectedFournisseur!,
      fournisseurId: fournisseurId,
      dateLivraison: Timestamp.fromDate(_dateSelection!),
      produits: produitsList,
      magasinId: _magasinId!,
      userId: _userId!,
      dateCreation: Timestamp.now(),
    );

    // Enregistrer dans Firebase
    FirebaseFirestore.instance
        .collection('magasins')
        .doc(_magasinId)
        .collection('entrees_stock')
        .add(nouveauBon.toFirestore())
        .then((docRef) {
      // Mettre à jour les stocks des produits
      _updateProductsStock(nouveauBon.produits);
      _createStockEntryNotification(nouveauBon);

      // Appeler le callback s'il est défini pour actualiser la liste
      if (widget.onBonCreated != null) {
        widget.onBonCreated!(nouveauBon);
      }

      // Afficher le dialogue de succès et réinitialiser le formulaire
      _showSuccessDialog();
    }).catchError((error) {
      // Afficher l'erreur
      _showErrorDialog('Erreur lors de l\'enregistrement: $error');
    });
  }

  // Mettre à jour les stocks des produits

  // Mettre à jour les stocks des produits
  Future<void> _updateProductsStock(List<ModelProduitBon> produits) async {
    for (var produit in produits) {
      try {
        // Récupérer le produit actuel dans le magasin
        DocumentSnapshot produitDoc = await FirebaseFirestore.instance
            .collection('magasins')
            .doc(_magasinId)
            .collection('produits')
            .doc(produit.id)
            .get();

        if (produitDoc.exists) {
          // Calculer la nouvelle quantité
          Map<String, dynamic> data = produitDoc.data() as Map<String, dynamic>;
          num qteActuelle = data['qte'] ?? 0;
          num nouvelleQte = qteActuelle + produit.qte;

          // Mettre à jour le stock
          await _gestionnaireProduitsParMagasin.updateStockProduit(
              _magasinId!, produit.id, nouvelleQte, _userId, _storeName);
        }
      } catch (e) {
        print('Erreur lors de la mise à jour du stock pour ${produit.nom}: $e');
      }
    }
  }

  // Afficher le dialogue de succès
  // Remplacez la méthode _showSuccessDialog actuelle par celle-ci
  void _showSuccessDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Succès",
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        // Animations pour l'échelle et l'opacité
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOutBack,
        );

        // Animer la taille et la position
        final scaleValue =
            Tween<double>(begin: 0.7, end: 1.0).animate(curvedAnimation);
        final offsetValue =
            Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
                .animate(curvedAnimation);

        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 4 * animation.value,
            sigmaY: 4 * animation.value,
          ),
          child: SlideTransition(
            position: offsetValue,
            child: ScaleTransition(
              scale: scaleValue,
              child: FadeTransition(
                opacity: animation,
                child: AlertDialog(
                  backgroundColor: Colors.white,
                  elevation: 24,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  contentPadding: EdgeInsets.zero,
                  content: Container(
                    width: MediaQuery.of(context).size.width * 0.8,
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // En-tête avec icône
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          decoration: BoxDecoration(
                            color: AppColors.vert.withOpacity(0.1),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(20),
                              topRight: Radius.circular(20),
                            ),
                          ),
                          child: Center(
                            child: AnimatedBuilder(
                              animation: animation,
                              builder: (context, child) {
                                return Transform.scale(
                                  scale: 1.0 +
                                      0.2 *
                                          CurvedAnimation(
                                            parent: animation,
                                            curve: Interval(0.4, 0.8,
                                                curve: Curves.elasticOut),
                                          ).value,
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.vert,
                                      borderRadius: BorderRadius.circular(50),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              AppColors.vert.withOpacity(0.3),
                                          blurRadius: 12,
                                          spreadRadius: 2,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 36,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        // Titre
                        Padding(
                          padding: const EdgeInsets.only(
                              top: 24, left: 24, right: 24),
                          child: Text(
                            "Entrée en stock enregistrée",
                            style: TextStyle(
                              color: AppColors.vert,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        // Message
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          child: Text(
                            "L'entrée en stock a été enregistrée avec succès dans la base de données.",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[800],
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        // Bouton d'action
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                              // Réinitialiser le formulaire après fermeture du dialogue
                              _resetForm();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.vert,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              "Fermer",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Widget pour ajouter un nouveau fournisseur
  // Widget pour ajouter un nouveau fournisseur
  Future<String?> _showAddFournisseurDialog(BuildContext context) async {
    final TextEditingController nomController = TextEditingController();
    final TextEditingController contactController = TextEditingController();
    final List<String> _pays = _donneespays.pays;
    String? selectedPays = _pays.first;
    String? newFournisseur;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setState) {
        return AlertDialog(
          backgroundColor: AppColors.blanc,
          title: const Text('Ajouter un fournisseur',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Container(
              width: MediaQuery.of(context).size.width * 0.8,
              constraints: const BoxConstraints(
                maxWidth: 400,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Nom du fournisseur
                  TextField(
                    controller: nomController,
                    decoration: InputDecoration(
                      hintText: 'Nom du fournisseur',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: const BorderSide(
                          color: Color(0xFFEEEEEE),
                          width: 1.0,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 14.0),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 15),

                  // Contact
                  TextField(
                    controller: contactController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'Contact',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                        borderSide: const BorderSide(
                          color: Color(0xFFEEEEEE),
                          width: 1.0,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 14.0),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                  ),

                  const SizedBox(height: 15),

                  // Sélection du pays
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8.0),
                      border: Border.all(
                        color: const Color(0xFFEEEEEE),
                        width: 1.0,
                      ),
                      color: Colors.grey[50],
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedPays,
                        isExpanded: true,
                        hint: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text('Sélectionner un pays'),
                        ),
                        icon: const Padding(
                          padding: EdgeInsets.only(right: 12.0),
                          child: Icon(Icons.keyboard_arrow_down),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        borderRadius: BorderRadius.circular(8.0),
                        items: _pays.map((String pays) {
                          return DropdownMenuItem<String>(
                            value: pays,
                            child: Text(pays),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          setState(() {
                            selectedPays = newValue;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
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
                    style: TextStyle(color: AppColors.blanc),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (nomController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Le nom du fournisseur est obligatoire",
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    // Vérifier si le fournisseur existe déjà
                    if (_fournisseurs
                        .any((f) => f.nomFournisseur == nomController.text)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Un fournisseur avec le nom '${nomController.text}' existe déjà",
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    // Créer un nouveau fournisseur
                    Fournisseur nouveauFournisseur = Fournisseur(
                      idFournisseur: '', // Sera généré par Firebase
                      nomFournisseur: nomController.text,
                      contact: contactController.text,
                      pays: selectedPays ?? '',
                      photoUrl: '',
                      isActive: true,
                    );

                    try {
                      // Ajouter le fournisseur à la base de données
                      String idFournisseur = await _fournisseurService
                          .ajouterFournisseur(nouveauFournisseur,
                              storeId: widget.magasinId,
                              storeName: _storeName,
                              userId: _userID,
                              userName: _userName);

                      // Créer un nouvel objet Fournisseur avec l'ID généré
                      nouveauFournisseur = Fournisseur(
                        idFournisseur: idFournisseur,
                        nomFournisseur: nomController.text,
                        contact: contactController.text,
                        pays: selectedPays ?? '',
                        photoUrl: '',
                        isActive: true,
                      );

                      // Ajouter le fournisseur à la liste locale
                      this.setState(() {
                        _fournisseurs.add(nouveauFournisseur);
                        _selectedFournisseur =
                            nouveauFournisseur.nomFournisseur;
                      });
                      Navigator.pop(context);

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Fournisseur '${nomController.text}' ajouté avec succès",
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "Erreur lors de l'ajout du fournisseur: $e",
                          ),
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
                  child: const Text('Ajouter',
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

    return newFournisseur;
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text("Erreur", style: TextStyle(color: Colors.red)),
          content: Text(
            message,
            style: const TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text("OK",
                  style: TextStyle(
                      color: AppColors.vert, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Récupérer la liste des produits depuis DonneesMagasins
    // Récupérer la liste des produits depuis DonneesMagasins
    final allProductNames = _produitsMagasin.map((p) => p.nomProduit).toList();

    print("Produits disponibles pour la sélection: $allProductNames");
    // Récupérer les noms des fournisseurs
    final fournisseurNames = _fournisseurs
        .where((f) => f.isActive) // Ne prendre que les fournisseurs actifs
        .map((f) => f.nomFournisseur)
        .toList();

    // Calculer le total des prix
    final totalPrix = _calculateTotalPrice();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.01),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre de la section et total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 300,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.vert.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      size: 18,
                      color: AppColors.vert,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Total: ${totalPrix.toStringAsFixed(0)} FCFA",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.vert,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Section du numéro de bon et date
          Row(
            children: [
              // Numéro de bon
              Expanded(
                flex: 1,
                child: ModelChampsAvecSuffixe(
                  controller: _numeroController,
                  hint: 'Numéro du bon',
                  prefixIcon: Icons.receipt_outlined,
                  onTap: () {},
                ),
              ),
              const SizedBox(width: 8),

              // Date de livraison (sélectionnable)
              Expanded(
                flex: 1,
                child: ModelSelecteurDateSimple(
                  selectedDate: _dateSelection,
                  onDateSelected: (date) {
                    setState(() {
                      _dateSelection = date;
                    });
                  },
                  hintText: 'Date de livraison',
                  selectedColor: AppColors.orange,
                  height: 48,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  borderRadius: 8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Sélection du fournisseur
          ChampsSelectionAvecRecherche(
            availableOptions:
                _fournisseurs.map((f) => f.nomFournisseur).toList(),
            selectedOption: _selectedFournisseur,
            onOptionSelected: (value) {
              setState(() {
                _selectedFournisseur = value;
              });
            },
            onAddNewOption: () async {
              // Logique pour ajouter un nouveau fournisseur
              await _showAddFournisseurDialog(context);
            },
            hint: 'Sélectionner un fournisseur',
            searchHint: 'Rechercher un fournisseur...',
            dialogTitle: 'Sélectionner un fournisseur',
            prefixIcon: Icons.person_outline,
            prefixIconColor: AppColors.orange,
            showSuffixIcon: true,
          ),
          const SizedBox(height: 24),

          // Séparateur et titre des produits
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Produits",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.vert,
                ),
              ),
              // Bouton pour ajouter un produit
              ElevatedButton.icon(
                onPressed: _addNewProductItem,
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text("Ajouter un produit",
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Liste des produits
          Expanded(
            child: _productItems.isEmpty
                ? Center(
                    child: Text(
                      "Aucun produit ajouté",
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  )
                : ListView.builder(
                    itemCount: _productItems.length,
                    itemBuilder: (context, index) {
                      final item = _productItems[index];
                      return ModelProduitEntreeStockPhone(
                        selectedProduct: item.selectedProduct,
                        availableProducts: allProductNames,
                        onProductSelected: (product) {
                          // Vérifier si ce produit est déjà sélectionné dans une autre ligne
                          bool isDuplicate = false;
                          int duplicateIndex = -1;

                          for (int i = 0; i < _productItems.length; i++) {
                            var otherItem = _productItems[i];
                            if (otherItem != item &&
                                otherItem.selectedProduct == product) {
                              isDuplicate = true;
                              duplicateIndex = i +
                                  1; // +1 pour afficher l'index utilisateur (commençant à 1)
                              break;
                            }
                          }

                          if (isDuplicate) {
                            // Afficher une alerte avec un message détaillé sur le produit en double
                            _showErrorDialog(
                                'Ce produit est déjà présent dans la ligne ${duplicateIndex}. '
                                'Afin d\'éviter les doublons, chaque produit ne peut être ajouté qu\'une seule fois par bon d\'entrée.');
                            return;
                          }

                          setState(() {
                            item.selectedProduct = product;

                            if (product != null) {
                              // Rechercher le produit sélectionné dans la liste des produits du magasin
                              final produitSelectionne =
                                  _produitsMagasin.firstWhere(
                                (p) => p.nomProduit == product,
                                orElse: () => _produitsMagasin.first,
                              );

                              if (produitSelectionne.prixAchat.isNotEmpty) {
                                // Trouver le prix d'achat le plus récent
                                final prixAchat =
                                    List<Map<String, dynamic>>.from(
                                        produitSelectionne.prixAchat)
                                      ..sort((a, b) {
                                        final dateA = a['date']
                                            as Timestamp?; // Note the ? for nullable
                                        final dateB = b['date'] as Timestamp?;

                                        // Handle cases where either date is null
                                        if (dateA == null && dateB == null)
                                          return 0;
                                        if (dateA == null)
                                          return 1; // Put null dates at the end
                                        if (dateB == null)
                                          return -1; // Put null dates at the end

                                        return dateB.compareTo(
                                            dateA); // Tri décroissant (du plus récent au plus ancien)
                                      });

                                if (prixAchat.isNotEmpty &&
                                    prixAchat.first['prixAchat'] != null) {
                                  item.priceController.text =
                                      prixAchat.first['prixAchat'].toString();
                                }
                              }
                            }
                          });
                        },
                        onAddNewProduct: null, // Désactiver l'ajout de produit
                        qtyController: item.qtyController,
                        unitType: item.unitType,
                        priceController: item.priceController,
                        onDelete: () => _removeProductItem(index),
                        onChanged: () {
                          // Forcer le recalcul du total lorsqu'une valeur change
                          setState(() {});
                        },
                      );
                    },
                  ),
          ),

          // Bouton d'enregistrement
          // Bouton d'enregistrement
          SafeActionButtons.custom(
            text: 'ENREGISTRER',
            onPressed: () async => _validateAndSave(),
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
          ),
        ],
      ),
    );
  }

  // Réinitialisation du formulaire
  void _resetForm() {
    setState(() {
      // Générer un nouveau numéro de bon
      _generateBonNumber();

      // Réinitialiser la date
      _dateSelection = DateTime.now();

      // Réinitialiser le fournisseur
      _selectedFournisseur = null;

      // Supprimer tous les produits
      for (var item in _productItems) {
        item.qtyController.dispose();
        item.priceController.dispose();
      }
      _productItems.clear();

      // Ajouter un nouveau produit vide
      _addNewProductItem();
    });
  }
}

// Classe pour gérer les données de chaque produit
class ProductItem {
  String? selectedProduct;
  String unitType;
  final TextEditingController qtyController;
  final TextEditingController priceController;

  ProductItem({
    this.selectedProduct,
    this.unitType = 'Kg',
    required this.qtyController,
    required this.priceController,
  });
}

// Extension pour l'objet EntreeEnStock
extension EntreeEnStockExtension on EntreeEnStock {
  // Convertir en Map pour Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'numBon': numBon,
      'fournisseur': fournisseur,
      'fournisseurId': fournisseurId,
      'dateLivraison': dateLivraison,
      'produits': produits
          .map((p) => {
                'id': p.id,
                'nom': p.nom,
                'unite': p.unite,
                'qte': p.qte,
                'prixAchat': p.prixAchat,
              })
          .toList(),
      'magasinId': magasinId,
      'userId': userId,
      'dateCreation': dateCreation,
    };
  }
}

class FormualaireBonPhone extends StatefulWidget {
  final Function(EntreeEnStock) onBonCreated;
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const FormualaireBonPhone(
      {super.key,
      required this.onBonCreated,
      required this.userData,
      required this.magasinId});

  @override
  State<FormualaireBonPhone> createState() => _FormualaireBonPhoneState();
}

class _FormualaireBonPhoneState extends State<FormualaireBonPhone> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FORMULAIRE D\'ENTRÉE EN STOCK',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: AppColors.vert,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      backgroundColor: AppColors.blanc,
      body: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Expanded(
              child: FormualaireEntreeEnStockPhone(
                onBonCreated: widget.onBonCreated,
                magasinId: widget.magasinId,
                userData: widget.userData,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
