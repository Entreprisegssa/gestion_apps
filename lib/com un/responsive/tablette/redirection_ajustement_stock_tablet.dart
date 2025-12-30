import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_stock.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_ajustement.dart';
import 'package:gestion_apps/com%20un/models/model_produit_ajustement.dart';
import 'package:gestion_apps/com%20un/models/selecteur_bon.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RedirectionAjustementStockTablet extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const RedirectionAjustementStockTablet(
      {Key? key, required this.userData, required this.magasinId})
      : super(key: key);

  @override
  State<RedirectionAjustementStockTablet> createState() =>
      _RedirectionAjustementStockTabletState();
}

class _RedirectionAjustementStockTabletState
    extends State<RedirectionAjustementStockTablet>
    with SingleTickerProviderStateMixin {
  // Gestionnaires
  final _gestionnaireAjustement = GestionnaireAjustementBon();
    final _gestionnaireStock = GestionnaireStock();

  // Variables d'état
  List<EntreeEnStock> _entreesStock = [];
  List<Map<String, dynamic>> _produitsDuBon = [];
  List<Map<String, dynamic>> _historiqueBon = [];
  bool _isLoading = true;
  bool _isAjusting = false;
  String? _userId;
  String? _magasinId;
  EntreeEnStock? _bonSelectionne;
  // Liste des motifs d'ajustement prédéfinis
  final List<String> _motifsAjustement = [
    'Inventaire physique',
    'Produits périmés ou endommagés',
    'Erreur de saisie initiale',
    'Écart de livraison',
    'Produits volés ou perdus',
    'Don ou échantillon',
    'Ajustement administratif',
    'Autre motif'
  ];

  final TextEditingController motifController = TextEditingController();

// Nous devons initialiser une variable pour stocker le motif sélectionné juste après cette déclaration:
// Ajoutez cette ligne après la déclaration de motifController
  String? selectedMotif;
  bool _historiqueVisible = false;

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _isGerant = false;
  bool _isControleur = false;
  bool _canManageAdjustments = false;

  // Contrôleur d'animation pour le panneau d'historique
  // Utilisez cette initialisation:
  AnimationController? _animationController;
  Animation<double>? _animation;

  String _storeName = '';
  String _userName = '';

// Ajouter cette méthode pour initialiser les infos utilisateur
  void _initUserInfo() {
    setState(() {
      _storeName = widget.userData['store'] ?? '';
      _userName = widget.userData['nom'] ?? 'Utilisateur';
    });
  }

  @override
  void initState() {
    super.initState();
    // Initialiser le contrôleur d'animation ici
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: _animationController!, curve: Curves.easeInOut));

    _getUserInfos().then((_) => _chargerDonnees());
    _verifierRole();
    _initUserInfo();
  }

  @override
  void dispose() {
    _animationController?.dispose();
    super.dispose();
  }

  // Récupération des informations utilisateur et magasin
  Future<void> _getUserInfos() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Récupérer l'utilisateur connecté
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception("Aucun utilisateur connecté");
      }

      _userId = currentUser.uid;

      // Récupérer les infos utilisateur depuis Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(_userId)
          .get();

      if (!userDoc.exists) {
        throw Exception("Profil utilisateur non trouvé");
      }

      // Récupérer l'ID du magasin actuel
      final userData = userDoc.data() as Map<String, dynamic>;
      _magasinId = userData['currentMagasinId'] as String?;

      if (_magasinId == null) {
        throw Exception("Aucun magasin sélectionné pour cet utilisateur");
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      _afficherMessageErreur(
          "Erreur lors de la récupération des informations utilisateur: $e");
    }
  }

  // Chargement initial des données
  Future<void> _chargerDonnees() async {
    if (_magasinId == null) {
      _afficherMessageErreur("Aucun magasin sélectionné");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Charger les entrées en stock
      final entreesStock = await _gestionnaireStock
          .recupererEntreesEnStockParMagasin(_magasinId!);

      setState(() {
        _entreesStock = entreesStock;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      _afficherMessageErreur("Erreur lors du chargement des données: $e");
    }
  }

  // Sélectionner un bon et charger ses produits et historique
  Future<void> _selectionnerBon(EntreeEnStock bon) async {
    if (_magasinId == null) {
      _afficherMessageErreur("Aucun magasin sélectionné");
      return;
    }

    if (bon.id == null || bon.id!.isEmpty) {
      _afficherMessageErreur("ID du bon invalide");
      return;
    }

    setState(() {
      _isLoading = true;
      _bonSelectionne = bon;
      _produitsDuBon = [];
      _historiqueBon = [];
    });

    try {
      // Récupérer les détails du bon
      final bonDetails = await _gestionnaireAjustement.recupererDetailsBon(
          _magasinId!, bon.id!);

      if (bonDetails == null) {
        throw Exception("Impossible de récupérer les détails du bon");
      }

      // Récupérer l'historique des ajustements
      final historique = await _gestionnaireAjustement
          .recupererHistoriqueAjustements(_magasinId!, bon.id!);

      setState(() {
        if (bonDetails.containsKey('produits')) {
          _produitsDuBon =
              List<Map<String, dynamic>>.from(bonDetails['produits']);
        }
        _historiqueBon = historique;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      _afficherMessageErreur(
          "Erreur lors du chargement des détails du bon: $e");
    }
  }

  // Vérifier le rôle de l'utilisateur et ses permissions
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
          'isControleur': false,
          'canManageAdjustments': false,
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isControleur = _roleFlags['isControleur'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
        _canManageAdjustments = _roleFlags['canManageAdjustments'] ?? false;
      });

      // Initialiser la liste locale avec les utilisateurs existants
      _getUserInfos();
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      // Charger quand même les données en cas d'erreur
      _getUserInfos();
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

  // Méthode pour afficher le dialogue d'ajustement
  void _afficherDialogueAjustement(Map<String, dynamic> produit) {
    bool canEdit =
        _isAdmin || _isGerant || _isControleur || _canManageAdjustments;

    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    // Vérification de sécurité
    if (produit['id'] == null || produit['id'].toString().isEmpty) {
      _afficherMessageErreur("ID du produit invalide");
      return;
    }

    final TextEditingController quantiteController =
        TextEditingController(text: "0");
    final TextEditingController motifController = TextEditingController();
    bool isAddition = true;

    // Vérifier si le produit existe dans le stock global
    FirebaseFirestore.instance
        .collection('magasins')
        .doc(_magasinId)
        .collection('produits')
        .doc(produit['id'])
        .get()
        .then((document) {
      if (!document.exists) {
        Navigator.of(context).pop();
        _afficherMessageErreur("Ce produit n'existe pas dans le stock global.");
        return;
      }

      double stockGlobalActuel = 0;
      try {
        if (document.data() != null && document.data()!.containsKey('qte')) {
          stockGlobalActuel = (document.data()!['qte'] as num).toDouble();
        }
      } catch (e) {
        print("Erreur lors de la récupération du stock global: $e");
      }

      showDialog(
        context: context,
        barrierDismissible: false, // Empêcher la fermeture en cliquant à côté
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              // Dialog plus large pour tablette
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // En-tête
                    Row(
                      children: [
                        Icon(
                          Icons.edit,
                          color: AppColors.orange,
                          size: 28, // Un peu plus grand pour tablette
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Ajuster le stock de ${produit['nom'] ?? "Produit"}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20, // Plus grand pour tablette
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const Divider(height: 24),

                    // Contenu principal - Layout adapté tablette
                    Flexible(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Info du produit dans une ligne (layout tablette)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Quantité bon (colonne gauche)
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: Colors.grey.shade200),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Quantité dans le bon:',
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: Colors.grey.shade700,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '${produit['qte'] ?? 0} ${produit['unite'] ?? ""}',
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 12),

                                  // Stock global (colonne droite)
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: Colors.blue.shade100),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Stock global actuel:',
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: Colors.blue.shade700,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '$stockGlobalActuel ${produit['unite'] ?? ""}',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue.shade800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              if (produit['prixAchat'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.vert.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Prix d\'achat: ${produit['prixAchat']} FCFA',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.vert,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ),

                              const SizedBox(height: 24),

                              // Type d'ajustement (Ajouter/Retirer)
                              const Text(
                                'Type d\'ajustement du stock:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Boutons de sélection
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setDialogState(() {
                                          isAddition = true;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 16),
                                        decoration: BoxDecoration(
                                          color: isAddition
                                              ? Colors.green.withOpacity(0.2)
                                              : Colors.grey.withOpacity(0.1),
                                          borderRadius: const BorderRadius.only(
                                            topLeft: Radius.circular(8),
                                            bottomLeft: Radius.circular(8),
                                          ),
                                          border: Border.all(
                                            color: isAddition
                                                ? Colors.green
                                                : Colors.grey.withOpacity(0.3),
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_circle,
                                              color: isAddition
                                                  ? Colors.green
                                                  : Colors.grey,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Ajouter au stock',
                                              style: TextStyle(
                                                color: isAddition
                                                    ? Colors.green
                                                    : Colors.grey,
                                                fontWeight: isAddition
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        setDialogState(() {
                                          isAddition = false;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 16),
                                        decoration: BoxDecoration(
                                          color: !isAddition
                                              ? Colors.red.withOpacity(0.2)
                                              : Colors.grey.withOpacity(0.1),
                                          borderRadius: const BorderRadius.only(
                                            topRight: Radius.circular(8),
                                            bottomRight: Radius.circular(8),
                                          ),
                                          border: Border.all(
                                            color: !isAddition
                                                ? Colors.red
                                                : Colors.grey.withOpacity(0.3),
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.remove_circle,
                                              color: !isAddition
                                                  ? Colors.red
                                                  : Colors.grey,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Retirer du stock',
                                              style: TextStyle(
                                                color: !isAddition
                                                    ? Colors.red
                                                    : Colors.grey,
                                                fontWeight: !isAddition
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 24),

                              // Quantité et Motif côte à côte pour optimiser l'espace
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Quantité (gauche)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Quantité:',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextField(
                                          controller: quantiteController,
                                          keyboardType: const TextInputType
                                              .numberWithOptions(decimal: true),
                                          decoration: InputDecoration(
                                            hintText: 'Entrez la quantité',
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            prefixIcon: const Icon(Icons.edit),
                                            suffixText: produit['unite'] ?? "",
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              borderSide: BorderSide(
                                                color: isAddition
                                                    ? Colors.green
                                                    : Colors.red,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                          onChanged: (value) {
                                            // Validation en temps réel
                                            final parsedValue =
                                                double.tryParse(value);
                                            if (parsedValue != null &&
                                                parsedValue < 0) {
                                              quantiteController.text = "0";
                                            }

                                            // Si c'est une diminution, vérifier que la quantité ne dépasse pas le stock global
                                            if (!isAddition &&
                                                parsedValue != null &&
                                                parsedValue >
                                                    stockGlobalActuel) {
                                              setDialogState(() {
                                                quantiteController.text =
                                                    stockGlobalActuel
                                                        .toString();
                                              });
                                            }
                                          },
                                        ),
                                        if (!isAddition)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 8),
                                            child: Text(
                                              'Maximum: $stockGlobalActuel ${produit['unite'] ?? ""}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey.shade600,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(width: 16),

                                  // Motif (droite)
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Et remplacez-la par ce code:
                                        const Text(
                                          'Motif de l\'ajustement:',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
// Dropdown pour sélectionner un motif prédéfini
                                        Container(
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                                color: Colors.grey.shade400),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: DropdownButtonHideUnderline(
                                            child: DropdownButton<String>(
                                              isExpanded: true,
                                              hint: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12),
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.category,
                                                        color: Colors
                                                            .grey.shade600),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                        'Sélectionnez un motif',
                                                        style: TextStyle(
                                                            color: Colors.grey
                                                                .shade600)),
                                                  ],
                                                ),
                                              ),
                                              value: _motifsAjustement.contains(
                                                      motifController.text)
                                                  ? motifController.text
                                                  : null,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              items: _motifsAjustement
                                                  .map((String motif) {
                                                return DropdownMenuItem<String>(
                                                  value: motif,
                                                  child: Text(
                                                    motif,
                                                    style: const TextStyle(
                                                        fontSize: 15),
                                                  ),
                                                );
                                              }).toList(),
                                              onChanged: (String? newValue) {
                                                setDialogState(() {
                                                  motifController.text =
                                                      newValue ?? '';
                                                  selectedMotif =
                                                      newValue; // Mettre à jour la variable locale
                                                });
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 20),

                              // Note explicative
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.yellow.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.yellow.shade300),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: Colors.amber.shade800,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Cette opération ajustera le stock global sans modifier la quantité dans le bon.',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.amber.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const Divider(height: 24),

                    // Boutons d'action (bas)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                          child: const Text(
                            'ANNULER',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () async {
                            // Validation
                            if (motifController.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Veuillez indiquer un motif'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            final quantite =
                                double.tryParse(quantiteController.text);
                            if (quantite == null || quantite <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Veuillez entrer une quantité valide'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            // Vérifier que la quantité à retirer ne dépasse pas le stock global
                            if (!isAddition && quantite > stockGlobalActuel) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Vous ne pouvez pas retirer plus que le stock disponible ($stockGlobalActuel)'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            // Fermer la boîte de dialogue
                            Navigator.of(context).pop();

                            // Effectuer l'ajustement
                            await _appliquerAjustement(
                              produit['id'],
                              quantite,
                              isAddition,
                              motifController.text.trim(),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                isAddition ? Colors.green : Colors.red,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                          ),
                          child: Text(
                            isAddition
                                ? 'Ajouter au stock'
                                : 'Retirer du stock',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }).catchError((error) {
      _afficherMessageErreur(
          "Erreur lors de la vérification du stock global: $error");
    });
  }

  // Méthode pour appliquer l'ajustement
  Future<void> _appliquerAjustement(
      String produitId, double quantite, bool isAddition, String motif) async {
    // Vérification des paramètres d'entrée
    if (produitId.isEmpty) {
      _afficherMessageErreur("ID du produit invalide");
      return;
    }

    if (quantite <= 0) {
      _afficherMessageErreur("La quantité doit être supérieure à zéro");
      return;
    }

    if (motif.trim().isEmpty) {
      _afficherMessageErreur("Le motif ne peut pas être vide");
      return;
    }

    if (_bonSelectionne == null || _userId == null || _magasinId == null) {
      _afficherMessageErreur("Informations manquantes pour l'ajustement");
      return;
    }

    if (_bonSelectionne!.id == null || _bonSelectionne!.id!.isEmpty) {
      _afficherMessageErreur("ID du bon invalide");
      return;
    }
    // Vérifiez directement le paramètre motif à la place
    if (!_motifsAjustement.contains(motif)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Motif non valide'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isAjusting = true;
    });

    try {
      // Trouver le produit dans la liste du bon (pour référence seulement)
      Map<String, dynamic>? produit;
      try {
        for (var p in _produitsDuBon) {
          if (p['id'] == produitId) {
            produit = Map<String, dynamic>.from(p);
            break;
          }
        }
      } catch (e) {
        _afficherMessageErreur("Erreur lors de la recherche du produit: $e");
        setState(() {
          _isAjusting = false;
        });
        return;
      }

      if (produit == null) {
        _afficherMessageErreur("Produit non trouvé dans le bon sélectionné");
        setState(() {
          _isAjusting = false;
        });
        return;
      }

      // Vérification des propriétés du produit
      if (!produit.containsKey('qte')) {
        _afficherMessageErreur("Propriété 'qte' manquante dans le produit");
        setState(() {
          _isAjusting = false;
        });
        return;
      }

      // Récupérer la quantité actuelle du produit dans le bon (pour référence)
      double qteReference;
      try {
        qteReference = (produit['qte'] as num).toDouble();
      } catch (e) {
        _afficherMessageErreur(
            "Erreur de conversion de la quantité de référence: $e");
        setState(() {
          _isAjusting = false;
        });
        return;
      }

      // Calculer la nouvelle quantité théorique (la quantité du bon ne sera pas modifiée)
      // Cette quantité est utilisée pour le calcul de la différence à appliquer au stock global
      final double nouvelleQuantite =
          isAddition ? qteReference + quantite : qteReference - quantite;

      // Empêcher les quantités négatives (pour le calcul)
      if (nouvelleQuantite < 0) {
        _afficherMessageErreur("La quantité ne peut pas être négative");
        setState(() {
          _isAjusting = false;
        });
        return;
      }

      // Effectuer l'ajustement (qui ne modifiera que le stock global)
      bool success = false;
      try {
        success = await _gestionnaireAjustement.ajusterProduitBon(
            _magasinId!,
            _bonSelectionne!.id!,
            userName: _userName,
            storeName: _storeName,
            produitId,
            nouvelleQuantite, // Cette valeur sert juste à calculer la différence
            motif,
            _userId!);
      } catch (e) {
        _afficherMessageErreur("Erreur lors de l'ajustement: $e");
        setState(() {
          _isAjusting = false;
        });
        return;
      }

      if (success) {
        try {
          // Recharger les données du bon et l'historique
          await _selectionnerBon(_bonSelectionne!);

          // Important: réinitialiser _isAjusting même en cas de succès
          setState(() {
            _isAjusting = false;
          });

          // Afficher un message de succès
          String unite =
              produit.containsKey('unite') ? produit['unite'] as String : "";

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isAddition
                  ? 'Ajout de $quantite $unite au stock effectué avec succès'
                  : 'Retrait de $quantite $unite du stock effectué avec succès'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        } catch (e) {
          // Même si l'ajustement a réussi, une erreur lors du rechargement des données
          // ne devrait pas être considérée comme un échec complet
          _afficherMessageErreur(
              "Ajustement réussi mais erreur lors du rechargement des données: $e");
          setState(() {
            _isAjusting = false;
          });
        }
      } else {
        setState(() {
          _isAjusting = false;
        });
        _afficherMessageErreur("Échec de l'ajustement. Veuillez réessayer.");
      }
    } catch (e) {
      setState(() {
        _isAjusting = false;
      });
      _afficherMessageErreur("Erreur générale lors de l'ajustement: $e");
    }
  }

  // Afficher un message d'erreur
  void _afficherMessageErreur(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 3),
    ));
  }

  // Afficher ou masquer le panneau d'historique
  void _toggleHistoriquePanel() {
    if (_animationController == null) return;

    setState(() {
      _historiqueVisible = !_historiqueVisible;
      if (_historiqueVisible) {
        _animationController!.forward();
      } else {
        _animationController!.reverse();
      }
    });
  }

  // Widget pour afficher l'historique des ajustements
  Widget _buildHistoriquePanel() {
    if (_animation == null) return Container();
    return AnimatedBuilder(
      animation: _animation!,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.8 * _animation!.value,
          child: Material(
            elevation: 8,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec bouton de fermeture
                  Row(
                    children: [
                      Icon(
                        Icons.history,
                        color: Colors.orange.shade700,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Historique des ajustements',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange.shade700,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _toggleHistoriquePanel,
                      ),
                    ],
                  ),
                  const Divider(height: 16),

                  // Nombre d'ajustements
                  if (_historiqueBon.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_historiqueBon.length} ajustement(s)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ),
                    ),

                  // Liste des ajustements
                  Expanded(
                    child: _isLoading || _isAjusting
                        ? const Center(child: CircularProgressIndicator())
                        : _historiqueBon.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 48,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Aucun ajustement trouvé',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Les ajustements effectués sur ce bon apparaîtront ici',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                itemCount: _historiqueBon.length,
                                separatorBuilder: (context, index) =>
                                    const Divider(),
                                itemBuilder: (context, index) {
                                  final ajustement = _historiqueBon[index];
                                  return _buildAjustementItem(
                                      context, ajustement);
                                },
                              ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Widget pour afficher un élément d'ajustement dans l'historique
  Widget _buildAjustementItem(
      BuildContext context, Map<String, dynamic> ajustement) {
    // Récupérer les informations de l'ajustement
    final bool isAugmentation = ajustement['typeAjustement'] == 'augmentation';
    final DateTime date = ajustement.containsKey('dateAjustement')
        ? (ajustement['dateAjustement'] as Timestamp).toDate()
        : DateTime.now();
    final String formattedDate = DateFormat('dd/MM/yyyy à HH:mm').format(date);
    final String nomProduit = ajustement['nomProduit'] ?? 'Produit inconnu';
    final String unite = ajustement['unite'] ?? '';

    // Pour l'affichage plus clair - quantités du stock global avant/après
    final num quantiteAvant = ajustement['quantiteAvant'] ?? 0;
    final num quantiteApres = ajustement['quantiteApres'] ?? 0;
    final num difference = ajustement['difference'] ?? 0;

    // Quantité du bon (pour référence)
    final num quantiteInitialeBon = ajustement['quantiteInitialeBon'] ?? 0;

    final String motif = ajustement['motif'] ?? 'Aucun motif fourni';

    return Card(
      elevation: 0,
      color: isAugmentation ? Colors.green.shade50 : Colors.red.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isAugmentation ? Colors.green.shade200 : Colors.red.shade200,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec date et type d'ajustement
            Row(
              children: [
                Icon(
                  isAugmentation ? Icons.add_circle : Icons.remove_circle,
                  color: isAugmentation ? Colors.green : Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  isAugmentation ? 'Ajout au stock' : 'Retrait du stock',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isAugmentation
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                  ),
                ),
                const Spacer(),
                Text(
                  formattedDate,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Nom du produit
            Text(
              nomProduit,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),

            // Afficher la quantité avant/après dans le stock global
            Row(
              children: [
                _buildInfoBadge('Stock avant', '$quantiteAvant $unite',
                    Colors.grey.shade200, Colors.grey.shade800),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward,
                  color: Colors.grey.shade500,
                  size: 18,
                ),
                const SizedBox(width: 8),
                _buildInfoBadge(
                    'Stock après',
                    '$quantiteApres $unite',
                    isAugmentation
                        ? Colors.green.shade200
                        : Colors.red.shade200,
                    isAugmentation
                        ? Colors.green.shade800
                        : Colors.red.shade800),
              ],
            ),

            const SizedBox(height: 10),

            // Quantité ajustée avec badge
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isAugmentation
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isAugmentation
                          ? Colors.green.shade300
                          : Colors.red.shade300,
                    ),
                  ),
                  child: Text(
                    '${isAugmentation ? "+" : "-"}${difference.abs()} $unite',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isAugmentation
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (quantiteInitialeBon > 0)
                  Text(
                    'Quantité dans le bon: $quantiteInitialeBon $unite',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 10),

            // Motif
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Motif:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    motif,
                    style: const TextStyle(
                      fontSize: 14,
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

  // Méthode utilitaire pour créer un badge d'information
  Widget _buildInfoBadge(
      String label, String value, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: textColor.withOpacity(0.7),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Formater la date pour l'affichage
    String dateFormatee = '';
    if (_bonSelectionne != null && _bonSelectionne!.dateLivraison != null) {
      try {
        if (_bonSelectionne!.dateLivraison is Timestamp) {
          final date = (_bonSelectionne!.dateLivraison as Timestamp).toDate();
          dateFormatee = DateFormat('dd/MM/yyyy').format(date);
        }
      } catch (e) {
        print('Erreur lors du formatage de la date: $e');
      }
    }

    return Scaffold(
      // Layout optimisé pour tablette
      body: SafeArea(
        child: Stack(
          children: [
            // Contenu principal
            Column(
              children: [
                // Barre d'en-tête
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.white,
                  child: Row(
                    children: [
                      // Titre
                      Text(
                        'Ajustement de stock',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.vert,
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Sélecteur de bon
                      Expanded(
                        child: SelecteurBonStock(
                          bons: _entreesStock,
                          selectedBon: _bonSelectionne,
                          onBonSelected: _selectionnerBon,
                          hint: 'Sélectionner un bon d\'entrée en stock',
                          prefixIconColor: AppColors.orange,
                          suffixIconColor: AppColors.vert,
                          borderRadius: BorderRadius.circular(12),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      ),

                      // Bouton d'historique
                      if (_bonSelectionne != null)
                        IconButton(
                          icon: const Icon(Icons.history),
                          color: AppColors.orange,
                          tooltip: 'Voir l\'historique des ajustements',
                          onPressed: _toggleHistoriquePanel,
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Contenu principal - Liste des produits
                Expanded(
                  child: _isLoading && _entreesStock.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : _bonSelectionne == null
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.assignment_outlined,
                                    size: 64,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Sélectionnez un bon pour voir ses produits',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.all(16),
                              child: ModelListeProduitAjustement(
                                produits: _produitsDuBon,
                                onAjusterTap: _afficherDialogueAjustement,
                                bonNumero: _bonSelectionne?.numBon,
                                fournisseur: _bonSelectionne?.fournisseur,
                                dateCreation: dateFormatee,
                                isLoading: _isLoading || _isAjusting,
                              ),
                            ),
                ),
              ],
            ),

            // Panneau d'historique coulissant (visible seulement quand demandé)
            if (_historiqueVisible) _buildHistoriquePanel(),
          ],
        ),
      ),
    );
  }
}
