import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gestion_apps/auth.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_fournisseurs.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_selecteur_date.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class AjouterPrixTablet extends StatefulWidget {
  final Function(Map<String, dynamic>) onPriceAdded;
  final VoidCallback onClose;

  final bool
      isPrixVente; // Paramètre pour déterminer le type de prix (vente ou achat)
  final String?
      produitInitial; // Paramètre optionnel pour pré-sélectionner un produit

  const AjouterPrixTablet({
    Key? key,
    required this.onPriceAdded,
    required this.onClose,
    this.isPrixVente = true, // Par défaut, c'est un prix de vente
    this.produitInitial,
  }) : super(key: key);

  @override
  State<AjouterPrixTablet> createState() => _AjouterPrixTabletState();
}

class _AjouterPrixTabletState extends State<AjouterPrixTablet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Contrôleurs pour les champs du formulaire
  final TextEditingController _prixController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final NotificationService notificationService = NotificationService();
  // Variables d'état pour le formulaire
  String? _selectedProduit;
  // String? _selectedFournisseur;
  // String? _selectedFournisseurId;
  DateTime? _dateEntreeVigueur;
  // List<Fournisseur> _fournisseurs =
  //     []; // Liste des fournisseurs (pour les prix d'achat)
  // bool _chargementFournisseurs = false;
  bool _chargementProduits = false;
  String _utilisateurId = "";
  String _utilisateurNom = "";

  // Nouveaux états pour les produits depuis Firebase
  List<Map<String, dynamic>> _produits = [];

  // Instances de la classe de données
   final _donnesProduit = DonneesProduitEcranDeGestionEtCategoriproduit();
   final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final AuthService _authService = AuthService();
  final FournisseurService _fournisseurService =
      FournisseurService(); // Nouveau service

  @override
  void initState() {
    super.initState();

    // Configuration de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    // Démarrer l'animation
    _animationController.forward();

    // Initialiser la date d'entrée en vigueur à aujourd'hui
    _dateEntreeVigueur = DateTime.now();

    // Nouveau: Charger les produits depuis Firebase
    _chargerProduits();

    // Initialiser le produit sélectionné si fourni
    if (widget.produitInitial != null) {
      _selectedProduit = widget.produitInitial;
    }

    // // Charger la liste des fournisseurs si c'est un prix d'achat
    // if (!widget.isPrixVente) {
    //   _chargerFournisseurs();
    // }

    // Récupérer les informations de l'utilisateur actuel
    _obtenirUtilisateurActuel();
  }

  // Nouvelle méthode pour charger les produits depuis Firebase
  Future<void> _chargerProduits() async {
    if (_chargementProduits) return;

    setState(() {
      _chargementProduits = true;
    });

    try {
      // Récupérer tous les documents de la collection 'produits'
      final QuerySnapshot querySnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'produits',
      );

      List<Map<String, dynamic>> produits = [];

      // Convertir chaque document en Map avec l'ID et le nom du produit
      for (final doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        produits.add({
          'id': doc.id,
          'nomProduit': data['nomProduit'] ?? 'Produit sans nom',
        });
      }

      // Trier par nom de produit
      produits.sort((a, b) => a['nomProduit'].compareTo(b['nomProduit']));

      setState(() {
        _produits = produits;
        _chargementProduits = false;
      });
    } catch (e) {
      print("Erreur lors du chargement des produits: $e");
      setState(() {
        _chargementProduits = false;
      });

      // Afficher un message d'erreur à l'utilisateur
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Erreur lors du chargement des produits"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Méthode pour récupérer l'utilisateur actuel
  Future<void> _obtenirUtilisateurActuel() async {
    try {
      // Récupérer l'ID de l'utilisateur connecté
      String? userId = _authService.getCurrentUserId();

      if (userId != null && userId.isNotEmpty) {
        // Récupérer le document de l'utilisateur depuis Firestore
        DocumentSnapshot userDoc = await _firebaseHelper.getDocument(
            collectionPath: 'appsusers', documentId: userId);

        if (userDoc.exists) {
          Map<String, dynamic> userData =
              userDoc.data() as Map<String, dynamic>;

          setState(() {
            _utilisateurId = userId;
            _utilisateurNom = userData['nom'] ?? "Utilisateur";
          });
        }
      }
    } catch (e) {
      print("Erreur lors de la récupération de l'utilisateur actuel: $e");
      // Utiliser des valeurs par défaut en cas d'erreur
      _utilisateurId = "inconnu";
      _utilisateurNom = "Utilisateur inconnu";
    }
  }

 
  @override
  void dispose() {
    _animationController.dispose();
    _prixController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      // Appeler le callback de fermeture pour enlever l'overlay
      widget.onClose();
    });
  }

  // Formater les entrées numériques
  String _formatNumber(String value) {
    if (value.isEmpty) return '';

    // Supprimer tout sauf les chiffres
    value = value.replaceAll(RegExp(r'[^\d]'), '');

    // Convertir en nombre
    int? number = int.tryParse(value);
    if (number == null) return '';

    // Formater avec les séparateurs de milliers
    return NumberFormat('#,###').format(number).replaceAll(',', ' ');
  }

// Sauvegarder les nouveaux prix
  void _savePrix() async {
    // Valider le formulaire
    if (!_validerFormulaire()) return;

    // Récupérer les valeurs nettoyées
    final double prix = double.parse(_prixController.text.replaceAll(' ', ''));
    final String note = _noteController.text.trim();

    // Récupérer l'ID du produit sélectionné
    String produitId = '';
    String produitNom = '';

    for (var produit in _produits) {
      if (produit['nomProduit'] == _selectedProduit) {
        produitId = produit['id'];
        produitNom = produit['nomProduit'];
        break;
      }
    }

    if (produitId.isEmpty) {
      _afficherErreur('Produit non trouvé dans la base de données');
      return;
    }

    try {
      if (widget.isPrixVente) {
        // Créer l'objet de prix de vente
        final prixVenteProduit = PrixDeVenteProduit(
          prixVente: prix,
          dateCreation: Timestamp.fromDate(DateTime.now()),
          creePar: _utilisateurNom,
          creerParId: _utilisateurId,
          note: note,
          dateEntreEnVigueur: Timestamp.fromDate(_dateEntreeVigueur!),
        );

        // Créer l'objet de données à retourner pour le prix de vente
        final Map<String, dynamic> priceData = {
          'produitId': produitId,
          'produit': produitNom,
          'prixVente': prix,
          'dateEntreeVigueur': _dateEntreeVigueur,
          'note': note,
          'creePar': _utilisateurNom,
          'creerParId': _utilisateurId,
          'prixVenteProduit': prixVenteProduit,
          'type': 'vente',
        };

        // UNIQUEMENT L'OPÉRATION PRINCIPALE - CRITIQUE
        await _firebaseHelper.addDocument(
          collectionPath: 'produits/$produitId/prixVente',
          data: {
            'prixVente': prix,
            'dateCreation': Timestamp.fromDate(DateTime.now()),
            'creePar': _utilisateurNom,
            'creerParId': _utilisateurId,
            'note': note,
            'dateEntreeVigueur': Timestamp.fromDate(_dateEntreeVigueur!),
          },
        );

        // Mettre à jour la base de données locale pour la cohérence
        _donnesProduit.ajouterPrixVente(produitNom, prixVenteProduit);

        // Appeler le callback pour ajouter le prix
        widget.onPriceAdded(priceData);

        // Afficher confirmation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Prix de vente ajouté pour $_selectedProduit'),
            backgroundColor: AppColors.vert,
          ),
        );

        // Fermer le panneau immédiatement
        _closePanel();

        // Lancer les opérations secondaires en arrière-plan
        _startBackgroundOperations(produitId, produitNom, prix, note, true);
      } else {
        // Créer l'objet de prix d'achat
        final prixAchatProduit = PrixDeAchatProduit(
          prixAchat: prix,
          dateCreation: Timestamp.fromDate(_dateEntreeVigueur!),
          creePar: _utilisateurNom,
          creerParId: _utilisateurId,
          note: note,
        );

        // Créer l'objet de données à retourner pour le prix d'achat
        final Map<String, dynamic> priceData = {
          'produitId': produitId,
          'produit': produitNom,
          'prixAchat': prix,
          'dateEntreeVigueur': _dateEntreeVigueur,
          'note': note,
          'creePar': _utilisateurNom,
          'creerParId': _utilisateurId,
          'prixAchatProduit': prixAchatProduit,
          'type': 'achat',
        };

        // UNIQUEMENT L'OPÉRATION PRINCIPALE - CRITIQUE
        await _firebaseHelper.addDocument(
          collectionPath: 'produits/$produitId/prixAchat',
          data: {
            'prixAchat': prix,
            'dateCreation': Timestamp.fromDate(_dateEntreeVigueur!),
            'creePar': _utilisateurNom,
            'creerParId': _utilisateurId,
            'note': note,
          },
        );

        // Mettre à jour la base de données locale pour la cohérence
        _donnesProduit.ajouterPrixAchat(produitNom, prixAchatProduit);

        // Appeler le callback pour ajouter le prix
        widget.onPriceAdded(priceData);

        // Afficher confirmation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Prix d\'achat ajouté pour $_selectedProduit'),
            backgroundColor: AppColors.vert,
          ),
        );

        // Fermer le panneau immédiatement
        _closePanel();

        // Lancer les opérations secondaires en arrière-plan
        _startBackgroundOperations(produitId, produitNom, prix, note, false);
      }
    } catch (e) {
      print("Erreur lors de l'enregistrement du prix: $e");
      _afficherErreur('Erreur lors de l\'enregistrement du prix: $e');
    }
  }

// Méthode pour démarrer les opérations en arrière-plan
  void _startBackgroundOperations(String produitId, String produitNom,
      double prix, String note, bool isPrixVente) {
    // Exécuter ces opérations en arrière-plan sans bloquer l'interface utilisateur
    if (isPrixVente) {
      // Mettre à jour les prix de vente dans tous les magasins (en arrière-plan)
      _updatePrixVenteInMagasins(produitId, prix).then((_) {
        print('Mise à jour des prix de vente dans les magasins terminée');
      }).catchError((e) {
        print('Erreur lors de la mise à jour des prix dans les magasins: $e');
      });

      // Créer des notifications (en arrière-plan)
      _createPriceNotifications(
        type: 'vente',
        productId: produitId,
        productName: produitNom,
        price: prix,
        oldPrice: null,
        note: note,
        fournisseurName: null,
        fournisseurId: null,
      ).then((_) {
        print('Notifications pour les prix de vente créées avec succès');
      }).catchError((e) {
        print('Erreur lors de la création des notifications: $e');
      });
    } else {
      // Mettre à jour les prix d'achat dans tous les magasins (en arrière-plan)
      _updatePrixAchatInMagasins(produitId, prix).then((_) {
        print('Mise à jour des prix d\'achat dans les magasins terminée');
      }).catchError((e) {
        print('Erreur lors de la mise à jour des prix dans les magasins: $e');
      });

      // Créer des notifications (en arrière-plan)
      _createPriceNotifications(
        type: 'achat',
        productId: produitId,
        productName: produitNom,
        price: prix,
        oldPrice: null,
        note: note,
        fournisseurName: null,
        fournisseurId: null,
      ).then((_) {
        print('Notifications pour les prix d\'achat créées avec succès');
      }).catchError((e) {
        print('Erreur lors de la création des notifications: $e');
      });
    }
  }

// NOUVELLE MÉTHODE: Créer des notifications pour les prix
  Future<void> _createPriceNotifications({
    required String type, // 'vente' ou 'achat'
    required String productId,
    required String productName,
    required double price,
    double? oldPrice,
    required String note,
    String? fournisseurName,
    String? fournisseurId,
  }) async {
    try {
      // Récupérer tous les magasins
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      // Créer des notifications pour chaque magasin
      for (final magasinDoc in magasinsSnapshot.docs) {
        final String magasinId = magasinDoc.id;
        final magasinData = magasinDoc.data() as Map<String, dynamic>;
        final String magasinNom = magasinData['nom'] ?? 'Magasin';

        // Vérifier si le produit existe dans ce magasin
        final DocumentSnapshot produitMagasinDoc = await FirebaseFirestore
            .instance
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(productId)
            .get();

        if (produitMagasinDoc.exists) {
          // Créer une notification spécifique pour ce magasin
          String action = oldPrice == null ? 'create_price' : 'update_price';

          // Préparer les données supplémentaires
          Map<String, dynamic> additionalData = {
            'productId': productId,
            'productName': productName,
            'newPrice': price,
            'priceType': type,
            'dateEntreeVigueur': _dateEntreeVigueur?.toIso8601String(),
            'createdBy': _utilisateurNom,
            'createdById': _utilisateurId,
            'note': note,
          };

          if (oldPrice != null) {
            additionalData['oldPrice'] = oldPrice;
          }

          if (type == 'achat' && fournisseurName != null) {
            additionalData['fournisseurName'] = fournisseurName;
            additionalData['fournisseurId'] = fournisseurId;
          }

          // Créer la notification pour le produit
          await notificationService.createPriceAdjustmentNotification(
            storeId: magasinId,
            storeName: magasinNom,
            productName: productName,
            oldPrice: oldPrice ?? 0.0,
            newPrice: price,
            userId: _utilisateurId,
            userName: _utilisateurNom,
            productId: productId,
          );
        }
      }

      // Créer une notification système globale
      String globalMessage = '';
      if (type == 'vente') {
        globalMessage =
            'Nouveau prix de vente ajouté pour "$productName": ${_formatNumberWithSpaces(price)} F';
      } else {
        globalMessage =
            'Nouveau prix d\'achat ajouté pour "$productName": ${_formatNumberWithSpaces(price)} F';
        if (fournisseurName != null) {
          globalMessage += ' (Fournisseur: $fournisseurName)';
        }
      }

      await notificationService.createSystemNotification(
        title: oldPrice == null ? 'Nouveau prix ajouté' : 'Prix modifié',
        body: globalMessage,
        type: type == 'vente' ? 'price_sale_update' : 'price_purchase_update',
        additionalData: {
          'productId': productId,
          'productName': productName,
          'priceType': type,
          'newPrice': price,
          'oldPrice': oldPrice,
          'numberOfStores': magasinsSnapshot.docs.length,
          'dateEntreeVigueur': _dateEntreeVigueur?.toIso8601String(),
          'createdBy': _utilisateurNom,
          'createdById': _utilisateurId,
          'note': note,
          if (type == 'achat' && fournisseurName != null) ...{
            'fournisseurName': fournisseurName,
            'fournisseurId': fournisseurId,
          },
        },
      );

      print('Notifications créées avec succès pour tous les magasins');
    } catch (e) {
      print('Erreur lors de la création des notifications: $e');
      // Ne pas interrompre le processus principal
    }
  }

// MÉTHODE UTILITAIRE: Formater les nombres avec des espaces
  String _formatNumberWithSpaces(double number) {
    final formatter = NumberFormat('#,###', 'fr_FR');
    return formatter.format(number).replaceAll(',', ' ');
  }

// Mettre à jour le prix de vente dans tous les magasins
  Future<void> _updatePrixVenteInMagasins(
      String produitId, double nouveauPrix) async {
    try {
      // Récupérer tous les magasins
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      // Pour chaque magasin, vérifier si le produit existe et mettre à jour
      for (final magasinDoc in magasinsSnapshot.docs) {
        final String magasinId = magasinDoc.id;

        // Référence au document du produit dans ce magasin
        final DocumentReference produitMagasinRef = FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId);

        // Vérifier si le produit existe dans ce magasin
        final produitMagasinDoc = await produitMagasinRef.get();

        if (produitMagasinDoc.exists) {
          // Le produit existe, récupérer les données actuelles
          final data = produitMagasinDoc.data() as Map<String, dynamic>;

          // Récupérer la liste actuelle des prix de vente ou initialiser une liste vide
          List<Map<String, dynamic>> prixVente = [];
          if (data.containsKey('prixVente')) {
            final listeFirestore = data['prixVente'] as List<dynamic>;
            prixVente = listeFirestore
                .map((item) => Map<String, dynamic>.from(item as Map))
                .toList();

            // Désactiver tous les prix existants
            for (var prix in prixVente) {
              prix['isActif'] = false;
            }
          }

          // Ajouter le nouveau prix
          prixVente.add({
            'prixVente': nouveauPrix,
            'dateCreation': Timestamp.fromDate(DateTime.now()),
            'creePar': _utilisateurNom,
            'creerParId': _utilisateurId,
            'note': _noteController.text.trim(),
            'dateEntreeVigueur': Timestamp.fromDate(_dateEntreeVigueur!),
            'isActif': true,
          });

          // Mettre à jour le document
          await produitMagasinRef.update({'prixVente': prixVente});
        }
        // Si le produit n'existe pas dans ce magasin, on ne fait rien
      }

      print('Prix de vente mis à jour dans tous les magasins');
    } catch (e) {
      print('Erreur lors de la mise à jour des prix dans les magasins: $e');
      // Ne pas interrompre le processus principal
    }
  }

// Mettre à jour le prix d'achat dans tous les magasins
  Future<void> _updatePrixAchatInMagasins(
      String produitId, double nouveauPrix) async {
    try {
      // Récupérer tous les magasins
      final QuerySnapshot magasinsSnapshot =
          await FirebaseFirestore.instance.collection('magasins').get();

      // Pour chaque magasin, vérifier si le produit existe et mettre à jour
      for (final magasinDoc in magasinsSnapshot.docs) {
        final String magasinId = magasinDoc.id;

        // Référence au document du produit dans ce magasin
        final DocumentReference produitMagasinRef = FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .collection('produits')
            .doc(produitId);

        // Vérifier si le produit existe dans ce magasin
        final produitMagasinDoc = await produitMagasinRef.get();

        if (produitMagasinDoc.exists) {
          // Le produit existe, récupérer les données actuelles
          final data = produitMagasinDoc.data() as Map<String, dynamic>;

          // Récupérer la liste actuelle des prix d'achat ou initialiser une liste vide
          List<Map<String, dynamic>> prixAchat = [];
          if (data.containsKey('prixAchat')) {
            final listeFirestore = data['prixAchat'] as List<dynamic>;
            prixAchat = listeFirestore
                .map((item) => Map<String, dynamic>.from(item as Map))
                .toList();
          }

          // Ajouter le nouveau prix
          prixAchat.add({
            'prixAchat': nouveauPrix,
            'dateCreation': Timestamp.fromDate(_dateEntreeVigueur!),
            'creePar': _utilisateurNom,
            'creerParId': _utilisateurId,
            'note': _noteController.text.trim(),
            // 'fournisseurId': _selectedFournisseurId,
            // 'fournisseurNom': _selectedFournisseur,
          });

          // Mettre à jour le document
          await produitMagasinRef.update({'prixAchat': prixAchat});
        }
        // Si le produit n'existe pas dans ce magasin, on ne fait rien
      }

      print('Prix d\'achat mis à jour dans tous les magasins');
    } catch (e) {
      print('Erreur lors de la mise à jour des prix dans les magasins: $e');
      // Ne pas interrompre le processus principal
    }
  }

  // Valider le formulaire
  bool _validerFormulaire() {
    if (_selectedProduit == null) {
      _afficherErreur('Veuillez sélectionner un produit');
      return false;
    }

    if (_prixController.text.isEmpty) {
      _afficherErreur('Le prix est requis');
      return false;
    }

    if (_dateEntreeVigueur == null) {
      _afficherErreur('La date d\'entrée en vigueur est requise');
      return false;
    }

    // Validation spécifique pour les prix d'achat
    // if (!widget.isPrixVente &&
    //     (_selectedFournisseur == null ||
    //         _selectedFournisseurId == null ||
    //         _selectedFournisseurId!.isEmpty)) {
    //   _afficherErreur('Veuillez sélectionner un fournisseur');
    //   return false;
    // }

    return true;
  }

  // Afficher un message d'erreur
  void _afficherErreur(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Préparer la liste des noms de produits depuis Firebase
    final List<String> produitsNames =
        _produits.map((produit) => produit['nomProduit'] as String).toList();

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width *
              0.9, // Largeur du panneau (50% de l'écran)
          child: Transform.translate(
            offset: Offset(
                MediaQuery.of(context).size.width * 0.5 * _animation.value, 0),
            child: Material(
              elevation: 16,
              child: Container(
                color: Colors.white,
                child: child,
              ),
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.gris.withOpacity(0.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec titre et bouton de fermeture
            Container(
              color: widget.isPrixVente
                  ? AppColors.vert.withOpacity(0.8)
                  : Colors.deepOrange.withOpacity(0.8),
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Ajouter un prix ${widget.isPrixVente ? "de vente" : "d\'achat"}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: _closePanel,
                  ),
                ],
              ),
            ),

            // Contenu du formulaire avec les champs intégrés
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Titre de la section produit
                    const Text(
                      'Sélectionner un produit',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sélection du produit avec recherche
                    _chargementProduits
                        ? Container(
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                              color: Colors.white,
                            ),
                            child: const Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: AppColors.vert),
                              ),
                            ),
                          )
                        : ChampsSelectionAvecRecherche(
                            availableOptions: produitsNames,
                            selectedOption: _selectedProduit,
                            onOptionSelected: (value) {
                              setState(() {
                                _selectedProduit = value;
                              });
                            },
                            hint: 'Sélectionner un produit',
                            searchHint: 'Rechercher un produit...',
                            dialogTitle: 'Sélectionner un produit',
                            prefixIcon: Icons.inventory_2,
                            showSuffixIcon: true,
                          ),

                    const SizedBox(height: 24),

                  

                    // Titre de la section des prix
                    Text(
                      widget.isPrixVente ? 'Prix de vente' : 'Prix d\'achat',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Champ de prix (vente ou achat)
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 1,
                        ),
                        color: Colors.white,
                      ),
                      child: TextFormField(
                        controller: _prixController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (value) {
                          final formattedValue = _formatNumber(value);
                          if (formattedValue != value) {
                            _prixController.value = TextEditingValue(
                              text: formattedValue,
                              selection: TextSelection.collapsed(
                                  offset: formattedValue.length),
                            );
                          }
                        },
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          prefixIcon: Icon(
                            widget.isPrixVente
                                ? Icons.point_of_sale_outlined
                                : Icons.shopping_cart_outlined,
                            color: Colors.grey,
                            size: 20,
                          ),
                          suffixText: 'F',
                          suffixStyle: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.bold,
                          ),
                          hintText: '0',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Date d'entrée en vigueur
                    const Text(
                      'Date d\'entrée en vigueur',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sélecteur de date
                    Row(
                      children: [
                        Expanded(
                          child: ModelSelecteurDateSimple(
                            selectedDate: _dateEntreeVigueur,
                            onDateSelected: (date) {
                              setState(() {
                                _dateEntreeVigueur = date;
                              });
                            },
                            hintText: 'Sélectionner une date',
                            height: 48,
                            borderRadius: 8,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Champ de note
                    const Text(
                      'Note (optionnel)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Champ de texte pour la note
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.grey.shade300,
                          width: 1,
                        ),
                        color: Colors.white,
                      ),
                      child: TextFormField(
                        controller: _noteController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          prefixIcon: const Padding(
                            padding: EdgeInsets.only(bottom: 40),
                            child: Icon(
                              Icons.note_outlined,
                              color: Colors.grey,
                              size: 20,
                            ),
                          ),
                          hintText: 'Ajouter une note concernant ce prix...',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Boutons d'action en bas
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    spreadRadius: 1,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _closePanel,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppColors.gris),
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
                  Expanded(
                    // Utilisation du SafeActionButton pour le bouton de modification
                    child: SafeActionButtons.custom(
                      text: widget.isPrixVente
                          ? 'AJOUTER LE PRIX DE VENTE'
                          : 'AJOUTER LE PRIX D\'ACHAT',
                      onPressed: () async => _savePrix(),
                      color: widget.isPrixVente
                          ? AppColors.vert
                          : Colors.deepOrange,
                      processingText: 'Enregistrement...',
                      icon: Icons.save,
                      height: 36,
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
            ),
          ],
        ),
      ),
    );
  }
}
