import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_vente.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_produit_panier.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class PanierModifierVentes extends StatefulWidget {
  final Ventes vente;
  final Function(Ventes) onVenteModified;
  final VoidCallback onClose;
  final double? width;
  final Map<String, dynamic> userData;
  final String magasinId;

  const PanierModifierVentes({
    Key? key,
    required this.vente,
    required this.onVenteModified,
    required this.onClose,
    this.width,
    required this.userData,
    required this.magasinId,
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

  final ServiceVente _serviceVente = ServiceVente();
  final ClientService _clientService = ClientService();

  Client? _clientSelectionne;
  List<Client> _clientsDisponibles = [];
  bool _isLoadingClients = false;
  final TextEditingController _searchClientController = TextEditingController();
  bool _associerClient = false;

  late BuildContext _safeContext;

  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _safeContext = context;
  }

  void _closePanel() {
    if (_animationController.isAnimating) {
      return;
    }

    _animationController.reverse().then((_) {
      if (mounted) {
        widget.onClose();
      }
    });
  }

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();

    _produits = List.from(widget.vente.produits);
    _totalVente = widget.vente.totalVente.toDouble();
    _montantVerse = widget.vente.montantVerse.toDouble();
    _monnaie = widget.vente.monnaie.toDouble();

    if (widget.vente.idClient != null && widget.vente.idClient!.isNotEmpty) {
      _associerClient = true;
      _chargerClientActuel();
    }

    _montantVerseController.text = _montantVerse.toString().replaceAll(
      '.',
      ',',
    );
    _montantVerseController.addListener(_updateMontantVerse);

    _chargerClients();
    _verifierPermissions();
  }

  Future<void> _chargerClientActuel() async {
    if (widget.vente.idClient == null || widget.vente.idClient!.isEmpty) {
      return;
    }

    try {
      final clients = await _clientService.getClientsParMagasin(
        widget.magasinId,
      );
      final clientTrouve = clients.firstWhere(
        (c) => c.idClient == widget.vente.idClient,
        orElse: () => Client(
          idClient: widget.vente.idClient,
          nomClient: widget.vente.nomClient ?? 'Client inconnu',
          contact: widget.vente.contactClient ?? '',
          idMagasin: widget.magasinId,
          nomMagasin: widget.userData['nomMagasin'] ?? '',
          typeClient: 'Particulier',
        ),
      );

      if (mounted) {
        setState(() {
          _clientSelectionne = clientTrouve;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement du client actuel: $e');
    }
  }

  Future<void> _chargerClients() async {
    setState(() {
      _isLoadingClients = true;
    });

    try {
      final clients = await _clientService.getClientsActifsParMagasin(
        widget.magasinId,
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

  void _verifierPermissions() {
    bool isGerant = false;
    bool isAdmin = false;
    bool isCreator = widget.vente.idVendeur == widget.userData['userId'];

    if (widget.userData.containsKey('role') &&
        widget.userData['role'] is List) {
      List<dynamic> roles = widget.userData['role'];
      isGerant =
          roles.length >= 3 &&
          roles.contains("Peut vendre") &&
          roles.contains("Peut gérer les entrée en stock") &&
          roles.contains("Peut gérer les transferts de produits");
    }

    isAdmin = widget.userData['isAdmin'] == true;

    if (!isGerant && !isAdmin && !isCreator) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Vous n\'avez pas les permissions nécessaires pour modifier cette vente.';
        });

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
    _searchClientController.dispose();
    super.dispose();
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

  void _updateProductQuantity(ModelProduitVentes produit, num newQuantity) {
    setState(() {
      final index = _produits.indexWhere(
        (p) => p.idProduit == produit.idProduit,
      );
      if (index != -1) {
        _produits[index].qteProduit = newQuantity;
        _produits[index].prixTotalProduit = newQuantity * produit.prixVente;
        _recalculerTotalVente();
        _calculerMonnaie();
      }
    });
  }

  void _removeProduct(ModelProduitVentes produit) {
    setState(() {
      _produits.removeWhere((p) => p.idProduit == produit.idProduit);
      _recalculerTotalVente();
      _calculerMonnaie();
    });
  }

  void _recalculerTotalVente() {
    _totalVente = _produits.fold(
      0.0,
      (sum, product) => sum + product.prixTotalProduit,
    );
  }

  Future<void> _saveModifications() async {
    final BuildContext contextSafe = context;

    if (_produits.isEmpty) {
      setState(() {
        _errorMessage = 'Une vente doit contenir au moins un produit';
      });
      return;
    }

    if (_montantVerse < _totalVente) {
      setState(() {
        _errorMessage = 'Le montant versé est insuffisant';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      for (int i = 0; i < _produits.length; i++) {
        if (_produits[i].prixVente == null) {
          throw Exception(
            'Prix de vente non défini pour ${_produits[i].nomProduit}',
          );
        }
        if (_produits[i].qteProduit == null) {
          throw Exception(
            'Quantité non définie pour ${_produits[i].nomProduit}',
          );
        }
        if (_produits[i].prixTotalProduit == null) {
          _produits[i].prixTotalProduit =
              _produits[i].prixVente * _produits[i].qteProduit;
        }
      }

      final double montantVerseValue = _montantVerse;

      final venteModifiee = Ventes(
        idVente: widget.vente.idVente,
        date: widget.vente.date,
        nomVendeur: widget.vente.nomVendeur,
        idMagasin: widget.vente.idMagasin,
        produits: _produits,
        totalVente: _totalVente,
        montantVerse: montantVerseValue,
        monnaie: _monnaie,
        idVendeur: widget.vente.idVendeur,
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

      final result = await _serviceVente.modifierVente(
        venteId: widget.vente.idVente,
        magasinId: widget.magasinId,
        nouveauxProduits: _produits,
        montantVerse: montantVerseValue,
        userData: widget.userData,
        idClient: _associerClient && _clientSelectionne != null
            ? _clientSelectionne!.idClient
            : null,
        nomClient: _associerClient && _clientSelectionne != null
            ? _clientSelectionne!.nomClient
            : null,
        contactClient: _associerClient && _clientSelectionne != null
            ? _clientSelectionne!.contact
            : null,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (result['success']) {
          widget.onVenteModified(venteModifiee);
          _closePanel();
        } else {
          setState(() {
            _errorMessage =
                result['message'] ?? 'Erreur inconnue lors de la modification';
          });
        }
      }
    } catch (e) {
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

          // Message d'erreur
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
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFFFFA500),
                      ),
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

                  // Section Client - VERSION COMPACTE
                  if (_clientSelectionne != null)
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.vert.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.vert.withOpacity(0.3),
                        ),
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
                                      Icon(
                                        Icons.star,
                                        size: 14,
                                        color: Colors.amber,
                                      ),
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

                  // Barre de titre pour les produits
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    color: Colors.grey[100],
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Produits',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.gris,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.orange.withOpacity(0.3),
                                ),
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
                        // Bouton associer client (seulement si aucun client sélectionné)
                        if (_clientSelectionne == null)
                          InkWell(
                            onTap: _afficherSelectionClient,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppColors.vert.withOpacity(0.5),
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.person_add_outlined,
                                    size: 14,
                                    color: AppColors.vert,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Associer un client',
                                    style: TextStyle(
                                      color: AppColors.vert,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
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

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            const Text(
                              'Montant versé:',
                              style: TextStyle(
                                color: AppColors.gris,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _montantVerseController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  suffixText: 'FCFA',
                                  isDense: true,
                                  hintText: 'Ex: 1000,50',
                                ),
                                inputFormatters: [
                                  TextInputFormatter.withFunction((
                                    oldValue,
                                    newValue,
                                  ) {
                                    if (newValue.text.isEmpty) {
                                      return newValue;
                                    }

                                    if (RegExp(
                                      r'^[0-9]*[,]?[0-9]*$',
                                    ).hasMatch(newValue.text)) {
                                      return newValue;
                                    }

                                    return oldValue;
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Monnaie à rendre:',
                              style: TextStyle(
                                color: AppColors.gris,
                                fontSize: 13,
                              ),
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
                                  fontSize: 13,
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
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
                          content: Text(
                            'Erreur lors de la modification: $error',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    },
                    onSuccess: () {},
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
