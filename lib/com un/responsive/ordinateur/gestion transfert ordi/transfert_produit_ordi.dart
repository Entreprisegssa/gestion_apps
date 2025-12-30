import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/donnnes_magasin_pour_transfert.dart';
import 'package:gestion_apps/com%20un/firebasedata/services_transfert.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_produit_transfert_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/historique_transfert_ordi.dart';
import 'package:gestion_apps/variable/couleur.dart';

class TransfertProduitOrdi extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const TransfertProduitOrdi(
      {super.key, required this.userData, required this.magasinId});

  @override
  State<TransfertProduitOrdi> createState() => _TransfertProduitOrdiState();
}

class _TransfertProduitOrdiState extends State<TransfertProduitOrdi>
    with TickerProviderStateMixin {
  // Service pour les données de transfert
  final _donneesPourTransfert = DonneesPourTransfert();

  // Variables d'état
  late TabController _tabController;
  List<Magasin> _magasins = [];
  List<Magasin> _magasinsSelectionnes = [];
  List<ProduitCentreDeContole> _produitsMagasinCourant = [];
  bool _isAddMenuOpen = false;
  bool _isLoading = true;
  Magasin? _magasinCourant;

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageTransfers = false;
  bool _isGerant = false;

  // Map pour stocker les produits à transférer pour chaque magasin
  final Map<String, List<Map<String, dynamic>>> _produitsParMagasin = {};

  // ✅ NOUVELLES VARIABLES POUR TRANSFERT EN ATTENTE

  String _commentaireTransfert = ''; // Commentaire optionnel pour le transfert

  @override
  void initState() {
    super.initState();

    // Initialiser le TabController sans aucun onglet par défaut
    _tabController = TabController(
      length: 1, // Juste l'onglet d'ajout au départ
      vsync: this,
    );
    _verifierRole();
    // Charger les données sans bloquer l'interface
    _chargerDonnees().then((_) {
      // Mettre à jour l'interface une fois les données chargées
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();

    // Nettoyer tous les contrôleurs
    _nettoyerTousLesControleurs();

    super.dispose();
  }

  void _nettoyerTousLesControleurs() {
    _produitsParMagasin.forEach((magasinId, produits) {
      for (var produit in produits) {
        if (produit is Map &&
            produit['quantityController'] is TextEditingController) {
          produit['quantityController']?.dispose();
        }
        if (produit is Map &&
            produit['priceController'] is TextEditingController) {
          produit['priceController']?.dispose();
        }
        if (produit is Map &&
            produit['unitPriceController'] is TextEditingController) {
          produit['unitPriceController']?.dispose();
        }
      }
    });
    _produitsParMagasin.clear();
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
          'canManageTransfers': false,
          'isGerant': false,
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;

        _canManageTransfers = _roleFlags['canManageTransfers'] ?? false;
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

// Modifier la méthode d'ajout de produit
  void _ajouterProduitAuMagasin(String magasinId) {
    setState(() {
      if (!_produitsParMagasin.containsKey(magasinId)) {
        _produitsParMagasin[magasinId] = [];
      }

      // Créer les instances de TextEditingController
      final quantityController = TextEditingController(text: "1");
      final priceController = TextEditingController(text: "0");
      final unitPriceController = TextEditingController(text: "0");

      // Ajouter un nouveau produit avec des contrôleurs correctement initialisés
      _produitsParMagasin[magasinId]!.add({
        'produitId': null,
        'produitNom': null,
        'unite': 'Pièce',
        'quantityController': quantityController,
        'priceController': priceController,
        'unitPriceController': unitPriceController,
      });
    });
  }

  // Modifier la méthode de suppression de produit
  void _supprimerProduitDuMagasin(String magasinId, int index) {
    setState(() {
      // Libérer les contrôleurs
      final produit = _produitsParMagasin[magasinId]![index];
      if (produit is Map) {
        produit['quantityController']?.dispose();
        produit['priceController']?.dispose();
        produit['unitPriceController']?.dispose();
      }

      _produitsParMagasin[magasinId]!.removeAt(index);
    });
  }

// Mise à jour des données du produit
  void _updateProduitData(
      String magasinId, int index, ProduitCentreDeContole produit) {
    setState(() {
      var item = _produitsParMagasin[magasinId]![index];

      // Vérifier et initialiser les contrôleurs s'ils n'existent pas
      if (item['quantityController'] == null) {
        item['quantityController'] = TextEditingController(text: "1");
      }
      if (item['priceController'] == null) {
        item['priceController'] = TextEditingController(text: "0");
      }
      if (item['unitPriceController'] == null) {
        item['unitPriceController'] = TextEditingController(text: "0");
      }

      // Mettre à jour les données du produit
      item['produitId'] = produit.idProduit;
      item['produitNom'] = produit.nomProduit;
      item['unite'] = produit.unite;

      // Si les prix sont valides, les mettre à jour
      if (produit.prixAchat > 0) {
        item['priceController'].text = produit.prixAchat.toString();
      } else if ((item['priceController'].text ?? '').isEmpty) {
        item['priceController'].text = "0";
      }

      if (produit.prixVente > 0) {
        item['unitPriceController'].text = produit.prixVente.toString();
      } else if ((item['unitPriceController'].text ?? '').isEmpty) {
        item['unitPriceController'].text = "0";
      }

      // Si la quantité est vide, mettre une valeur par défaut
      if (item['quantityController'].text.isEmpty) {
        item['quantityController'].text = "1";
      }
    });
  }

  // Méthode pour vérifier si un produit est déjà dans le magasin
  bool _isProduitDejaAjoute(String magasinId, String produitId) {
    if (!_produitsParMagasin.containsKey(magasinId)) {
      return false;
    }

    return _produitsParMagasin[magasinId]!
        .any((item) => item['produitId'] == produitId);
  }

  // Méthode pour charger les données initiales
  // Méthode pour charger les données initiales
  Future<void> _chargerDonnees() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Récupérer les données de l'utilisateur depuis Firestore
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('Aucun utilisateur connecté');
      }

      // Récupérer les données utilisateur depuis la collection appsusers
      final userDoc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(currentUser.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception('Données utilisateur non trouvées');
      }

      final Map<String, dynamic> userData =
          userDoc.data() as Map<String, dynamic>;

      // S'assurer que l'ID utilisateur est inclus dans userData
      userData['id'] = currentUser.uid;

      // Récupérer le magasin courant
      final magasinCourant =
          await _donneesPourTransfert.getMagasinCourant(userData);

      // Récupérer les magasins disponibles pour le transfert
      final magasinsDisponibles = await _donneesPourTransfert
          .getMagasinsDisponiblesPourTransfert(userData);

      // Récupérer les produits du magasin courant
      final produitsMagasinCourant =
          await _donneesPourTransfert.getProduitsDuMagasinCourant(userData);

      // Vérifier que les produits ont bien leurs prix
      for (var produit in produitsMagasinCourant) {
        print(
            "Produit: ${produit.nomProduit}, Prix achat: ${produit.prixAchat}, Prix vente: ${produit.prixVente}");
      }

      // Mettre à jour l'état
      setState(() {
        _magasinCourant = magasinCourant;
        _magasins = magasinsDisponibles;
        _produitsMagasinCourant = produitsMagasinCourant;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      setState(() {
        _isLoading = false;
      });

      // Afficher un message d'erreur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de chargement des données: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _ajouterOnglet(Magasin magasin) {
    if (!_magasinsSelectionnes.contains(magasin)) {
      setState(() {
        _magasinsSelectionnes.add(magasin);

        // Initialiser la liste de produits pour ce magasin
        if (!_produitsParMagasin.containsKey(magasin.id)) {
          _produitsParMagasin[magasin.id] = [];
        }

        _tabController = TabController(
          length: _magasinsSelectionnes.length + 1,
          vsync: this,
        );
        // Se positionner sur le nouvel onglet
        _tabController.animateTo(_magasinsSelectionnes.length - 1);
        _isAddMenuOpen = false;
      });
    }
  }

  // Méthode pour vérifier si un magasin est déjà sélectionné
  bool _estDejaSelectionne(Magasin magasin) {
    return _magasinsSelectionnes.any((m) => m.id == magasin.id);
  }

  // Méthode pour afficher un message d'erreur
  void _afficherMessageErreur(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 2),
    ));
  }

  Future<void> _realiserTransfertsEnAttente() async {
    bool canAdd = _isAdmin || _canManageTransfers || _isGerant;
    if (!canAdd) {
      _afficherMessagePermission();
      return;
    }

    print("Début de la méthode _realiserTransfertsEnAttente");
    try {
      // Vérification préliminaire du magasin courant
      if (_magasinCourant == null) {
        _afficherMessageErreur(
            'Impossible de réaliser le transfert : magasin courant non défini');
        return;
      }

      print("Vérification des transferts valides...");
      // Vérifier qu'il y a des magasins avec des produits valides
      Map<String, List<Map<String, dynamic>>> transfertsValides = {};

      for (String magasinId in _produitsParMagasin.keys) {
        print("Traitement du magasin: $magasinId");
        List<Map<String, dynamic>> produits = _produitsParMagasin[magasinId]!;

        List<Map<String, dynamic>> produitsValides = [];
        for (var produit in produits) {
          print("Validation du produit: ${produit['produitNom']}");

          if (produit['produitId'] != null &&
              produit['produitNom'] != null &&
              produit['quantityController'] != null &&
              produit['priceController'] != null &&
              produit['unitPriceController'] != null) {
            double quantite =
                double.tryParse(produit['quantityController'].text) ?? 0;
            double prixAchat =
                double.tryParse(produit['priceController'].text) ?? 0;
            double prixVente =
                double.tryParse(produit['unitPriceController'].text) ?? 0;

            print(
                "Quantité: $quantite, Prix achat: $prixAchat, Prix vente: $prixVente");

            if (quantite > 0) {
              produitsValides.add({
                'produitId': produit['produitId'],
                'produitNom': produit['produitNom'],
                'quantite': quantite,
                'prixAchat': prixAchat,
                'prixVente': prixVente,
                'unite': produit['unite'],
                'totalAchat': quantite * prixAchat,
                // ✅ NOUVEAU : Ajout du commentaire
                'commentaireEmetteur': _commentaireTransfert.isNotEmpty
                    ? _commentaireTransfert
                    : null,
              });
            }
          } else {
            print("Produit invalide ou incomplet: $produit");
          }
        }

        if (produitsValides.isNotEmpty) {
          transfertsValides[magasinId] = produitsValides;
        }
      }

      if (transfertsValides.isEmpty) {
        _afficherMessageErreur('Aucun produit valide à transférer');
        return;
      }

      print("Demande de confirmation...");
      bool confirmation =
          await _demanderConfirmationAttente(); // ✅ NOUVELLE FONCTION DE CONFIRMATION
      if (!confirmation) {
        print("Transfert en attente annulé par l'utilisateur");
        return;
      }

      print("Récupération des données utilisateur...");
      final userData = await _recupererDonneesUtilisateur();
      print("Données utilisateur récupérées");

      print("Appel du service de transfert en attente...");
      final serviceTransfert = ServiceTransfert();

      print(
          "Données passées au service: magasinSourceId=${_magasinCourant!.id}, magasinSourceNom=${_magasinCourant!.nom}");
      print("Nombre de magasins destination: ${transfertsValides.keys.length}");

      // ✅ APPEL DE LA NOUVELLE MÉTHODE
      final resultat = await serviceTransfert.realiserTransfertEnAttente(
        magasinSourceId: _magasinCourant!.id,
        magasinSourceNom: _magasinCourant!.nom,
        transfertsParMagasin: transfertsValides,
        userData: userData,
      );

      print(
          "Résultat du service de transfert en attente reçu: ${resultat['success']}");

      if (resultat['success']) {
        _afficherRecapitulatifTransfertsAttente(
            resultat['resultats']); // ✅ NOUVEAU RÉCAPITULATIF
        _reinitialiserFormulaire();
        await _chargerDonnees();
      } else {
        _afficherMessageErreur(
            'Erreur lors de la mise en attente: ${resultat['message']}');
      }
    } catch (e, stack) {
      print('Erreur détaillée lors de la mise en attente des transferts: $e');
      print('Stack trace détaillée: $stack');
      _afficherMessageErreur('Une erreur est survenue: ${e.toString()}');
    }
  }

  Future<bool> _demanderConfirmationAttente() async {
    return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: Row(
              children: [
                Icon(Icons.pending_actions, color: Colors.orange),
                SizedBox(width: 10),
                Text('Confirmation - Transfert en attente'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Êtes-vous sûr de vouloir mettre ces transferts en attente ?'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 16, color: Colors.orange.shade700),
                          const SizedBox(width: 6),
                          Text(
                            'Information importante:',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.orange.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• Les stocks ne seront PAS modifiés maintenant\n'
                        '• Les magasins destinataires devront valider\n'
                        '• Ils pourront ajuster les quantités si nécessaire',
                        style: TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.white,
            elevation: 5,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: TextButton.styleFrom(foregroundColor: Colors.grey),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Mettre en attente'),
              ),
            ],
          ),
        ) ??
        false;
  }

  // Récupérer les données utilisateur
  Future<Map<String, dynamic>> _recupererDonneesUtilisateur() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('Aucun utilisateur connecté');
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('appsusers')
        .doc(currentUser.uid)
        .get();

    if (!userDoc.exists) {
      throw Exception('Données utilisateur non trouvées');
    }

    final Map<String, dynamic> userData =
        userDoc.data() as Map<String, dynamic>;
    userData['id'] = currentUser.uid;

    return userData;
  }

  // Réinitialiser le formulaire
  void _reinitialiserFormulaire() {
    setState(() {
      // Nettoyer tous les contrôleurs
      _nettoyerTousLesControleurs();

      _magasinsSelectionnes.clear();
      _tabController = TabController(
        length: 1, // Juste l'onglet d'ajout
        vsync: this,
      );
    });
  }

  void _afficherRecapitulatifTransfertsAttente(List<dynamic> resultats) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Récapitulatif",
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOutBack,
        );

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
                child: Dialog(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  insetPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: Container(
                    width: 650,
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.8,
                      maxWidth: MediaQuery.of(context).size.width * 0.95,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          spreadRadius: 2,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // En-tête avec icône orange pour "en attente"
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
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
                                      color: Colors.orange,
                                      borderRadius: BorderRadius.circular(50),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.orange.withOpacity(0.3),
                                          blurRadius: 12,
                                          spreadRadius: 2,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.pending_actions,
                                      color: Colors.white,
                                      size: 36,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        // Titre du récapitulatif
                        Padding(
                          padding: const EdgeInsets.only(
                              top: 20, left: 24, right: 24),
                          child: Text(
                            'Transferts mis en attente',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        // Message d'information
                        Padding(
                          padding: const EdgeInsets.only(
                              top: 8, left: 24, right: 24),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: Colors.orange.withOpacity(0.3)),
                            ),
                            child: Text(
                              'Les magasins destinataires recevront une notification et pourront valider ces transferts.',
                              style: TextStyle(
                                color: Colors.orange.shade700,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),

                        // Nombre total de transferts mis en attente
                        Padding(
                          padding: const EdgeInsets.only(
                              top: 12, left: 24, right: 24),
                          child: Text(
                            '${resultats.where((r) => r['success'] == true).length} transfert(s) mis en attente sur ${resultats.length}',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        // Liste des résultats (similaire à l'original mais avec couleurs orange)
                        Flexible(
                          child: Container(
                            margin: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ListView.separated(
                                shrinkWrap: true,
                                padding: const EdgeInsets.all(10),
                                itemCount: resultats.length,
                                separatorBuilder: (context, index) =>
                                    const Divider(height: 16),
                                itemBuilder: (context, index) {
                                  final resultat = resultats[index];
                                  final bool success =
                                      resultat['success'] ?? false;
                                  final double totalTransfert =
                                      (resultat['totalTransfert'] ?? 0)
                                          .toDouble();
                                  final int nombreProduits =
                                      resultat['nombreProduits'] ?? 0;
                                  final String status =
                                      resultat['status'] ?? '';

                                  return AnimatedContainer(
                                    duration: Duration(
                                        milliseconds: 200 + (index * 100)),
                                    curve: Curves.easeInOut,
                                    margin: EdgeInsets.only(
                                      left: animation.value * 5,
                                      right: animation.value * 5,
                                      top: animation.value * 3,
                                      bottom: animation.value * 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: success
                                          ? Colors.orange.shade50
                                          : Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: success
                                            ? Colors.orange.shade200
                                            : Colors.red.shade200,
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (success
                                                  ? Colors.orange
                                                  : Colors.red)
                                              .withOpacity(0.1),
                                          blurRadius: 4,
                                          spreadRadius: 0,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: success
                                                      ? Colors.orange
                                                          .withOpacity(0.2)
                                                      : Colors.red
                                                          .withOpacity(0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Icon(
                                                  success
                                                      ? Icons.pending_actions
                                                      : Icons.error,
                                                  color: success
                                                      ? Colors.orange.shade700
                                                      : Colors.red.shade700,
                                                  size: 26,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Magasin: ${resultat['magasinNom'] ?? resultat['magasinId'] ?? 'Non spécifié'}',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    if (success &&
                                                        status == 'pending')
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 8,
                                                                vertical: 4),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: Colors.orange,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(12),
                                                        ),
                                                        child: const Text(
                                                          'EN ATTENTE',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      resultat['message'] ?? '',
                                                      style: TextStyle(
                                                        color: Colors.grey[700],
                                                        fontStyle:
                                                            FontStyle.italic,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (success) ...[
                                            const Divider(
                                                height: 20, thickness: 1),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Row(
                                                  children: [
                                                    Icon(
                                                        Icons
                                                            .inventory_2_outlined,
                                                        size: 16,
                                                        color:
                                                            Colors.grey[700]),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      'Produits: $nombreProduits',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: Colors.grey[700],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                Row(
                                                  children: [
                                                    Icon(
                                                        Icons
                                                            .account_balance_wallet,
                                                        size: 16,
                                                        color:
                                                            Colors.grey[700]),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      '${totalTransfert.toStringAsFixed(2)} CFA',
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Colors.orange,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        // Bouton d'action
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'FERMER',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _magasinCourant != null
              ? 'Transfert depuis ${_magasinCourant!.nom}'
              : 'Transfert de produits',
          style: TextStyle(color: AppColors.blanc),
        ),
        backgroundColor: Colors.deepOrange,
      ),
      body: Column(
        children: [
          // Section d'onglets pour les magasins
          Container(
            color: Colors.grey[200],
            child: Column(
              children: [
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabs: [
                    ..._magasinsSelectionnes.map((magasin) => Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(magasin.nom),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    _magasinsSelectionnes.remove(magasin);
                                    _tabController = TabController(
                                      length: _magasinsSelectionnes.length + 1,
                                      vsync: this,
                                    );
                                  });
                                },
                                child: const Icon(Icons.close, size: 16),
                              ),
                            ],
                          ),
                        )),
                    // Onglet pour ajouter un nouveau magasin
                    Tab(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _isAddMenuOpen = !_isAddMenuOpen;
                          });
                        },
                        child: const Icon(Icons.add_circle),
                      ),
                    ),
                  ],
                  labelColor: Colors.deepOrange,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.grey,
                ),

                // Menu déroulant pour ajouter un magasin
                if (_isAddMenuOpen)
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sélectionner un magasin:',
                          style: TextStyle(color: Colors.black, fontSize: 20),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _magasins
                              .where((magasin) => !_estDejaSelectionne(magasin))
                              .map((magasin) => ElevatedButton(
                                    onPressed: () => _ajouterOnglet(magasin),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.grey,
                                      foregroundColor: Colors.deepOrangeAccent,
                                    ),
                                    child: Text(
                                      magasin.nom,
                                      style:
                                          const TextStyle(color: Colors.white),
                                    ),
                                  ))
                              .toList(),
                        ),
                        if (_magasins.every((m) => _estDejaSelectionne(m)))
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              'Tous les magasins ont déjà été ajoutés.',
                              style: TextStyle(fontStyle: FontStyle.italic),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Contenu principal - TabBarView et boutons
          Expanded(
            child: Column(
              children: [
                // TabBarView prend la majorité de l'espace
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      ..._magasinsSelectionnes
                          .map((magasin) => _buildTabContent(magasin)),
                      // Contenu vide pour l'onglet d'ajout
                      const Center(
                        child: Text(
                          'Ajoutez un magasin pour commencer un transfert',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),

                // Boutons en bas (toujours visibles)
                // Dans le build() method, remplacer la section Container des boutons par :
                Container(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // ✅ Champ commentaire compact mais stylé
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.orange.withOpacity(0.2),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Icône compacte
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.edit_note_rounded,
                                color: Colors.orange.shade600,
                                size: 20,
                              ),
                            ),

                            const SizedBox(width: 12),

                            // Champ de texte expansible
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Message pour les destinataires (optionnel)',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    maxLines: 2,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[800],
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Ex: Produits fragiles, contrôler la qualité...',
                                      hintStyle: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 13,
                                      ),
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      isDense: true,
                                    ),
                                    onChanged: (value) {
                                      _commentaireTransfert = value;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Boutons d'action
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // // Bouton historique
                          // ElevatedButton.icon(
                          //   onPressed: () {
                          //     Navigator.push(
                          //       context,
                          //       MaterialPageRoute(
                          //         builder: (context) =>
                          //             const HistoriqueTransfertsOrdi(),
                          //       ),
                          //     );
                          //   },
                          //   style: ElevatedButton.styleFrom(
                          //     backgroundColor: Colors.deepOrange,
                          //     foregroundColor: Colors.white,
                          //     padding: const EdgeInsets.symmetric(
                          //         horizontal: 20, vertical: 12),
                          //     shape: RoundedRectangleBorder(
                          //       borderRadius: BorderRadius.circular(10),
                          //     ),
                          //     elevation: 2,
                          //   ),
                          //   icon: const Icon(Icons.history_rounded, size: 18),
                          //   label: const Text(
                          //     'HISTORIQUE',
                          //     style: TextStyle(
                          //       fontWeight: FontWeight.w600,
                          //       fontSize: 13,
                          //     ),
                          //   ),
                          // ),

                          // const SizedBox(width: 12),

                          // Bouton principal
                          SafeActionButtons.custom(
                            text: 'TRANSFERER',
                            onPressed: _magasinsSelectionnes.isEmpty
                                ? () async {}
                                : _realiserTransfertsEnAttente,
                            color: Colors.orange,
                            processingText: 'Envoi en cours...',
                            icon: Icons.send_and_archive_rounded,
                            height: 35, // Hauteur réduite
                            width: 150, // Largeur réduite
                            borderRadius: 10,
                            onError: (error) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content:
                                      Text('Erreur lors de l\'envoi: $error'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            },
                            onSuccess: () {
                              // Actions de succès gérées dans la fonction
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent(Magasin magasin) {
    // Récupérer la liste des produits pour ce magasin

    final produitsDuMagasin = _produitsParMagasin[magasin.id] ?? [];

    // Récupérer la liste des noms de produits du magasin courant
    final nomsProduits =
        _produitsMagasinCourant.map((p) => p.nomProduit).toList();
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bouton "Ajouter un produit"
          ElevatedButton.icon(
            onPressed: () => _ajouterProduitAuMagasin(magasin.id),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Ajouter un produit',
                style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // En-tête des colonnes si des produits sont présents
          if (produitsDuMagasin.isNotEmpty)
            Container(
              height: 40,
              color: Colors.grey.shade200,
              child: Row(
                children: [
                  const SizedBox(width: 40), // Espace pour le bouton supprimer
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      child: const Text(
                        'Produit',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      child: const Text(
                        'Quantité',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  // Expanded(
                  //   flex: 2,
                  //   child: Container(
                  //     padding: const EdgeInsets.symmetric(horizontal: 4),
                  //     alignment: Alignment.center,
                  //     child: const Text(
                  //       'Prix d\'achat',
                  //       style: TextStyle(fontWeight: FontWeight.bold),
                  //     ),
                  //   ),
                  // ),
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      child: const Text(
                        'Prix de vente',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Liste des produits
          Expanded(
            child: produitsDuMagasin.isEmpty
                ? Center(
                    child: Text(
                      "Ajoutez des produits à transférer vers ${magasin.nom}",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: produitsDuMagasin.length,
                    itemBuilder: (context, index) {
                      final produit = produitsDuMagasin[index];

                      return ModelProduitTransfertOrdi(
                        selectedProduct: produit['produitNom'],
                        availableProducts: nomsProduits,
                        onProductSelected: (value) {
                          // Vérifier si le produit est déjà ajouté dans ce magasin
                          if (value != null &&
                              _isProduitDejaAjoute(magasin.id, value)) {
                            if (produit['produitNom'] != value) {
                              _afficherMessageErreur(
                                  'Le produit "$value" a déjà été ajouté');
                              return;
                            }
                          }

                          // Trouver le produit complet si un produit est sélectionné
                          if (value != null) {
                            final produitComplet =
                                _produitsMagasinCourant.firstWhere(
                              (p) => p.nomProduit == value,
                              orElse: () => _produitsMagasinCourant.first,
                            );

                            _updateProduitData(
                                magasin.id, index, produitComplet);
                          } else {
                            setState(() {
                              produit['produitId'] = null;
                              produit['produitNom'] = null;
                              produit['unite'] = 'Pièce';
                              produit['priceController'].text = '';
                              produit['unitPriceController'].text = '';
                            });
                          }
                        },
                        quantityController: produit['quantityController'],
                        priceController: produit['priceController'],
                        unitPriceController: produit['unitPriceController'],
                        unite: produit['unite'],
                        currency: 'CFA',
                        isPriceReadOnly: true,
                        onDelete: () =>
                            _supprimerProduitDuMagasin(magasin.id, index),
                        onChanged: () {
                          setState(() {});
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
