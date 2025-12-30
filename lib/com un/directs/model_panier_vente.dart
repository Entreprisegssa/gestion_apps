import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_produit_panier.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class ModelPanierVente extends StatefulWidget {
  final List<ModelProduitVentes> produits;
  final Function(ModelProduitVentes) onAjoutProduit;
  final Function(ModelProduitVentes, num) onQuantityChanged;
  final Function(ModelProduitVentes) onRemoveProduct;
  final Function(Ventes) onEnregistrerVente;
  final String nomVendeur;
  final String idVendeur;
  final String idMagasin;
  final bool showCloseButton;
  final VoidCallback? onClose;
  final num totalVente;

  final VoidCallback? onRefresh;

  const ModelPanierVente({
    Key? key,
    required this.produits,
    required this.onAjoutProduit,
    required this.onQuantityChanged,
    required this.onRemoveProduct,
    required this.onEnregistrerVente,
    required this.nomVendeur,
    required this.idVendeur,
    required this.idMagasin,
    this.showCloseButton = false,
    this.onClose,
    // ... autres paramètres
    this.onRefresh,
    required this.totalVente,
  }) : super(key: key);

  @override
  State<ModelPanierVente> createState() => ModelPanierVenteState();
}

// Après (publique)
class ModelPanierVenteState extends State<ModelPanierVente> {
  double _totalVente = 0;
  double _montantVerse = 0;
  double _monnaie = 0;

  final TextEditingController _montantVerseController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _calculerTotalVente();
    _montantVerseController.addListener(_updateMontantVerse);
  }

  @override
  void didUpdateWidget(ModelPanierVente oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Recalculer systématiquement le total à chaque mise à jour du widget
    // pour s'assurer que le total est toujours à jour
    _calculerTotalVente();
  }

  @override
  void dispose() {
    _montantVerseController.removeListener(_updateMontantVerse);
    _montantVerseController.dispose();
    super.dispose();
  }

  void refresh() {
    _calculerTotalVente();
    if (mounted) setState(() {});
  }

  // Mettre à jour le montant versé avec support pour les nombres décimaux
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
        // Réinitialiser le champ si la valeur n'est pas valide
        _montantVerseController.text = '';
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

  // Modifiez la méthode de calcul pour utiliser des doubles
  void _calculerTotalVente() {
    final newTotal = widget.produits
        .fold(0.0, (sum, product) => sum + product.prixTotalProduit);

    if (newTotal != _totalVente) {
      setState(() {
        _totalVente = newTotal;
        _calculerMonnaie();
      });
    }
  }

  void refreshTotal() {
    _calculerTotalVente();
    if (mounted) setState(() {});
  }

  void _clearBasket() {
    if (widget.produits.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vider le panier'),
        content: const Text('Êtes-vous sûr de vouloir vider le panier ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ANNULER'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Nouvelle approche - suppression groupée
              widget.produits.toList().forEach((p) {
                widget.onRemoveProduct(p);
              });
              refreshTotal(); // Force le recalcul
            },
            child: const Text('VIDER', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // Enregistrer la vente
  void _enregistrerVente() {
    if (widget.produits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Le panier est vide. Ajoutez des produits pour enregistrer une vente.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Créer une nouvelle vente en gardant les valeurs décimales
    final nouvelleVente = Ventes(
      idVente: DateTime.now()
          .millisecondsSinceEpoch
          .toString(), // Générer un ID unique
      date: DateTime.now(),
      nomVendeur: widget.nomVendeur,
      idVendeur: widget.idVendeur,
      idMagasin: widget.idMagasin,
      produits: List.from(widget.produits),
      totalVente: _totalVente, // Utiliser la valeur décimale directement
      montantVerse: _montantVerse, // Utiliser la valeur décimale directement
      monnaie: _monnaie, // Utiliser la valeur décimale directement
    );

    // Envoyer la vente via le callback
    widget.onEnregistrerVente(nouvelleVente);

    // Réinitialiser le montant versé et la monnaie
    setState(() {
      _montantVerseController.text = '';
      _montantVerse = 0;
      _monnaie = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Formatteur de nombre pour afficher les décimales
    final formateurNombre = NumberFormat("#,##0.00", "fr_FR");

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête du panier réorganisé (titre à gauche, nombre au milieu, icône à droite)
          Container(
            color: AppColors.orange,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Titre "Panier" à gauche
                const Text(
                  'Panier',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                // Nombre de produits au milieu (cercle blanc avec nombre orange)
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${widget.produits.length}',
                      style: TextStyle(
                        color: AppColors.orange,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // Icône vider panier à droite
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
                    if (widget.showCloseButton && widget.onClose != null)
                      const SizedBox(width: 10),
                    if (widget.showCloseButton && widget.onClose != null)
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: widget.onClose,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Remplacez ce code:
          Expanded(
            child: widget.produits.isEmpty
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
                          'Votre panier est vide',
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
                    itemCount: widget.produits.length,
                    // Dans ModelProduitPanier (ou directement dans le ListView.builder)
                    itemBuilder: (context, index) {
                      final produit = widget.produits[index];
                      return Dismissible(
                        key: Key(produit.idProduit),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (direction) {
                          widget.onRemoveProduct(produit);
                          refreshTotal(); // Force le recalcul
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${produit.nomProduit} supprimé'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        },
                        child: ModelProduitPanier(
                          produit: produit,
                          onQuantityChanged: (product, newQty) {
                            widget.onQuantityChanged(product, newQty);
                            refreshTotal(); // Force le recalcul
                          },
                          onRemove: (product) {
                            widget.onRemoveProduct(product);
                            refreshTotal(); // Force le recalcul
                          },
                        ),
                      );
                    },
                  ),
          ),

          // Récapitulatif de paiement (version compacte)
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ligne 1: Total de la vente avec format décimal
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${formateurNombre.format(widget.totalVente)} FCFA',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.orange,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Ligne 2: Montant versé avec TextField compact
                Row(
                  children: [
                    const Text(
                      'Montant versé:',
                      style: TextStyle(
                        color: AppColors.gris,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _montantVerseController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          suffixText: 'FCFA',
                          isDense: true,
                          // Ajouter un hint texte pour montrer le format attendu
                          hintText: 'Ex: 1000,50',
                        ),
                        style: const TextStyle(fontSize: 14),
                        // Filtre d'entrée pour accepter les nombres décimaux avec virgule
                        inputFormatters: [
                          // Import nécessaire: import 'package:flutter/services.dart';
                          // FilteringTextInputFormatter.allow(RegExp(r'^\d+[,]?\d{0,2}$')),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Ligne 3: Monnaie à rendre (version compacte) avec format décimal
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Monnaie:',
                      style: TextStyle(
                        color: AppColors.gris,
                        fontSize: 13,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _monnaie > 0
                            ? Colors.green.withOpacity(0.1)
                            : Colors.grey[100],
                        borderRadius: BorderRadius.circular(6),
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
                          color: _monnaie > 0 ? Colors.green : Colors.grey[700],
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bouton d'enregistrement (légèrement plus compact)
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
            child: SafeActionButtons.custom(
              text: 'ENREGISTRER LA VENTE',
              onPressed: () async => _enregistrerVente(),
              color: AppColors.orange,
              processingText: 'En cours...',
              icon: Icons.save,
              height: 36,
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
          ),
        ],
      ),
    );
  }
}
