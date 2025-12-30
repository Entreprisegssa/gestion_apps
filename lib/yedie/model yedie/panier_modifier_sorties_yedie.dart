import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:gestion_apps/yedie/model%20yedie/model_produit_panier_yedie.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_produit_sortie_stock.dart';
import 'package:intl/intl.dart';

class PanierModifierSortiesYedie extends StatefulWidget {
  final SortieStockYedie sortie;
  final Function(SortieStockYedie) onSortieModified;
  final VoidCallback onClose;
  final double? width;
  final Map<String, dynamic> userData;
  final String entrepriseId;

  const PanierModifierSortiesYedie({
    Key? key,
    required this.sortie,
    required this.onSortieModified,
    required this.onClose,
    this.width,
    required this.userData,
    required this.entrepriseId,
  }) : super(key: key);

  @override
  State<PanierModifierSortiesYedie> createState() =>
      _PanierModifierSortiesYedieState();
}

class _PanierModifierSortiesYedieState extends State<PanierModifierSortiesYedie>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  late List<Map<String, dynamic>> _produitsModifies;
  late num _quantiteTotale;
  bool _hasErrors = false;
  List<String> _errorMessages = [];

  // Variables pour validation en temps réel
  bool _hasRealTimeErrors = false;
  List<String> _realTimeErrorMessages = [];
  bool _isValidating = false;

  // Contrôleur pour le motif de modification uniquement
  final TextEditingController _motifModificationController =
      TextEditingController();

  // Instance du service avec validation
  final ServiceSortieProduitsYedie _serviceSortie =
      ServiceSortieProduitsYedie();
  late BuildContext _safeContext;

  // État de chargement
  bool _isLoading = false;
  String _errorMessage = '';

  // Variables pour l'ajout de nouveaux produits
  bool _isAddProductDialogVisible = false;
  List<StockProduitYedie> _produitsDisponibles = [];
  bool _isLoadingProduits = false;

  // 🆕 AJOUTÉ: Variables de l'utilisateur (comme PanierModifierVentes)
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _safeContext = context;
  }

  // 🆕 AJOUTÉ: Vérification sécurisée du contexte
  bool get _isContextSafe {
    try {
      return mounted && context.mounted && _safeContext.mounted;
    } catch (e) {
      print('⚠️ Contexte non sûr: $e');
      return false;
    }
  }

  // 🔍 AJOUT: Méthode de debug pour analyser les données

  @override
  void initState() {
    super.initState();

    try {
      // Configuration de l'animation
      _animationController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      );

      _animation = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(
          parent: _animationController, curve: Curves.easeInOut));

      // Démarrer l'animation
      _animationController.forward();

      // 🔧 CORRECTION: Initialiser les données de manière sécurisée
      _initializeDataSafely();

      // Charger les produits disponibles pour le magasin spécifique
      _chargerProduitsDisponibles();
    } catch (e) {
      print('❌ Erreur initState: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erreur lors de l\'initialisation: ${e.toString()}';
        });
      }
    }
  }

// 🔍 AJOUT: Méthode de debug pour analyser les données
  void _debugProduitsModifies() {
    print('🔍 DEBUG: Analyse des produits modifiés');
    print('📊 Nombre total: ${_produitsModifies.length}');

    for (int i = 0; i < _produitsModifies.length; i++) {
      final produit = _produitsModifies[i];
      print('🔍 Produit $i:');
      print(
          '  - idProduit: ${produit['idProduit']} (${produit['idProduit']?.runtimeType})');
      print(
          '  - nomProduit: ${produit['nomProduit']} (${produit['nomProduit']?.runtimeType})');
      print(
          '  - quantite: ${produit['quantite']} (${produit['quantite']?.runtimeType})');
      print(
          '  - unite: ${produit['unite']} (${produit['unite']?.runtimeType})');
      print(
          '  - quantiteAvant: ${produit['quantiteAvant']} (${produit['quantiteAvant']?.runtimeType})');
      print(
          '  - quantiteApres: ${produit['quantiteApres']} (${produit['quantiteApres']?.runtimeType})');
      print(
          '  - idMagasin: ${produit['idMagasin']} (${produit['idMagasin']?.runtimeType})');
      print(
          '  - nomMagasin: ${produit['nomMagasin']} (${produit['nomMagasin']?.runtimeType})');
      print(
          '  - idEntreprise: ${produit['idEntreprise']} (${produit['idEntreprise']?.runtimeType})');
      print(
          '  - nomEntreprise: ${produit['nomEntreprise']} (${produit['nomEntreprise']?.runtimeType})');
      print('  - Toutes les clés: ${produit.keys.toList()}');
    }
  }

  // 🆕 AJOUTÉ: Initialisation sécurisée (adaptée de PanierModifierVentes)

// 🔧 CORRECTION PRINCIPALE: Méthode _initializeDataSafely corrigée
  void _initializeDataSafely() {
    try {
      // Initialiser les données utilisateur
      _userData = widget.userData;
      if (_userData != null) {
        _userId = _userData!['userId'] ?? _userData!['id'];
        _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
      }

      // 🔧 CORRECTION: Copier les produits avec validation complète
      _produitsModifies = [];

      for (var produit in widget.sortie.produits) {
        // Validation de chaque produit avant ajout avec tous les champs requis
        if (produit['idProduit'] != null && produit['quantite'] != null) {
          // 🆕 S'assurer que TOUS les champs nécessaires sont présents
          Map<String, dynamic> produitComplet = {
            // Champs obligatoires
            'idProduit': produit['idProduit'],
            'nomProduit':
                produit['nomProduit'] ?? 'Produit ${produit['idProduit']}',
            'quantite': produit['quantite'],
            'unite': produit['unite'] ?? 'Pièce',

            // Champs optionnels avec valeurs par défaut
            'prixUnitaire': produit['prixUnitaire'] ?? 0,
            'prixTotal': produit['prixTotal'] ?? 0,
            'marque': produit['marque'],
            'modele': produit['modele'],
            'categorieNom': produit['categorieNom'],
            'imageUrl': produit['imageUrl'],

            // Champs de traçabilité avec validation
            'quantiteAvant': produit['quantiteAvant'] ?? 0,
            'quantiteApres': produit['quantiteApres'] ??
                (produit['quantiteAvant'] ?? 0) - (produit['quantite'] ?? 0),

            // Champs de date
            'dateSortie': produit['dateSortie'] ?? Timestamp.now(),

            // Informations magasin (héritées de la sortie)
            'idMagasin': widget.sortie.idMagasin,
            'nomMagasin': widget.sortie.nomMagasin,
            'idEntreprise': widget.sortie.idEntreprise,
            'nomEntreprise': widget.sortie.nomEntreprise,
          };

          _produitsModifies.add(produitComplet);
        } else {
          print('⚠️ Produit ignoré - données incomplètes: $produit');
        }
      }

      print(
          '✅ ${_produitsModifies.length} produits initialisés sur ${widget.sortie.produits.length}');

      _quantiteTotale = widget.sortie.quantiteTotale;

      // Calculer les totaux initiaux de manière sécurisée
      _calculerTotaux();

      // Vérifier les permissions
      _verifierPermissions();
    } catch (e) {
      print('❌ Erreur _initializeDataSafely: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erreur lors de l\'initialisation: ${e.toString()}';
        });
      }
    }
  }

  // 🆕 AJOUTÉ: Vérification des permissions (adaptée de PanierModifierVentes)
  void _verifierPermissions() {
    bool isGerant = false;
    bool isAdmin = false;
    bool isCreator =
        widget.sortie.saisiePar == widget.userData['displayName'] ||
            widget.sortie.saisieParId == widget.userData['userId'];

    // Vérifier si l'utilisateur est gérant
    if (widget.userData.containsKey('role') &&
        widget.userData['role'] is List) {
      List<dynamic> roles = widget.userData['role'];
      isGerant = roles.length >= 3 &&
          roles.contains("Peut vendre") &&
          roles.contains("Peut gérer les entrée en stock") &&
          roles.contains("Peut gérer les transferts de produits");
    }

    // Vérifier si c'est un admin
    isAdmin = widget.userData['isAdmin'] == true;

    // Si l'utilisateur n'a pas les permissions nécessaires
    if (!isGerant && !isAdmin && !isCreator) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Vous n\'avez pas les permissions nécessaires pour modifier cette sortie.';
        });

        // Fermer le panneau après 2 secondes
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            _closePanel();
          }
        });
      }
    }
  }

  // 🔧 CORRECTION: Méthode de fermeture sécurisée (comme dans PanierModifierVentes)
  void _closePanel() {
    try {
      // Vérifier si l'animation est bien initialisée
      if (_animationController.isAnimating) {
        return; // Éviter d'animer plusieurs fois
      }

      _animationController.reverse().then((_) {
        // Vérifier si le widget est toujours monté avant d'appeler onClose
        if (mounted) {
          widget.onClose();
        }
      });
    } catch (e) {
      print('❌ Erreur _closePanel: $e');
      // Fallback: fermer directement
      if (mounted) {
        widget.onClose();
      }
    }
  }

  @override
  void dispose() {
    try {
      _animationController.dispose();
      _motifModificationController.dispose();
    } catch (e) {
      // Log l'erreur mais continue le dispose
      print('❌ Erreur dispose: $e');
    }
    super.dispose();
  }

  // 🔧 CORRECTION: Calcul des totaux sécurisé
  void _calculerTotaux() {
    try {
      num nouvelleQuantiteTotale = 0;
      List<String> erreurs = [];

      for (var produit in _produitsModifies) {
        // Validation sécurisée
        if (produit['quantite'] == null) {
          erreurs.add(
              '${produit['nomProduit'] ?? 'Produit inconnu'}: Quantité manquante');
          continue;
        }

        final quantite = num.tryParse(produit['quantite'].toString());
        if (quantite == null || quantite <= 0) {
          erreurs.add(
              '${produit['nomProduit'] ?? 'Produit inconnu'}: Quantité invalide');
          continue;
        }

        nouvelleQuantiteTotale += quantite;
      }

      if (mounted && _isContextSafe) {
        setState(() {
          _quantiteTotale = nouvelleQuantiteTotale;
          _hasErrors = erreurs.isNotEmpty;
          _errorMessages = erreurs;
        });

        // Déclencher validation en temps réel seulement si pas d'erreurs locales
        if (erreurs.isEmpty) {
          _performRealTimeValidation();
        }
      }
    } catch (e) {
      print('❌ Erreur _calculerTotaux: $e');
      if (mounted && _isContextSafe) {
        setState(() {
          _hasErrors = true;
          _errorMessages = ['Erreur calcul totaux: ${e.toString()}'];
        });
      }
    }
  } // 🔧 CORRECTION: Validation temps réel sécurisée

  Future<void> _performRealTimeValidation() async {
    try {
      // Vérification préliminaire de sécurité
      if (!mounted || !_isContextSafe) {
        print('⚠️ Validation abandonnée: contexte non sûr');
        return;
      }

      if (_produitsModifies.isEmpty) {
        if (mounted) {
          setState(() {
            _hasRealTimeErrors = false;
            _realTimeErrorMessages = [];
            _isValidating = false;
          });
        }
        return;
      }

      if (mounted) {
        setState(() {
          _isValidating = true;
        });
      }

      // Préparer la liste des produits à vérifier avec validation
      List<Map<String, dynamic>> produitsAVerifier = [];

      for (var item in _produitsModifies) {
        // Validation robuste avant ajout
        if (item['idProduit'] != null && item['quantite'] != null) {
          try {
            produitsAVerifier.add({
              'idProduit': item['idProduit'].toString(),
              'quantite': num.parse(item['quantite'].toString()),
            });
          } catch (e) {
            print('⚠️ Erreur traitement produit: $e');
            continue;
          }
        }
      }

      if (produitsAVerifier.isEmpty) {
        if (mounted) {
          setState(() {
            _isValidating = false;
            _hasRealTimeErrors = true;
            _realTimeErrorMessages = ['Aucun produit valide trouvé'];
          });
        }
        return;
      }

      // Vérifier la disponibilité avec timeout
      final verification = await _serviceSortie
          .verifierDisponibiliteMultipleMagasin(
            idEntreprise: widget.entrepriseId,
            idMagasin: widget.sortie.idMagasin,
            produitsAVerifier: produitsAVerifier,
          )
          .timeout(const Duration(seconds: 10));

      // Vérifier si le widget est toujours monté
      if (!mounted || !_isContextSafe) {
        print('⚠️ Widget démonté pendant la validation');
        return;
      }

      List<String> erreursTempsReel = [];
      bool hasErrors = false;

      if (verification['toutDisponible'] != true) {
        hasErrors = true;
        final produitsIndisponibles =
            verification['produitsIndisponibles'] as List? ?? [];

        for (var produitInfo in produitsIndisponibles) {
          try {
            final raison = produitInfo['raison'] ?? 'Stock insuffisant';
            final quantiteDisponible = produitInfo['quantiteDisponible'] ?? 0;

            // Trouver le nom du produit de manière sécurisée
            String nomProduit = produitInfo['idProduit'] ?? 'Produit inconnu';

            try {
              final produitLocal = _produitsModifies.firstWhere(
                (p) => p['idProduit'] == produitInfo['idProduit'],
                orElse: () => <String, dynamic>{},
              );

              if (produitLocal.isNotEmpty &&
                  produitLocal['nomProduit'] != null) {
                nomProduit = produitLocal['nomProduit'];
              }
            } catch (e) {
              print('⚠️ Erreur recherche nom produit: $e');
            }

            erreursTempsReel
                .add('$nomProduit: $raison (Disponible: $quantiteDisponible)');
          } catch (e) {
            print('⚠️ Erreur traitement erreur produit: $e');
            erreursTempsReel.add('Erreur de validation pour un produit');
          }
        }
      }

      // Mise à jour sécurisée de l'état
      if (mounted && _isContextSafe) {
        setState(() {
          _hasRealTimeErrors = hasErrors;
          _realTimeErrorMessages = erreursTempsReel;
          _isValidating = false;
        });
      }
    } catch (e) {
      print('❌ Erreur dans validation temps réel: $e');
      if (mounted && _isContextSafe) {
        setState(() {
          _isValidating = false;
          _hasRealTimeErrors = true;
          _realTimeErrorMessages = ['Erreur de validation: ${e.toString()}'];
        });
      }
    }
  }

  Future<void> _chargerProduitsDisponibles() async {
    if (!mounted) return;

    setState(() {
      _isLoadingProduits = true;
    });

    try {
      _produitsDisponibles = await _serviceSortie.getProduitsEnStockByMagasin(
        idEntreprise: widget.entrepriseId,
        idMagasin: widget.sortie.idMagasin,
      );

      print(
          '🏪 ${_produitsDisponibles.length} produit(s) disponible(s) pour le magasin ${widget.sortie.nomMagasin}');
    } catch (e) {
      print(
          '❌ Erreur lors du chargement des produits disponibles pour magasin ${widget.sortie.idMagasin}: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProduits = false;
        });
      }
    }
  }

  void _showAddProductDialog() {
    if (mounted) {
      setState(() {
        _isAddProductDialogVisible = true;
      });
    }
  }

  void _hideAddProductDialog() {
    if (mounted) {
      setState(() {
        _isAddProductDialogVisible = false;
      });
    }
  }

  // 🔧 CORRECTION: Ajout de produit sécurisé
  // 🔧 CORRECTION: Méthode _ajouterNouveauProduit corrigée
  void _ajouterNouveauProduit(StockProduitYedie produit, num quantite) {
    if (!mounted || !_isContextSafe) return;

    try {
      // Vérifier si le produit existe déjà
      final index = _produitsModifies
          .indexWhere((p) => p['idProduit'] == produit.idProduit);

      if (index != -1) {
        // Le produit existe déjà, augmenter la quantité
        final quantiteActuelle = _produitsModifies[index]['quantite'] as num;
        final nouvelleQuantite = quantiteActuelle + quantite;

        setState(() {
          _produitsModifies[index]['quantite'] = nouvelleQuantite;
          // 🔧 CORRECTION: Mettre à jour quantiteApres également
          final quantiteAvant =
              _produitsModifies[index]['quantiteAvant'] as num? ?? 0;
          _produitsModifies[index]['quantiteApres'] =
              quantiteAvant - nouvelleQuantite;
          _calculerTotaux();
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Quantité de ${produit.nomProduit} mise à jour dans le magasin ${widget.sortie.nomMagasin}'),
              backgroundColor: AppColors.orange,
            ),
          );
        }
      } else {
        // 🔧 CORRECTION: Nouveau produit avec TOUTES les données nécessaires
        final produitMap = {
          // Données de base obligatoires
          'idProduit': produit.idProduit,
          'nomProduit': produit.nomProduit,
          'quantite': quantite,
          'unite': produit.unite,
          'prixUnitaire': 0, // Valeur par défaut
          'prixTotal': 0, // Sera calculé

          // Données du produit
          'marque': produit.marque,
          'modele': produit.modele,
          'categorieNom': produit.categorieNom,
          'imageUrl': produit.imageUrl,

          // Données de traçabilité
          'quantiteAvant': produit.quantiteEnStock,
          'quantiteApres': produit.quantiteEnStock - quantite,
          'dateSortie': Timestamp.now(),

          // Données du magasin et entreprise
          'idMagasin': produit.idMagasin,
          'nomMagasin': produit.nomMagasin,
          'idEntreprise': produit.idEntreprise,
          'nomEntreprise': produit.nomEntreprise,
        };

        setState(() {
          _produitsModifies.add(produitMap);
          _calculerTotaux();
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  '${produit.nomProduit} ajouté à la sortie du magasin ${widget.sortie.nomMagasin}'),
              backgroundColor: AppColors.orange,
            ),
          );
        }
      }

      _hideAddProductDialog();
    } catch (e) {
      print('❌ Erreur _ajouterNouveauProduit: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erreur ajout produit: ${e.toString()}';
        });
      }
    }
  }

  // 🔧 CORRECTION: Mise à jour quantité sécurisée
  void _updateProductQuantity(String idProduit, num newQuantity) {
    if (!mounted || !_isContextSafe) return;

    try {
      setState(() {
        final index =
            _produitsModifies.indexWhere((p) => p['idProduit'] == idProduit);
        if (index != -1) {
          _produitsModifies[index]['quantite'] = newQuantity;
          _calculerTotaux();
        }
      });
    } catch (e) {
      print('❌ Erreur _updateProductQuantity: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erreur mise à jour quantité: ${e.toString()}';
        });
      }
    }
  }

  // 🔧 CORRECTION: Suppression produit sécurisée
  void _removeProduct(String idProduit) {
    if (!mounted || !_isContextSafe) return;

    try {
      setState(() {
        _produitsModifies.removeWhere((p) => p['idProduit'] == idProduit);
        _calculerTotaux();
      });
    } catch (e) {
      print('❌ Erreur _removeProduct: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Erreur suppression produit: ${e.toString()}';
        });
      }
    }
  } // 🔧 CORRECTION PRINCIPALE: Sauvegarde sécurisée (inspirée de PanierModifierVentes)

// 🔧 CORRECTION PRINCIPALE: Sauvegarde sécurisée complète
  Future<void> _saveModifications() async {
    print('🚀 Début _saveModifications');

    // 🔍 AJOUT: Debug des données avant traitement
    _debugProduitsModifies();

    // Récupérer le contexte de manière sécurisée
    final BuildContext contextSafe = context;

    try {
      // Vérifications préliminaires AVANT setState
      if (_produitsModifies.isEmpty) {
        setState(() {
          _errorMessage = 'Une sortie doit contenir au moins un produit';
        });
        return;
      }

      if (_motifModificationController.text.trim().isEmpty) {
        setState(() {
          _errorMessage = 'Veuillez indiquer le motif de la modification';
        });
        return;
      }

      if (_hasErrors || _hasRealTimeErrors) {
        setState(() {
          _errorMessage = 'Veuillez corriger les erreurs: ${[
            ..._errorMessages,
            ..._realTimeErrorMessages
          ].join(", ")}';
        });
        return;
      }

      print('✅ Vérifications préliminaires OK');

      // setState de chargement sécurisé
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      // 🔍 AJOUT: Debug avant validation
      print('🔍 Validation des ${_produitsModifies.length} produits...');

      // Validation robuste des produits AVANT l'appel service
      for (int i = 0; i < _produitsModifies.length; i++) {
        final produit = _produitsModifies[i];

        print('🔍 Validation produit $i: ${produit['nomProduit']}');

        // Vérifications de nullité
        if (produit['idProduit'] == null ||
            produit['idProduit'].toString().isEmpty) {
          throw Exception(
              'ID produit manquant pour le produit à l\'index $i: ${produit}');
        }

        if (produit['quantite'] == null) {
          throw Exception(
              'Quantité non définie pour ${produit['nomProduit'] ?? 'produit inconnu'} à l\'index $i: ${produit}');
        }

        // Validation des valeurs
        final quantite = num.tryParse(produit['quantite'].toString());
        if (quantite == null || quantite <= 0) {
          throw Exception(
              'Quantité invalide pour ${produit['nomProduit'] ?? 'produit inconnu'} à l\'index $i. Valeur: ${produit['quantite']}');
        }

        // S'assurer que les champs obligatoires sont présents
        if (produit['nomProduit'] == null ||
            produit['nomProduit'].toString().isEmpty) {
          produit['nomProduit'] = 'Produit ${produit['idProduit']}';
        }

        if (produit['unite'] == null || produit['unite'].toString().isEmpty) {
          produit['unite'] = 'Pièce';
        }

        // S'assurer que prixUnitaire n'est pas null
        if (produit['prixUnitaire'] == null) {
          produit['prixUnitaire'] = 0;
        }

        // S'assurer que les données de traçabilité sont présentes
        if (produit['quantiteAvant'] == null) {
          produit['quantiteAvant'] = 0;
          print(
              '⚠️ quantiteAvant manquante pour ${produit['nomProduit']}, définie à 0');
        }

        if (produit['quantiteApres'] == null) {
          produit['quantiteApres'] = (produit['quantiteAvant'] ?? 0) - quantite;
          print(
              '⚠️ quantiteApres calculée pour ${produit['nomProduit']}: ${produit['quantiteApres']}');
        }

        // S'assurer que les données du magasin sont présentes
        if (produit['idMagasin'] == null ||
            produit['idMagasin'].toString().isEmpty) {
          produit['idMagasin'] = widget.sortie.idMagasin;
          print(
              '⚠️ idMagasin manquant, utilisé celui de la sortie: ${widget.sortie.idMagasin}');
        }

        if (produit['nomMagasin'] == null ||
            produit['nomMagasin'].toString().isEmpty) {
          produit['nomMagasin'] = widget.sortie.nomMagasin;
          print(
              '⚠️ nomMagasin manquant, utilisé celui de la sortie: ${widget.sortie.nomMagasin}');
        }

        if (produit['idEntreprise'] == null ||
            produit['idEntreprise'].toString().isEmpty) {
          produit['idEntreprise'] = widget.entrepriseId;
          print(
              '⚠️ idEntreprise manquant, utilisé celui du widget: ${widget.entrepriseId}');
        }

        if (produit['nomEntreprise'] == null ||
            produit['nomEntreprise'].toString().isEmpty) {
          produit['nomEntreprise'] = widget.sortie.nomEntreprise;
          print(
              '⚠️ nomEntreprise manquant, utilisé celui de la sortie: ${widget.sortie.nomEntreprise}');
        }

        print(
            '✅ Produit $i validé: ${produit['nomProduit']} - ${quantite} ${produit['unite']}');
      }

      print('✅ Validation des produits terminée');

      // 🔧 CORRECTION PRINCIPALE : Préparer les données complètes des produits
      List<Map<String, dynamic>> nouveauxProduits = [];

      for (int i = 0; i < _produitsModifies.length; i++) {
        final produit = _produitsModifies[i];

        final quantite = num.parse(produit['quantite'].toString());

        // 🆕 NOUVEAU : Préparer les données complètes pour le service
        nouveauxProduits.add({
          'idProduit': produit['idProduit'].toString(),
          'quantite': quantite,
          'prixUnitaire':
              num.tryParse((produit['prixUnitaire'] ?? 0).toString()) ?? 0,
          // 🆕 AJOUT : Inclure toutes les données nécessaires pour éviter les erreurs
          'nomProduit':
              produit['nomProduit'] ?? 'Produit ${produit['idProduit']}',
          'unite': produit['unite'] ?? 'Pièce',
          'marque': produit['marque'],
          'modele': produit['modele'],
          'categorieNom': produit['categorieNom'],
          'imageUrl': produit['imageUrl'],
          'quantiteAvant': produit['quantiteAvant'] ?? 0,
          'quantiteApres': produit['quantiteApres'],
        });
      }

      print(
          '📦 Préparation des données terminée - ${nouveauxProduits.length} produits');

      // Données utilisateur sécurisées
      final utilisateur = widget.userData['displayName'] ??
          widget.userData['nom'] ??
          'Utilisateur';

      print('👤 Utilisateur: $utilisateur');
      print('📝 Motif: ${_motifModificationController.text.trim()}');
      print('🏢 Entreprise ID: ${widget.entrepriseId}');
      print('📦 Sortie ID: ${widget.sortie.idSortie}');

      // 🔧 CORRECTION : Appel du service avec gestion d'erreur robuste et timeout
      final result = await _serviceSortie
          .modifierSortieMagasin(
        idEntreprise: widget.entrepriseId,
        idSortie: widget.sortie.idSortie,
        nouveauxProduits: nouveauxProduits,
        nouveauNumeroCommande: null,
        nouveauDestinataire: null,
        nouveauCommentaire: null,
        modifiePar: utilisateur,
        motifModification: _motifModificationController.text.trim(),
      )
          .timeout(
        const Duration(seconds: 30), // Timeout de 30 secondes
        onTimeout: () {
          throw Exception('Timeout : La modification prend trop de temps');
        },
      );

      print('📊 Résultat service: ${result['success']}');
      print('📋 Message service: ${result['message']}');

      // Vérification mounted AVANT setState
      if (!mounted) {
        print('⚠️ Widget démonté pendant l\'opération');
        return;
      }

      setState(() {
        _isLoading = false;
      });

      // Traitement du résultat sécurisé
      if (result['success'] == true) {
        print('✅ Modification réussie');

        // Créer la sortie modifiée pour le callback
        final sortieModifiee = result['sortie'] as SortieStockYedie;

        // Callback sécurisé
        widget.onSortieModified(sortieModifiee);

        // Fermeture sécurisée du panneau
        _closePanel();

        // Message de succès avec vérification mounted
        if (mounted) {
          ScaffoldMessenger.of(contextSafe).showSnackBar(
            SnackBar(
              content: Text(
                  'Sortie ${widget.sortie.codeSortie} modifiée avec succès pour le magasin ${result['magasin'] ?? widget.sortie.nomMagasin}'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        print('❌ Modification échouée: ${result['message']}');
        // Gestion d'erreur avec vérification mounted
        if (mounted) {
          setState(() {
            _errorMessage =
                result['message'] ?? 'Erreur inconnue lors de la modification';
          });
        }
      }
    } catch (e) {
      print('❌ Exception dans _saveModifications: $e');
      print('📚 Stack trace complet:');
      print(StackTrace.current);

      // Gestion d'exception robuste
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Erreur lors de la modification: ${e.toString()}';
        });
      }
    }
  }

  // Widget pour l'ajout d'un nouveau produit
  Widget _buildAddProductDialog() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.5),
        child: Center(
          child: Material(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 700,
              height: 600,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  // En-tête du dialog avec info magasin
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.orange,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Ajouter un produit',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Magasin: ${widget.sortie.nomMagasin}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: _hideAddProductDialog,
                        ),
                      ],
                    ),
                  ),

                  // Contenu du dialog
                  Expanded(
                    child: _isLoadingProduits
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(
                                    color: AppColors.orange),
                                const SizedBox(height: 16),
                                Text(
                                  'Chargement des produits du magasin ${widget.sortie.nomMagasin}...',
                                  style: TextStyle(
                                      color: AppColors.orange, fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sélectionnez un produit à ajouter (${_produitsDisponibles.length} disponible${_produitsDisponibles.length > 1 ? 's' : ''} dans ${widget.sortie.nomMagasin}):',
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 16),
                                Expanded(
                                  child: _produitsDisponibles.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.inventory_2_outlined,
                                                  size: 64,
                                                  color: Colors.grey[400]),
                                              const SizedBox(height: 16),
                                              Text('Aucun produit disponible',
                                                  style: TextStyle(
                                                      fontSize: 16,
                                                      color: Colors.grey[600])),
                                              const SizedBox(height: 8),
                                              Text(
                                                  'dans le magasin ${widget.sortie.nomMagasin}',
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      color: Colors.grey[500])),
                                            ],
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount:
                                              _produitsDisponibles.length,
                                          itemBuilder: (context, index) {
                                            final produit =
                                                _produitsDisponibles[index];
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: 8),
                                              child: WidgetProduitStockSortie(
                                                produit: produit,
                                                primaryColor: AppColors.orange,
                                                showCategorie: true,
                                                showMarque: true,
                                                onTap: () {
                                                  _handleProduitTapDirect(
                                                      produit);
                                                },
                                              ),
                                            );
                                          },
                                        ),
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
      ),
    );
  }

  // 🆕 NOUVELLE méthode pour gérer l'ajout direct
  void _handleProduitTapDirect(StockProduitYedie produit) {
    // Vérifier si le produit existe déjà
    final existeDeja =
        _produitsModifies.any((p) => p['idProduit'] == produit.idProduit);

    if (existeDeja) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${produit.nomProduit} est déjà dans le panier. Modifiez sa quantité ci-dessous.',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.orange,
          duration: const Duration(seconds: 3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(16),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Ajouter directement avec confirmation
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.add_shopping_cart_rounded,
                  color: Colors.green, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Ajouter au panier',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 16, color: Colors.black87),
                children: [
                  const TextSpan(text: 'Ajouter '),
                  TextSpan(
                    text: produit.nomProduit,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.black),
                  ),
                  const TextSpan(text: ' au panier ?'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined,
                          color: Colors.grey, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'Stock disponible: ${produit.quantiteEnStock} ${produit.unite}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.add_circle,
                          color: Colors.green, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'Quantité par défaut: 1 ${produit.unite}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.green),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('ANNULER',
                style: TextStyle(
                    color: Colors.grey[600], fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _hideAddProductDialog();
              _ajouterNouveauProduit(produit, 1);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${produit.nomProduit} ajouté au panier !',
                            style:
                                const TextStyle(fontWeight: FontWeight.w500)),
                      ),
                    ],
                  ),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  margin: const EdgeInsets.all(16),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('AJOUTER',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  } // Widget pour éditer un produit

  // 🔧 CORRECTION: Widget _buildProductEditCard corrigé
  Widget _buildProductEditCard(Map<String, dynamic> produit, int index) {
    try {
      // 🔧 CORRECTION: Validation complète avant création du StockProduitYedie
      final String idProduit = produit['idProduit']?.toString() ?? '';
      final String nomProduit =
          produit['nomProduit']?.toString() ?? 'Produit inconnu';
      final num quantiteEnStock =
          num.tryParse(produit['quantiteAvant']?.toString() ?? '0') ?? 0;
      final String unite = produit['unite']?.toString() ?? 'Pièce';
      final String idMagasin =
          produit['idMagasin']?.toString() ?? widget.sortie.idMagasin;
      final String nomMagasin =
          produit['nomMagasin']?.toString() ?? widget.sortie.nomMagasin;
      final String idEntreprise =
          produit['idEntreprise']?.toString() ?? widget.entrepriseId;
      final String nomEntreprise =
          produit['nomEntreprise']?.toString() ?? widget.sortie.nomEntreprise;

      // Vérification des données essentielles
      if (idProduit.isEmpty || nomProduit.isEmpty) {
        print('⚠️ Produit invalide à l\'index $index: ID ou nom manquant');
        return Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.1),
            border: Border.all(color: Colors.red.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Erreur: Produit invalide (données manquantes)',
                  style: TextStyle(color: Colors.red, fontSize: 14),
                ),
              ),
            ],
          ),
        );
      }

      // 🔧 CRÉATION SÉCURISÉE: Créer un objet StockProduitYedie avec toutes les validations
      final stockProduit = StockProduitYedie(
        idStock: '$idProduit-$idMagasin',
        idProduit: idProduit,
        nomProduit: nomProduit,
        quantiteEnStock: quantiteEnStock,
        unite: unite,
        marque: produit['marque']?.toString(),
        modele: produit['modele']?.toString(),
        categorieNom: produit['categorieNom']?.toString(),
        idEntreprise: idEntreprise,
        nomEntreprise: nomEntreprise,
        idMagasin: idMagasin,
        nomMagasin: nomMagasin,
        imageUrl: produit['imageUrl']?.toString(),
        emplacement: produit['emplacement']?.toString(),
        datePeremption: null, // Non utilisé dans ce contexte
        isActif: true,
        statut: null,
        dateCreation: Timestamp.now(),
        lastModified: null,
        commentaires: null,
        lastEntreeCode: null,
        lastSortieCode: null,
        lastEntreeDate: null,
        lastSortieDate: null,
      );

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: WidgetProduitSortiePanier(
          produit: stockProduit,
          quantiteInitiale: produit['quantite'],
          primaryColor: AppColors.orange,
          onQuantityChanged: (product, newQty) {
            if (newQty > 0) {
              _updateProductQuantity(product.idProduit, newQty);
            }
          },
          onRemove: (product) {
            _showDeleteConfirmation(product, produit);
          },
        ),
      );
    } catch (e) {
      print('❌ Erreur dans _buildProductEditCard pour index $index: $e');
      print('📦 Données du produit: $produit');

      // Widget d'erreur de fallback
      return Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Erreur de chargement du produit',
                    style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Index: $index - Erreur: ${e.toString()}',
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red, size: 20),
              onPressed: () {
                // Supprimer le produit défaillant
                if (produit['idProduit'] != null) {
                  _removeProduct(produit['idProduit'].toString());
                }
              },
            ),
          ],
        ),
      );
    }
  }

  // Confirmation de suppression
  void _showDeleteConfirmation(
      StockProduitYedie product, Map<String, dynamic> produitMap) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.warning_outlined,
                  color: Colors.red, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Confirmer la suppression',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Êtes-vous sûr de vouloir supprimer ce produit de la sortie ?',
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.inventory_2,
                          color: Colors.grey, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(product.nomProduit,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.remove_circle_outline,
                          color: Colors.red, size: 16),
                      const SizedBox(width: 6),
                      Text(
                          'Quantité: ${produitMap['quantite']} ${produitMap['unite']}',
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('ANNULER',
                style: TextStyle(
                    color: Colors.grey[600], fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _removeProduct(product.idProduit);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                            '${product.nomProduit} supprimé de la sortie',
                            style:
                                const TextStyle(fontWeight: FontWeight.w500)),
                      ),
                    ],
                  ),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  margin: const EdgeInsets.all(16),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('SUPPRIMER',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final useWidth = widget.width ?? MediaQuery.of(context).size.width * 0.7;

    return Stack(
      children: [
        AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: useWidth,
              child: Transform.translate(
                offset: Offset(useWidth * _animation.value, 0),
                child: Material(
                  elevation: 16,
                  child: Container(color: Colors.white, child: child),
                ),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête
              Container(
                color: AppColors.orange,
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Modifier la sortie ${widget.sortie.codeSortie}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text('Magasin: ${widget.sortie.nomMagasin}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 14)),
                          Text(
                            'Sortie du ${DateFormat('dd/MM/yyyy à HH:mm').format(widget.sortie.dateSortie.toDate())}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        if (_isValidating) ...[
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white)),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: _showAddProductDialog,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(Icons.add,
                                    color: Colors.white, size: 20),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: _closePanel,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Messages d'erreur et de chargement
              if (_errorMessage.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Colors.red.shade100,
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(_errorMessage,
                              style: TextStyle(color: Colors.red.shade700))),
                    ],
                  ),
                ),

              if (_isLoading)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Colors.blue.shade50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.orange)),
                      ),
                      const SizedBox(width: 16),
                      Text('Modification en cours...',
                          style: TextStyle(color: AppColors.orange)),
                    ],
                  ),
                ),

              // Contenu principal
              Expanded(
                child: Container(
                  color: Colors.grey[50],
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),

                        // Liste des produits
                        Container(
                          padding: const EdgeInsets.all(16),
                          color: Colors.white,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text('Produits',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppColors.gris)),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.orange.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: AppColors.orange
                                              .withOpacity(0.3)),
                                    ),
                                    child: Text('${_produitsModifies.length}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.orange)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (_produitsModifies.isEmpty)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(32),
                                    child: Column(
                                      children: [
                                        Icon(Icons.inventory_2_outlined,
                                            size: 48, color: Colors.grey),
                                        SizedBox(height: 16),
                                        Text('Aucun produit dans cette sortie',
                                            style: TextStyle(
                                                color: Colors.grey,
                                                fontSize: 16)),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                ...List.generate(_produitsModifies.length,
                                    (index) {
                                  final produit = _produitsModifies[index];
                                  return _buildProductEditCard(produit, index);
                                })
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Motif de modification
                        Container(
                          padding: const EdgeInsets.all(20),
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.orange.withOpacity(0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.orange.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.edit_note,
                                        color: AppColors.orange, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text('Motif de modification *',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppColors.gris)),
                                ],
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _motifModificationController,
                                decoration: InputDecoration(
                                  labelText:
                                      'Expliquez pourquoi vous modifiez cette sortie',
                                  hintText:
                                      'Ex: Correction de quantité, erreur de saisie...',
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                ),
                                maxLines: 4,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
              ),

              // Boutons d'action
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 5,
                        spreadRadius: 1,
                        offset: const Offset(0, -2))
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
                        ),
                        child: const Text('ANNULER',
                            style: TextStyle(
                                color: AppColors.gris,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed:
                            (_hasErrors || _hasRealTimeErrors || _isValidating)
                                ? null
                                : _saveModifications,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: (_hasErrors ||
                                  _hasRealTimeErrors ||
                                  _isValidating)
                              ? Colors.grey
                              : AppColors.orange,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text(
                          _isValidating ? 'VALIDATION...' : 'MODIFIER',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Dialog d'ajout de produit
        if (_isAddProductDialogVisible) _buildAddProductDialog(),
      ],
    );
  }
}
