import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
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
    this.onRefresh,
    required this.totalVente,
  }) : super(key: key);

  @override
  State<ModelPanierVente> createState() => ModelPanierVenteState();
}

class ModelPanierVenteState extends State<ModelPanierVente> {
  double _totalVente = 0;
  double _montantVerse = 0;
  double _monnaie = 0;

  final TextEditingController _montantVerseController = TextEditingController();

  final ClientService _clientService = ClientService();
  Client? _clientSelectionne;
  List<Client> _clientsDisponibles = [];
  bool _isLoadingClients = false;
  final TextEditingController _searchClientController = TextEditingController();
  bool _associerClient = false;

  @override
  void initState() {
    super.initState();
    _calculerTotalVente();
    _montantVerseController.addListener(_updateMontantVerse);

    // Charger les clients seulement si idMagasin est valide
    if (widget.idMagasin.isNotEmpty) {
      _chargerClients();
    }
  }

  @override
  void didUpdateWidget(ModelPanierVente oldWidget) {
    super.didUpdateWidget(oldWidget);
    _calculerTotalVente();

    // Charger les clients si idMagasin vient de devenir disponible
    if (oldWidget.idMagasin != widget.idMagasin &&
        widget.idMagasin.isNotEmpty &&
        _clientsDisponibles.isEmpty) {
      _chargerClients();
    }
  }

  @override
  void dispose() {
    _montantVerseController.removeListener(_updateMontantVerse);
    _montantVerseController.dispose();
    _searchClientController.dispose();
    super.dispose();
  }

  Future<void> _chargerClients() async {
    setState(() {
      _isLoadingClients = true;
    });

    try {
      final clients = await _clientService.getClientsActifsParMagasin(
        widget.idMagasin,
      );
      if (mounted) {
        setState(() {
          _clientsDisponibles = clients;
          _isLoadingClients = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des clients: $e');
      if (mounted) {
        setState(() {
          _isLoadingClients = false;
        });
      }
    }
  }

  List<Client> _rechercherClients(String query) {
    if (query.isEmpty) {
      return _clientsDisponibles;
    }

    final queryLower = query.toLowerCase();
    return _clientsDisponibles.where((client) {
      return client.nomClient.toLowerCase().contains(queryLower) ||
          client.contact.toLowerCase().contains(queryLower);
    }).toList();
  }

  void refresh() {
    _calculerTotalVente();
    if (mounted) setState(() {});
  }

  void _updateMontantVerse() {
    if (_montantVerseController.text.isNotEmpty) {
      try {
        final textModified = _montantVerseController.text.replaceAll(',', '.');
        final nouveauMontant = double.parse(textModified);
        if (nouveauMontant >= 0) {
          setState(() {
            _montantVerse = nouveauMontant;
            _calculerMonnaie();
          });
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez entrer un nombre décimal valide'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        _montantVerseController.text = '';
      }
    } else {
      setState(() {
        _montantVerse = 0;
        _calculerMonnaie();
      });
    }
  }

  void _calculerMonnaie() {
    _monnaie = _montantVerse - _totalVente;
    if (_monnaie < 0) {
      _monnaie = 0;
    }
  }

  void _calculerTotalVente() {
    final newTotal = widget.produits.fold(
      0.0,
      (sum, product) => sum + product.prixTotalProduit,
    );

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
              widget.produits.toList().forEach((p) {
                widget.onRemoveProduct(p);
              });
              refreshTotal();
            },
            child: const Text('VIDER', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // Dialogue moderne et optimisé pour la sélection de client
  void _afficherSelectionClient() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final clientsFiltres = _rechercherClients(
              _searchClientController.text,
            );

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 8,
              child: Container(
                width: MediaQuery.of(context).size.width * 0.85,
                constraints: const BoxConstraints(
                  maxHeight: 600,
                  maxWidth: 500,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // En-tête moderne
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.vert,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person_search,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Sélectionner un client',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),

                    // Champ de recherche
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        controller: _searchClientController,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Rechercher par nom ou téléphone...',
                          prefixIcon: Icon(Icons.search, color: AppColors.vert),
                          suffixIcon: _searchClientController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchClientController.clear();
                                    setStateDialog(() {});
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        onChanged: (value) {
                          setStateDialog(() {});
                        },
                      ),
                    ),

                    // Liste des clients
                    Expanded(
                      child: _isLoadingClients
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    color: AppColors.vert,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Chargement des clients...',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            )
                          : clientsFiltres.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.person_off_outlined,
                                    size: 64,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Aucun client trouvé',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              itemCount: clientsFiltres.length,
                              separatorBuilder: (context, index) =>
                                  Divider(height: 1, color: Colors.grey[300]),
                              itemBuilder: (context, index) {
                                final client = clientsFiltres[index];
                                final isSelected =
                                    _clientSelectionne?.idClient ==
                                    client.idClient;

                                return InkWell(
                                  onTap: () {
                                    setState(() {
                                      _clientSelectionne = client;
                                      _associerClient = true;
                                    });
                                    Navigator.of(dialogContext).pop();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.vert.withOpacity(0.1)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        // Avatar
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.vert
                                                : AppColors.vert.withOpacity(
                                                    0.2,
                                                  ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: Text(
                                              client.nomClient
                                                  .substring(0, 1)
                                                  .toUpperCase(),
                                              style: TextStyle(
                                                color: isSelected
                                                    ? Colors.white
                                                    : AppColors.vert,
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),

                                        // Informations client
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      client.nomClient,
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 15,
                                                        color: isSelected
                                                            ? AppColors.vert
                                                            : Colors.black87,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if (client.fidelise)
                                                    Container(
                                                      margin:
                                                          const EdgeInsets.only(
                                                            left: 6,
                                                          ),
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: Colors.amber
                                                            .withOpacity(0.2),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              4,
                                                            ),
                                                      ),
                                                      child: Row(
                                                        children: const [
                                                          Icon(
                                                            Icons.star,
                                                            size: 12,
                                                            color: Colors.amber,
                                                          ),
                                                          SizedBox(width: 2),
                                                          Text(
                                                            'Fidèle',
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  Colors.amber,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.phone,
                                                    size: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    client.contact,
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: Colors.grey[700],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${client.nombreAchats} achat${client.nombreAchats > 1 ? 's' : ''} • ${NumberFormat("#,##0", "fr_FR").format(client.montantTotalAchats)} FCFA',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Icône de sélection
                                        if (isSelected)
                                          Icon(
                                            Icons.check_circle,
                                            color: AppColors.vert,
                                            size: 24,
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),

                    // Actions du dialogue
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        border: Border(
                          top: BorderSide(color: Colors.grey[300]!),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _clientSelectionne = null;
                                  _associerClient = false;
                                });
                                Navigator.of(dialogContext).pop();
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                side: BorderSide(color: Colors.grey[400]!),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'AUCUN CLIENT',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                _chargerClients();
                                setStateDialog(() {});
                              },
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text(
                                'ACTUALISER',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.vert,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _enregistrerVente() {
    if (widget.produits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Le panier est vide. Ajoutez des produits pour enregistrer une vente.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final nouvelleVente = Ventes(
      idVente: DateTime.now().millisecondsSinceEpoch.toString(),
      date: DateTime.now(),
      nomVendeur: widget.nomVendeur,
      idVendeur: widget.idVendeur,
      idMagasin: widget.idMagasin,
      produits: List.from(widget.produits),
      totalVente: _totalVente,
      montantVerse: _montantVerse,
      monnaie: _monnaie,
      idClient: _associerClient && _clientSelectionne != null
          ? _clientSelectionne!.idClient
          : null,
      nomClient: _associerClient && _clientSelectionne != null
          ? _clientSelectionne!.nomClient
          : null,
      contactClient: _associerClient && _clientSelectionne != null
          ? _clientSelectionne!.contact
          : null,
      avecClient: _associerClient && _clientSelectionne != null,
    );

    widget.onEnregistrerVente(nouvelleVente);

    setState(() {
      _montantVerseController.text = '';
      _montantVerse = 0;
      _monnaie = 0;
      _clientSelectionne = null;
      _associerClient = false;
      _searchClientController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final formateurNombre = NumberFormat("#,##0.00", "fr_FR");

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // En-tête du panier
          Container(
            color: AppColors.orange,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Panier',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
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
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.remove_shopping_cart,
                        color: Colors.white,
                      ),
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

          // Liste des produits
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
                          refreshTotal();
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
                            refreshTotal();
                          },
                          onRemove: (product) {
                            widget.onRemoveProduct(product);
                            refreshTotal();
                          },
                        ),
                      );
                    },
                  ),
          ),

          // Section Client - VERSION COMPACTE
          if (_clientSelectionne != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.vert.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.vert.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.vert,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        _clientSelectionne!.nomClient
                            .substring(0, 1)
                            .toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _clientSelectionne!.nomClient,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_clientSelectionne!.fidelise)
                              Icon(Icons.star, size: 14, color: Colors.amber),
                          ],
                        ),
                        Text(
                          _clientSelectionne!.contact,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _afficherSelectionClient,
                    icon: const Icon(Icons.edit, size: 16),
                    tooltip: 'Modifier',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    color: AppColors.vert,
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _clientSelectionne = null;
                        _associerClient = false;
                      });
                    },
                    icon: const Icon(Icons.close, size: 16),
                    tooltip: 'Retirer',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    color: Colors.red,
                  ),
                ],
              ),
            ),

          // Récapitulatif de paiement
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bouton associer client (seulement si aucun client sélectionné)
                if (_clientSelectionne == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: _afficherSelectionClient,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppColors.vert.withOpacity(0.5),
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_add_outlined,
                              size: 18,
                              color: AppColors.vert,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Associer un client',
                              style: TextStyle(
                                color: AppColors.vert,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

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
                Row(
                  children: [
                    const Text(
                      'Montant versé:',
                      style: TextStyle(color: AppColors.gris, fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _montantVerseController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          suffixText: 'FCFA',
                          isDense: true,
                          hintText: 'Ex: 1000,50',
                        ),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Monnaie:',
                      style: TextStyle(color: AppColors.gris, fontSize: 13),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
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

          // Bouton d'enregistrement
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
                    content: Text('Erreur lors de l\'enregistrement: $error'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              onSuccess: () {
                // Les actions de succès sont déjà incluses dans _enregistrerVente
              },
            ),
          ),
        ],
      ),
    );
  }
}
