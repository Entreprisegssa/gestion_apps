import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:gestion_apps/yedie/model%20yedie/model_produit_panier_yedie.dart';

class PanierSortieYedie extends StatefulWidget {
  final List<Map<String, dynamic>>
      produitsSelectionnes; // {produit: StockProduitYedie, quantite: num}
  final Function(StockProduitYedie, num) onQuantityChanged;
  final Function(StockProduitYedie) onRemove;
  final Function() onCreateSortie;
  final String nomUtilisateur;
  final String idUtilisateur;
  final String idEntreprise;
  final String nomEntreprise;
  final bool showCloseButton;
  final VoidCallback? onClose;
  final VoidCallback? onRefresh;
  final Map<String, dynamic>? userData;
  final String? magasinId;

  const PanierSortieYedie({
    Key? key,
    required this.produitsSelectionnes,
    required this.onQuantityChanged,
    required this.onRemove,
    required this.onCreateSortie,
    required this.nomUtilisateur,
    required this.idUtilisateur,
    required this.idEntreprise,
    required this.nomEntreprise,
    this.showCloseButton = false,
    this.onClose,
    this.onRefresh,
    this.userData,
    this.magasinId,
  }) : super(key: key);

  @override
  State<PanierSortieYedie> createState() => _PanierSortieYedieState();
}

class _PanierSortieYedieState extends State<PanierSortieYedie> {
  num _quantiteTotale = 0;
  int _nombreProduits = 0;
  bool _hasErrors = false;
  List<String> _errorMessages = [];
  bool _hasMagasinMismatch = false;
  String? _nomMagasin;
  String? _magasinId;
  String? _userId;
  String? _userName;

  // 🆕 NOUVEAU: Variables pour validation en temps réel
  bool _isValidating = false;
  bool _isCreatingSortie = false; // 🆕 SÉPARÉ du _isValidating
  bool _hasRealTimeErrors = false;
  List<String> _realTimeErrorMessages = [];
  Timer? _validationTimer;

  Map<String, dynamic>? _userData;

  // 🆕 NOUVEAU: Flag pour éviter les validations inutiles
  bool _shouldSkipValidation = false;

  // 🆕 NOUVEAU: Instance du service
  final ServiceSortieProduitsYedie _sortieService =
      ServiceSortieProduitsYedie();

  @override
  void initState() {
    super.initState();
    _calculerTotaux();
    _initializeUserData();
  }

  @override
  void didUpdateWidget(PanierSortieYedie oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Recalculer systématiquement les totaux à chaque mise à jour
    _calculerTotaux();

    // 🆕 NOUVEAU: Déclencher une validation en temps réel si le panier a changé
    // 🔄 MODIFIÉ: Validation uniquement pour ajout/suppression, pas modification quantité
    if (oldWidget.produitsSelectionnes.length !=
        widget.produitsSelectionnes.length) {
      _scheduleRealTimeValidation();
    }
  }

  void _initializeUserData() {
    _userData = widget.userData;
    _magasinId = widget.magasinId;

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('🏪 Panier initialisé pour magasin ID: $_magasinId');
    _loadMagasinName();
  }

  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        print('❌ Erreur récupération nom magasin: $e');
        _nomMagasin = 'Magasin $_magasinId';
        if (mounted) {
          setState(() {});
        }
      }
    } else {
      _nomMagasin = 'Magasin Inconnu';
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _validationTimer?.cancel(); // 🆕 NOUVEAU: Nettoyer le timer
    super.dispose();
  }

  void refresh() {
    _calculerTotaux();
    _scheduleRealTimeValidation(); // 🆕 NOUVEAU: Validation après rafraîchissement
    if (mounted) setState(() {});
  }

  // 🔄 AMÉLIORÉ: Calculer les totaux et vérifier les erreurs avec validation magasin
  void _calculerTotaux() {
    num nouvelleQuantiteTotale = 0;
    int nouveauNombreProduits = widget.produitsSelectionnes.length;
    List<String> erreurs = [];
    bool incoherenceMagasin = false;

    for (var item in widget.produitsSelectionnes) {
      final quantite = item['quantite'] as num;
      final produit = item['produit'] as StockProduitYedie;

      nouvelleQuantiteTotale += quantite;

      // Vérifications d'erreurs existantes
      if (quantite <= 0) {
        erreurs.add('${produit.nomProduit}: Quantité invalide');
      } else if (quantite > produit.quantiteEnStock) {
        erreurs.add(
            '${produit.nomProduit}: Stock insuffisant (${produit.quantiteEnStock} disponible)');
      }

      // Vérification de cohérence du magasin
      if (widget.magasinId != null && produit.idMagasin != widget.magasinId) {
        incoherenceMagasin = true;
        erreurs.add(
            '${produit.nomProduit}: Appartient au magasin ${produit.nomMagasin} (≠ ${_nomMagasin})');
      }
    }

    if (mounted) {
      setState(() {
        _quantiteTotale = nouvelleQuantiteTotale;
        _nombreProduits = nouveauNombreProduits;
        _hasErrors = erreurs.isNotEmpty;
        _errorMessages = erreurs;
        _hasMagasinMismatch = incoherenceMagasin;
      });
    }
  }

  // 🆕 NOUVEAU: Planifier une validation en temps réel
  void _scheduleRealTimeValidation() {
    // 🆕 NOUVEAU: Éviter la validation si flaggé
    if (_shouldSkipValidation) {
      _shouldSkipValidation = false; // Reset le flag
      return;
    }

    _validationTimer?.cancel();
    _validationTimer = Timer(const Duration(milliseconds: 1500), () {
      // 🔄 AUGMENTÉ le délai
      if (mounted &&
          widget.produitsSelectionnes.isNotEmpty &&
          _magasinId != null &&
          !_isCreatingSortie) {
        // 🆕 NOUVEAU: Ne pas valider si création en cours
        _performRealTimeValidation();
      }
    });
  }

  // 🆕 NOUVEAU: Validation en temps réel avec le service
  Future<void> _performRealTimeValidation() async {
    if (_isValidating ||
        _isCreatingSortie || // 🆕 NOUVEAU: Skip si création en cours
        widget.produitsSelectionnes.isEmpty ||
        _magasinId == null) {
      return;
    }

    setState(() {
      _isValidating = true;
    });

    try {
      // Préparer la liste des produits à vérifier
      List<Map<String, dynamic>> produitsAVerifier = widget.produitsSelectionnes
          .map((item) => {
                'idProduit': (item['produit'] as StockProduitYedie).idProduit,
                'quantite': item['quantite'],
              })
          .toList();

      final verification =
          await _sortieService.verifierDisponibiliteMultipleMagasin(
        idEntreprise: widget.idEntreprise,
        idMagasin: _magasinId!,
        produitsAVerifier: produitsAVerifier,
      );

      if (mounted) {
        List<String> erreursTempsReel = [];
        bool hasErrors = false;

        if (!verification['toutDisponible']) {
          hasErrors = true;
          final produitsIndisponibles =
              verification['produitsIndisponibles'] as List;

          for (var produitInfo in produitsIndisponibles) {
            final raison = produitInfo['raison'] ?? 'Stock insuffisant';
            final quantiteDisponible = produitInfo['quantiteDisponible'] ?? 0;
            erreursTempsReel.add(
                '${produitInfo['idProduit']}: $raison (Disponible: $quantiteDisponible)');
          }
        }

        setState(() {
          _hasRealTimeErrors = hasErrors;
          _realTimeErrorMessages = erreursTempsReel;
          _isValidating = false; // 🔄 IMPORTANT: Reset uniquement _isValidating
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isValidating = false; // 🔄 IMPORTANT: Reset uniquement _isValidating
          _hasRealTimeErrors = true;
          _realTimeErrorMessages = ['Erreur de validation: $e'];
        });
      }
    }
  }

  void refreshTotaux() {
    // 🆕 NOUVEAU: Flag pour éviter validation lors du refresh
    _shouldSkipValidation = true;

    Timer(const Duration(milliseconds: 50), () {
      // 🔄 RÉDUIT le délai
      if (mounted) {
        _calculerTotaux();
        // 🆕 NOUVEAU: Pas de validation automatique lors du refresh
      }
    });
  }

  void _clearBasket() {
    if (widget.produitsSelectionnes.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vider le panier'),
        content: Text(
            'Êtes-vous sûr de vouloir vider le panier de sortie du magasin ${_nomMagasin ?? "actuel"} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ANNULER'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.produitsSelectionnes.toList().forEach((item) {
                final produit = item['produit'] as StockProduitYedie;
                widget.onRemove(produit);
              });
              refreshTotaux();
            },
            child: const Text('VIDER', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // 🔄 AMÉLIORÉ: Créer la sortie de stock via le service
  // 1. MODIFIER la méthode _creerSortieStock dans PanierSortieYedie
  Future<void> _creerSortieStock() async {
    if (widget.produitsSelectionnes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Le panier est vide. Ajoutez des produits du magasin ${_nomMagasin ?? "actuel"} pour créer une sortie.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_hasErrors) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Veuillez corriger les erreurs avant de créer la sortie pour le magasin ${_nomMagasin ?? "actuel"}: ${_errorMessages.join(", ")}'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_hasMagasinMismatch) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Tous les produits doivent appartenir au magasin ${_nomMagasin ?? "actuel"}. Veuillez corriger les incohérences.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_hasRealTimeErrors) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Validation échouée: ${_realTimeErrorMessages.join(", ")}'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 🆕 NOUVEAU: Juste changer l'état du bouton, pas de dialog
    setState(() {
      _isCreatingSortie = true;
    });

    try {
      List<Map<String, dynamic>> produitsARetirer = widget.produitsSelectionnes
          .map((item) => {
                'idProduit': (item['produit'] as StockProduitYedie).idProduit,
                'quantite': item['quantite'],
                'prixUnitaire': 0,
              })
          .toList();

      print(
          '🔄 Création sortie directe avec ${produitsARetirer.length} produits');

      final result = await _sortieService.creerSortieStock(
        idEntreprise: widget.idEntreprise,
        nomEntreprise: widget.nomEntreprise,
        idMagasin: _magasinId!,
        nomMagasin: _nomMagasin!,
        produitsARetirer: produitsARetirer,
        saisiePar: widget.nomUtilisateur,
        saisieParId: widget.idUtilisateur,
        typeSortie: 'vente',
        commentaire: 'Sortie créée depuis le panier mobile',
      );

      print('✅ Résultat reçu: ${result['success']}');

      if (result['success']) {
        // Vider le panier immédiatement
        final produitsACopier =
            List<Map<String, dynamic>>.from(widget.produitsSelectionnes);
        for (var item in produitsACopier) {
          final produit = item['produit'] as StockProduitYedie;
          widget.onRemove(produit);
        }

        // Message de succès
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  '✅ Sortie créée avec succès ! Code: ${result['codeSortie']}'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }

        // Callbacks
        widget.onCreateSortie();
        if (widget.onRefresh != null) {
          widget.onRefresh!();
        }
      } else {
        // Erreur du service
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Erreur: ${result['message']}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Exception lors de la création de sortie: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Erreur lors de la création de la sortie: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      // 🔄 TOUJOURS remettre l'état à false
      if (mounted) {
        setState(() {
          _isCreatingSortie = false;
        });
      }
    }
  }

  // 🆕 NOUVEAU: Méthode de nettoyage à ajouter ICI
  void _resetPanier() {
    if (mounted) {
      setState(() {
        // Vider le panier côté widget parent
        widget.produitsSelectionnes.clear();
        // Remettre le flag de création à false
        _isCreatingSortie = false;
        // Optionnel: remettre les autres flags à false
        _isValidating = false;
        _hasRealTimeErrors = false;
        _realTimeErrorMessages.clear();
      });

      // Recalculer les totaux après nettoyage
      _calculerTotaux();
    }
  }

  // 🔄 AMÉLIORÉ: Validation pour création avec vérification temps réel
  bool get _canCreateSortie {
    return widget.produitsSelectionnes.isNotEmpty &&
        !_hasErrors &&
        !_hasMagasinMismatch &&
        !_hasRealTimeErrors &&
        !_isCreatingSortie && // Garde juste ce flag pour désactiver le bouton
        _quantiteTotale > 0;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête du panier
          Container(
            color: AppColors.orange,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isCreatingSortie
                          ? 'Création en cours...'
                          : 'Panier Sortie',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Row(
                      children: [
                        // 🔄 MODIFIÉ: Indicateur plus discret dans l'en-tête
                        if (_isCreatingSortie) ...[
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white70),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '$_nombreProduits',
                              style: TextStyle(
                                color: AppColors.orange,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_shopping_cart,
                              color: Colors.white),
                          onPressed: _clearBasket,
                          tooltip: 'Vider le panier',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        if (widget.showCloseButton &&
                            widget.onClose != null) ...[
                          const SizedBox(width: 10),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: widget.onClose,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                // Affichage du magasin dans l'en-tête
                if (_nomMagasin != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.store, color: Colors.white70, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Magasin: ${_nomMagasin}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Liste des produits
          Expanded(
            child: widget.produitsSelectionnes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Votre panier de sortie est vide',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                        if (_nomMagasin != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Magasin: ${_nomMagasin}',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.produitsSelectionnes.length,
                    itemBuilder: (context, index) {
                      final item = widget.produitsSelectionnes[index];
                      final produit = item['produit'] as StockProduitYedie;
                      final quantite = item['quantite'] as num;

                      return Dismissible(
                        key: Key(produit.idProduit),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (direction) async {
                          return await showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: const Text('Confirmer la suppression'),
                                content: Text(
                                    'Supprimer ${produit.nomProduit} du panier de sortie du magasin ${_nomMagasin ?? "actuel"} ?'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(false),
                                    child: const Text('ANNULER'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(true),
                                    child: const Text('SUPPRIMER',
                                        style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        background: Container(
                          alignment: Alignment.centerRight,
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (direction) {
                          widget.onRemove(produit);
                          refreshTotaux();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  '${produit.nomProduit} supprimé du panier du magasin ${_nomMagasin ?? "actuel"}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        },
                        child: WidgetProduitSortiePanier(
                          produit: produit,
                          quantiteInitiale: quantite,
                          onQuantityChanged: (product, newQty) {
                            if (newQty > 0) {
                              widget.onQuantityChanged(product, newQty);
                              refreshTotaux();
                            }
                          },
                          onRemove: (product) {
                            widget.onRemove(product);
                            refreshTotaux();
                          },
                          primaryColor: AppColors.orange,
                        ),
                      );
                    },
                  ),
          ),

          // Récapitulatif avec info magasin et entreprise
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Quantité totale:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '$_quantiteTotale items',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.orange,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Information sur le magasin source
                if (_nomMagasin != null) ...[
                  Container(
                    padding: const EdgeInsets.only(
                        left: 12, right: 12, top: 4, bottom: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.store, color: Colors.blue, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Magasin source: ${_nomMagasin!}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                        // 🆕 NOUVEAU: Indicateur de validation
                        if (_isValidating)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                ],

                // Information sur le destinataire (entreprise)
                Container(
                  padding: const EdgeInsets.only(
                      left: 12, right: 12, top: 4, bottom: 4),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: AppColors.orange.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.business, color: AppColors.orange, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Destinataire:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.gris,
                              ),
                            ),
                            Text(
                              widget.nomEntreprise,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // 🔄 AMÉLIORÉ: Affichage des erreurs (locales + temps réel)
                if (_hasErrors || _hasRealTimeErrors) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.warning,
                                color: Colors.red, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              _hasMagasinMismatch
                                  ? 'Erreurs de cohérence magasin:'
                                  : (_hasRealTimeErrors
                                      ? 'Erreurs de validation en temps réel:'
                                      : 'Erreurs détectées:'),
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        // Erreurs locales
                        ..._errorMessages.map((error) => Padding(
                              padding: const EdgeInsets.only(left: 24, top: 4),
                              child: Text(
                                '• $error',
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 12),
                              ),
                            )),
                        // 🆕 NOUVEAU: Erreurs temps réel
                        ..._realTimeErrorMessages.map((error) => Padding(
                              padding: const EdgeInsets.only(left: 24, top: 4),
                              child: Text(
                                '🔍 $error',
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 12),
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Bouton de création avec tooltip informatif
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 5,
                  spreadRadius: 1,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Tooltip(
              message: !_canCreateSortie
                  ? (_hasErrors
                      ? 'Corrigez les erreurs pour continuer'
                      : (_hasMagasinMismatch
                          ? 'Tous les produits doivent appartenir au même magasin'
                          : (_hasRealTimeErrors
                              ? 'Validation en temps réel échouée'
                              : (_isValidating
                                  ? 'Validation en cours...'
                                  : 'Ajoutez des produits pour créer une sortie'))))
                  : 'Créer la sortie pour le magasin ${_nomMagasin ?? "actuel"}',
              child: ElevatedButton(
                onPressed: _canCreateSortie ? _creerSortieStock : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _canCreateSortie ? AppColors.orange : Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 🔄 MODIFIÉ: Indicateur plus discret
                    if (_isCreatingSortie) ...[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else ...[
                      const Icon(
                        Icons.outbox_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      _isCreatingSortie
                          ? 'CRÉATION...'
                          : (_nomMagasin != null
                              ? 'CRÉER LA SORTIE - ${_nomMagasin}'
                              : 'CRÉER LA SORTIE'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
