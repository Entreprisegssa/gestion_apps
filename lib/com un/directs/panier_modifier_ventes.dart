import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_vente.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_produit_panier.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class PanierModifierVentes extends StatefulWidget {
  final Ventes vente;
  final Function(Ventes) onVenteModified;
  final VoidCallback onClose;
  final double? width; // Paramètre pour contrôler la largeur du panneau
  final Map<String, dynamic> userData; // Données de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel

  const PanierModifierVentes({
    Key? key,
    required this.vente,
    required this.onVenteModified, //
    required this.onClose,
    this.width, // Paramètre optionnel pour la largeur
    required this.userData, // Paramètre obligatoire pour userData
    required this.magasinId, // Paramètre obligatoire pour magasinId
  }) : super(key: key);

  @override
  State<PanierModifierVentes> createState() => _PanierModifierVentesState();
}

class _PanierModifierVentesState extends State<PanierModifierVentes>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  late List<ModelProduitVentes> _produits;
  late double _totalVente;
  late double _montantVerse;
  late double _monnaie;

  final TextEditingController _montantVerseController = TextEditingController();

  // Instances des services
  final ServiceVente _serviceVente = ServiceVente();
  late BuildContext _safeContext;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Stocker une référence sécurisée au contexte
    _safeContext = context;
  }

// Méthode modifiée pour fermer le panneau en toute sécurité
  void _closePanel() {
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
  }

  // État de chargement
  bool _isLoading = false;
  String _errorMessage = '';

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

    // Initialiser les données
    _produits = List.from(widget.vente.produits);
    _totalVente = widget.vente.totalVente.toDouble();
    _montantVerse = widget.vente.montantVerse.toDouble();
    _monnaie = widget.vente.monnaie.toDouble();

    // Initialiser le contrôleur avec le format décimal correct
    _montantVerseController.text =
        _montantVerse.toString().replaceAll('.', ',');
    _montantVerseController.addListener(_updateMontantVerse);

    // Vérifier les permissions de l'utilisateur
    _verifierPermissions();
  }

  // Puis modifiez _verifierPermissions pour utiliser _safeContext
  void _verifierPermissions() {
    bool isGerant = false;
    bool isAdmin = false;
    bool isCreator = widget.vente.idVendeur == widget.userData['userId'];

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
      // Afficher un message et fermer le panneau après un délai
      if (mounted) {
        setState(() {
          _errorMessage =
              'Vous n\'avez pas les permissions nécessaires pour modifier cette vente.';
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

  @override
  void dispose() {
    _animationController.dispose();
    _montantVerseController.removeListener(_updateMontantVerse);
    _montantVerseController.dispose();
    super.dispose();
  }

  // Mettre à jour le montant versé avec support des nombres décimaux
  void _updateMontantVerse() {
    if (_montantVerseController.text.isNotEmpty) {
      try {
        // Remplacer la virgule par un point pour la conversion en double
        final textModified = _montantVerseController.text.replaceAll(',', '.');
        final nouveauMontant = double.parse(textModified);
        if (nouveauMontant >= 0) {
          setState(() {
            _montantVerse = nouveauMontant;
            _calculerMonnaie();
          });
        }
      } catch (e) {
        // Si la conversion échoue, afficher un message d'erreur
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez entrer un nombre décimal valide'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      setState(() {
        _montantVerse = 0;
        _calculerMonnaie();
      });
    }
  }

  // Calculer la monnaie
  void _calculerMonnaie() {
    _monnaie = _montantVerse - _totalVente;
    if (_monnaie < 0) {
      _monnaie = 0;
    }
  }

  // Mettre à jour la quantité d'un produit (avec support décimal)
  void _updateProductQuantity(ModelProduitVentes produit, num newQuantity) {
    setState(() {
      final index =
          _produits.indexWhere((p) => p.idProduit == produit.idProduit);
      if (index != -1) {
        // Mettre à jour la quantité (maintenant un nombre décimal)
        _produits[index].qteProduit = newQuantity;
        // Recalculer le prix total du produit avec précision décimale
        _produits[index].prixTotalProduit = newQuantity * produit.prixVente;

        // Recalculer le total de la vente
        _recalculerTotalVente();
        // Recalculer la monnaie
        _calculerMonnaie();
      }
    });
  }

  // Supprimer un produit
  void _removeProduct(ModelProduitVentes produit) {
    setState(() {
      _produits.removeWhere((p) => p.idProduit == produit.idProduit);
      // Recalculer le total de la vente
      _recalculerTotalVente();
      // Recalculer la monnaie
      _calculerMonnaie();
    });
  }

  // Recalculer le total de la vente avec précision décimale
  void _recalculerTotalVente() {
    _totalVente =
        _produits.fold(0.0, (sum, product) => sum + product.prixTotalProduit);
  }

  // Sauvegarder les modifications - version révisée avec support décimal
  Future<void> _saveModifications() async {
    // Récupérer le contexte pour une utilisation sécurisée
    final BuildContext contextSafe = context;

    // Vérifier s'il y a des produits
    if (_produits.isEmpty) {
      setState(() {
        _errorMessage = 'Une vente doit contenir au moins un produit';
      });
      return;
    }

    // Vérifier si le montant versé est suffisant
    if (_montantVerse < _totalVente) {
      setState(() {
        _errorMessage = 'Le montant versé est insuffisant';
      });
      return;
    }

    // Activer l'état de chargement
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // S'assurer que tous les produits ont des valeurs non nulles
      for (int i = 0; i < _produits.length; i++) {
        if (_produits[i].prixVente == null) {
          throw Exception(
              'Prix de vente non défini pour ${_produits[i].nomProduit}');
        }
        if (_produits[i].qteProduit == null) {
          throw Exception(
              'Quantité non définie pour ${_produits[i].nomProduit}');
        }
        if (_produits[i].prixTotalProduit == null) {
          // Calculer le prix total si null
          _produits[i].prixTotalProduit =
              _produits[i].prixVente * _produits[i].qteProduit;
        }
      }

      // Utiliser les valeurs décimales directement sans conversion en entiers
      final double montantVerseValue = _montantVerse;

      // Créer une vente modifiée pour l'affichage (conserver les valeurs décimales)
      final venteModifiee = Ventes(
        idVente: widget.vente.idVente,
        date: widget.vente.date,
        nomVendeur: widget.vente.nomVendeur,
        idMagasin: widget.vente.idMagasin,
        produits: _produits,
        totalVente: _totalVente, // Garder la valeur décimale
        montantVerse: montantVerseValue, // Garder la valeur décimale
        monnaie: _monnaie, // Garder la valeur décimale
        idVendeur: widget.vente.idVendeur,
      );

      // Appeler le service pour modifier la vente
      final result = await _serviceVente.modifierVente(
        venteId: widget.vente.idVente,
        magasinId: widget.magasinId,
        nouveauxProduits: _produits,
        montantVerse:
            montantVerseValue, // Passer la valeur décimale directement
        userData: widget.userData,
      );

      // Vérifier si le widget est toujours monté avant de mettre à jour l'état
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        // Vérifier le résultat
        if (result['success']) {
          // Appeler le callback de modification
          widget.onVenteModified(venteModifiee);

          // Fermer le panneau
          _closePanel();
        } else {
          // Afficher l'erreur
          setState(() {
            _errorMessage =
                result['message'] ?? 'Erreur inconnue lors de la modification';
          });
        }
      }
    } catch (e) {
      // Vérifier si le widget est toujours monté avant de mettre à jour l'état
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Erreur lors de la modification: ${e.toString()}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final useWidth = widget.width ?? MediaQuery.of(context).size.width * 0.7;

    // Formatteur de nombre pour afficher les décimales
    final formateurNombre = NumberFormat("#,##0.00", "fr_FR");

    return AnimatedBuilder(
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
              child: Container(
                color: Colors.white,
                child: child,
              ),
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
                  child: Text(
                    'Modifier la vente ${widget.vente.idVente}',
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

          // Message d'erreur s'il y en a un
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
                    child: Text(
                      _errorMessage,
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                  ),
                ],
              ),
            ),

          // Indicateur de chargement
          if (_isLoading)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.blue.shade50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFFFFA500)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Traitement en cours...',
                    style: TextStyle(color: AppColors.orange),
                  ),
                ],
              ),
            ),

          // Contenu du panier
          Expanded(
            child: Container(
              color: Colors.grey[50],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Information générale de la vente
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Date et vendeur
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              size: 16,
                              color: AppColors.gris,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Date: ${DateFormat('dd/MM/yyyy à HH:mm').format(widget.vente.date)}',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.person,
                              size: 16,
                              color: AppColors.gris,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Vendeur: ${widget.vente.nomVendeur}',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Barre de titre pour les produits
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    color: Colors.grey[100],
                    child: Row(
                      children: [
                        const Text(
                          'Produits',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.gris,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.orange.withOpacity(0.3)),
                          ),
                          child: Text(
                            '${_produits.length}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Liste des produits
                  Expanded(
                    child: _produits.isEmpty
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
                                  'Aucun produit dans cette vente',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _produits.length,
                            itemBuilder: (context, index) {
                              return ModelProduitPanier(
                                produit: _produits[index],
                                onQuantityChanged: _updateProductQuantity,
                                onRemove: _removeProduct,
                              );
                            },
                          ),
                  ),

                  // Récapitulatif de paiement
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Récapitulatif de paiement',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.gris,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Total de la vente avec format décimal
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.gris,
                              ),
                            ),
                            Text(
                              '${formateurNombre.format(_totalVente)} FCFA',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Montant versé avec TextField qui accepte les décimaux
                        Row(
                          children: [
                            const Text(
                              'Montant versé:',
                              style: TextStyle(
                                color: AppColors.gris,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TextField(
                                controller: _montantVerseController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  suffixText: 'FCFA',
                                  suffixStyle: TextStyle(
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  hintText: 'Ex: 1000,50',
                                ),
                                // Filtre d'entrée pour les nombres décimaux
                                inputFormatters: [
                                  // Permet seulement des nombres avec une virgule comme séparateur décimal
                                  TextInputFormatter.withFunction(
                                      (oldValue, newValue) {
                                    // Accepte des formats comme "1234", "1234,5", "1234,56"
                                    if (newValue.text.isEmpty) {
                                      return newValue;
                                    }

                                    // Vérifie si la nouvelle valeur correspond à un format valide de nombre décimal
                                    if (RegExp(r'^[0-9]*[,]?[0-9]*$')
                                        .hasMatch(newValue.text)) {
                                      return newValue;
                                    }

                                    return oldValue;
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Monnaie à rendre avec format décimal
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Monnaie à rendre:',
                              style: TextStyle(
                                color: AppColors.gris,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: _monnaie > 0
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _monnaie > 0
                                      ? Colors.green.withOpacity(0.5)
                                      : Colors.grey[300]!,
                                ),
                              ),
                              child: Text(
                                '${formateurNombre.format(_monnaie)} FCFA',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _monnaie > 0
                                      ? Colors.green
                                      : Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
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
                      side: BorderSide(color: AppColors.gris),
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
                  child: SafeActionButtons.custom(
                    text: 'MODIFIER',
                    onPressed: () async => _saveModifications(),
                    color: AppColors.orange,
                    processingText: 'En cours...',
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
    );
  }
}
