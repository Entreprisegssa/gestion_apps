import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_client_phone.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/ajouter_client_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/carte_fidelite_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/modifier_client_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/voir_client_phone.dart';

import 'package:gestion_apps/variable/couleur.dart';

class ClientPhone extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const ClientPhone(
      {super.key, required this.magasinId, required this.userData});

  @override
  State<ClientPhone> createState() => _ClientPhoneState();
}

class _ClientPhoneState extends State<ClientPhone> with WidgetsBindingObserver {
  // Services
  // Services
  final ClientService _clientService = ClientService();
  final ProfilService _profilService = ProfilService();

  // État des overlays
  bool _isEditingClient = false;
  bool _isViewingClient = false;
  OverlayEntry? _overlayEntry;
  OverlayEntry? _viewOverlayEntry;
  bool _isClosingOverlays = false;

  // Recherche et filtres
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  // État des données
  final ValueNotifier<List<Client>> _clientsNotifier =
      ValueNotifier<List<Client>>([]);
  final ValueNotifier<List<Client>> _topClientsNotifier =
      ValueNotifier<List<Client>>([]);
  bool _isLoading = true;

  // Pour éviter les opérations multiples
  bool _isProcessingAction = false;

  // Autorisations
  bool _isAdmin = false;
  bool _isGerant = false;
  bool _isVendeur = false;
  bool _isControleur = false;
  bool _canModifyClient = false;
  Map<String, bool> _roleFlags = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _verifierRole();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAllData();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _closeAllOverlays();
    super.dispose();
  }

// Méthode centralisée pour fermer tous les overlays

  // Méthode sécurisée pour fermer les overlays
  Future<void> _closeAllOverlays() async {
    // Éviter les appels multiples
    if (_isClosingOverlays) return;

    _isClosingOverlays = true;

    try {
      // Fermer les overlays de façon sécurisée
      if (_overlayEntry != null) {
        try {
          _overlayEntry!.remove();
        } catch (e) {
          print('Erreur lors de la suppression de l\'overlay: $e');
        } finally {
          _overlayEntry = null;
        }
      }

      if (_viewOverlayEntry != null) {
        try {
          _viewOverlayEntry!.remove();
        } catch (e) {
          print('Erreur lors de la suppression du view overlay: $e');
        } finally {
          _viewOverlayEntry = null;
        }
      }

      // Mettre à jour l'état de façon sécurisée
      if (mounted) {
        setState(() {
          _isEditingClient = false;
          _isViewingClient = false;
        });
      }
    } finally {
      _isClosingOverlays = false;
    }
  }

// Méthode centralisée pour rafraîchir toutes les données
  Future<void> _refreshAllData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Exécuter les requêtes en parallèle
      await Future.wait([
        _fetchClients(),
        _loadClientRanking(),
      ]);
    } catch (e) {
      print('Erreur lors du rafraîchissement des données: $e');
      // Afficher un message d'erreur à l'utilisateur
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du rafraîchissement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

// Vérifier les permissions de l'utilisateur
  Future<void> _verifierRole() async {
    try {
      var profilResult = await _profilService.getCurrentUserProfile();

      if (profilResult['success'] &&
          profilResult['data'] != null &&
          profilResult['data']['roleFlags'] != null) {
        _roleFlags = Map<String, bool>.from(profilResult['data']['roleFlags']);
      } else {
        _roleFlags = {
          'isAdmin': false,
          'isGerant': false,
          'isControleur': false,
          'isVendeur': false,
          'canModifyClient': false,
        };
      }

      if (mounted) {
        setState(() {
          _isAdmin = _roleFlags['isAdmin'] ?? false;
          _isControleur = _roleFlags['isControleur'] ?? false;
          _isGerant = _roleFlags['isGerant'] ?? false;
          _isVendeur = _roleFlags['isVendeur'] ?? false;
          _canModifyClient = _roleFlags['canModifyClient'] ?? false;
        });
      }

      // Charger les données après avoir vérifié les rôles
      _refreshAllData();
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      // Charger les données même en cas d'erreur
      _refreshAllData();
    }
  }
// Charger le classement des clients

  // Charger le classement des clients
  Future<void> _loadClientRanking() async {
    try {
      List<Map<String, dynamic>> topClientsAvecRang = await _clientService
          .getTopClientsAvecRangParMagasin(widget.magasinId, limit: 5);

      List<Client> topClients = topClientsAvecRang.map((item) {
        return item['client'] as Client;
      }).toList();

      if (mounted) {
        setState(() {
          _topClientsNotifier.value = topClients;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement du classement des clients: $e');
    }
  }

  // Récupérer la liste des clients
  // Récupérer la liste des clients
  Future<void> _fetchClients() async {
    if (!mounted) return;

    try {
      // Toujours récupérer les clients du magasin courant
      List<Client> clients =
          await _clientService.getClientsParMagasin(widget.magasinId);

      if (!mounted) return; // Vérifier à nouveau après l'opération asynchrone

      setState(() {
        _clientsNotifier.value = clients;
      });
    } catch (e) {
      print('Erreur lors de la récupération des clients: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des clients: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      // En cas d'erreur, conserver la liste actuelle
      // mais pas les marqueurs de chargement
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _searchClients(String query) async {
    if (query.isEmpty) {
      _fetchClients();
      return;
    }

    setState(() {
      _isLoading = true;
      _searchQuery = query;
    });

    try {
      // Toujours rechercher dans le magasin courant
      List<Client> clients = await _clientService.rechercherClientParMagasin(
          widget.magasinId, query);

      if (mounted) {
        setState(() {
          _clientsNotifier.value = clients;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors de la recherche des clients: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

// Obtenir la liste filtrée des clients
  List<Client> _getFilteredClients() {
    final clients = _clientsNotifier.value;

    switch (_selectedFilter) {
      case 'Actifs':
        return clients.where((client) => client.isActive).toList();
      case 'Inactifs':
        return clients.where((client) => !client.isActive).toList();
      case 'Fidèles':
        return clients.where((client) => client.fidelise).toList();
      case 'Non fidèles':
        return clients.where((client) => !client.fidelise).toList();
      default:
        return clients;
    }
  }

// Vérifier si l'utilisateur peut gérer les clients
  bool _canManageClients() {
    return _isAdmin || _isGerant || _isVendeur || _canModifyClient;
  }

// Afficher un message de permission
  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Vous n\'avez pas les droits pour effectuer cette action'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }

// Afficher le panneau de visualisation (adapté pour mobile)
  void _showViewClientPanel(Client client) {
    // Pour mobile, utiliser le bottom sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return VoirClientPhone(
          client: client,
          onAction: (action, updatedClient) {
            Navigator.pop(context); // Fermer la page de visualisation

            if (action == 'edit') {
              _showEditClientPanel(updatedClient);
            } else {
              _handleClientAction(action, updatedClient);
            }
          },
        );
      },
    );
  }

  void _showEditClientPanel(Client client) {
    if (!_canManageClients()) {
      _afficherMessagePermission();
      return;
    }

    // Déterminer le classement du client pour l'affichage
    final topClients = _topClientsNotifier.value;
    int? rank;

    if (topClients.isNotEmpty) {
      final index = topClients.indexWhere((c) => c.idClient == client.idClient);
      if (index != -1) {
        rank = index + 1;
      }
    }

    // Afficher le bottom sheet
    showModifierClientBottomSheet(
      context,
      client: client,
      onModified: (Client modifiedClient) {
        // Mettre à jour le client dans les listes
        _updateClientInLists(modifiedClient);
      },
      magasinId: widget.magasinId,
      rank: rank,
    );
  }

// Mettre à jour un client dans les listes
  void _updateClientInLists(Client updatedClient) {
    // Mettre à jour la liste principale
    final List<Client> clients = List<Client>.from(_clientsNotifier.value);
    final int index =
        clients.indexWhere((c) => c.idClient == updatedClient.idClient);

    if (index != -1) {
      clients[index] = updatedClient;
      _clientsNotifier.value = clients;
    }

    // Mettre à jour la liste des meilleurs clients si nécessaire
    final List<Client> topClients =
        List<Client>.from(_topClientsNotifier.value);
    final int topIndex =
        topClients.indexWhere((c) => c.idClient == updatedClient.idClient);

    if (topIndex != -1) {
      topClients[topIndex] = updatedClient;
      _topClientsNotifier.value = topClients;
    }

    // Rafraîchir l'interface
    setState(() {});
  }

  void _manageLoyaltyCard(Client client) {
    if (!_canManageClients()) {
      _afficherMessagePermission();
      return;
    }

    // Appeler le générateur de carte de fidélité pour mobile
    LoyaltyCardGeneratorMobile().showLoyaltyCardGenerator(context, client);
  }

// Gérer les actions du client
  void _handleClientAction(String action, Client client) {
    if (!_canManageClients() && action != 'view') {
      _afficherMessagePermission();
      return;
    }

    switch (action) {
      case 'view':
        _showViewClientPanel(client);
        break;
      case 'edit':
        _showEditClientPanel(client);
        break;
      case 'loyalty_card':
        _manageLoyaltyCard(client);
        break;
      case 'toggle_status':
        _toggleClientStatus(client);
        break;
      case 'delete':
        _confirmDeleteClient(client);
        break;
    }
  } // Changer le statut d'un client (actif/inactif)

  // Changer le statut d'un client (actif/inactif) - Version améliorée
  Future<void> _toggleClientStatus(Client client) async {
    // Éviter les opérations multiples
    if (_isProcessingAction) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Une opération est déjà en cours, veuillez patienter'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isProcessingAction = true;
      });
    }

    final bool isActivating = !client.isActive;

    // Notification de début
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isActivating
              ? 'Activation en cours...'
              : 'Désactivation en cours...'),
          duration: const Duration(seconds: 1),
        ),
      );
    }

    try {
      // 1. Sauvegarder l'état actuel pour pouvoir revenir en arrière si nécessaire
      final List<Client> clientsAvantChangement =
          List<Client>.from(_clientsNotifier.value);
      final List<Client> topClientsAvantChangement =
          List<Client>.from(_topClientsNotifier.value);

      // 2. Mise à jour optimiste de l'interface utilisateur
      if (mounted) {
        setState(() {
          // Mise à jour de la liste principale
          final updatedClients = _clientsNotifier.value.map((c) {
            if (c.idClient == client.idClient) {
              // Créer une nouvelle instance avec le statut mis à jour
              return c.copyWith(isActive: isActivating);
            }
            return c;
          }).toList();
          _clientsNotifier.value = updatedClients;

          // Mise à jour de la liste des top clients
          final updatedTopClients = _topClientsNotifier.value.map((c) {
            if (c.idClient == client.idClient) {
              // Créer une nouvelle instance avec le statut mis à jour
              return c.copyWith(isActive: isActivating);
            }
            return c;
          }).toList();
          _topClientsNotifier.value = updatedTopClients;
        });
      }

      // 3. Effectuer l'opération dans la base de données
      await _clientService.changerStatutClient(
        client.idMagasin,
        client.idClient!,
        isActivating,
      );

      // 4. Notification de succès
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isActivating
                ? '${client.nomClient} a été activé'
                : '${client.nomClient} a été désactivé'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Erreur lors de la mise à jour du statut: $e');

      // En cas d'erreur, restaurer l'état précédent
      if (mounted) {
        setState(() {
          // Restaurer les listes précédentes
          _clientsNotifier.value = List<Client>.from(_clientsNotifier.value);
          _topClientsNotifier.value =
              List<Client>.from(_topClientsNotifier.value);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour du statut: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // Important: toujours réinitialiser le flag quoi qu'il arrive
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  // Confirmer la suppression d'un client - Version améliorée
  void _confirmDeleteClient(Client client) {
    if (!_canManageClients()) {
      _afficherMessagePermission();
      return;
    }

    if (_isProcessingAction) {
      // Empêcher les actions multiples
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une opération est déjà en cours, veuillez patienter'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Créer une copie du client pour éviter les problèmes d'actualisation pendant le dialogue
    final Client clientCopy = client.copyWith();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Supprimer le client',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icône d'avertissement
            const Icon(
              Icons.delete_forever_outlined,
              color: Colors.red,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Êtes-vous sûr de vouloir supprimer ${clientCopy.nomClient} ?',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Cette action est irréversible.',
              style: TextStyle(
                color: Colors.red,
                fontStyle: FontStyle.italic,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('ANNULER'),
          ),
          ElevatedButton(
            onPressed: () {
              // Fermer d'abord la boîte de dialogue
              Navigator.of(dialogContext).pop();
              // Puis appeler la fonction de suppression
              _deleteClient(clientCopy);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text(
              'SUPPRIMER',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

// Effectuer la suppression d'un client
  // Méthode améliorée pour supprimer un client
  Future<void> _deleteClient(Client client) async {
    // Éviter les opérations multiples
    if (_isProcessingAction) {
      return;
    }

    if (mounted) {
      setState(() {
        _isProcessingAction = true;
      });
    }

    // Notification de début
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Suppression en cours...'),
          duration: Duration(seconds: 1),
        ),
      );
    }

    try {
      // 1. Obtenir une copie locale des clients avant la suppression
      final List<Client> clientsAvantSuppression =
          List<Client>.from(_clientsNotifier.value);
      final List<Client> topClientsAvantSuppression =
          List<Client>.from(_topClientsNotifier.value);

      // 2. Préparer l'état local pour la suppression (optimiste UI update)
      final updatedClients = clientsAvantSuppression
          .where((c) => c.idClient != client.idClient)
          .toList();
      final updatedTopClients = topClientsAvantSuppression
          .where((c) => c.idClient != client.idClient)
          .toList();

      // 3. Mise à jour optimiste de l'interface
      if (mounted) {
        setState(() {
          _clientsNotifier.value = updatedClients;
          _topClientsNotifier.value = updatedTopClients;
        });
      }

      // 4. Effectuer la suppression en base de données
      bool success = await _clientService.supprimerClient(
        client.idMagasin,
        client.idClient!,
      );

      // 5. Gérer la réponse
      if (mounted) {
        if (success) {
          // Succès - maintenir l'interface mise à jour
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${client.nomClient} a été supprimé'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Échec - restaurer l'état précédent
          setState(() {
            _clientsNotifier.value = clientsAvantSuppression;
            _topClientsNotifier.value = topClientsAvantSuppression;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('La suppression a échoué'),
              backgroundColor: Colors.red,
            ),
          );
          throw Exception('Échec de la suppression');
        }
      }
    } catch (e) {
      print('Erreur lors de la suppression: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la suppression: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // Important: toujours réinitialiser le flag quoi qu'il arrive
      if (mounted) {
        setState(() {
          _isProcessingAction = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      appBar: AppBar(
        title: const Text(
          'CLIENTS',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        backgroundColor: AppColors.blanc,
        elevation: 1,
        actions: [
          // Compteur de clients
          ValueListenableBuilder<List<Client>>(
            valueListenable: _clientsNotifier,
            builder: (context, _, __) {
              final count = _getFilteredClients().length;
              return Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: AppColors.vert,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
          // Bouton de rafraîchissement
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.vert),
            tooltip: 'Rafraîchir la liste',
            onPressed: _refreshAllData,
          ),
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.vert),
            tooltip: 'Ajouter un client',
            onPressed: () {
              // Afficher le bottom sheet d'ajout de client
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (BuildContext context) {
                  return AjouterClientPhone(
                    onClientSaved: (clientData) {
                      // Callback pour quand un client est ajouté
                      final Map<String, dynamic> newClientData =
                          Map<String, dynamic>.from(clientData);
                      _refreshAllData(); // Rafraîchir pour inclure le nouveau client
                    },
                    magasinId: widget.magasinId,
                  );
                },
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ModelChampsDeRecherche(
              controller: _searchController,
              hintText: 'Rechercher un client...',
              onChanged: (value) {
                _searchClients(value);
              },
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Filtres pour les clients
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: ListeDesFiltres(
              options: const [
                'Tous',
                'Actifs',
                'Inactifs',
                'Fidèles',
                'Non fidèles'
              ],
              selectedOption: _selectedFilter,
              onOptionSelected: (filter) {
                setState(() {
                  _selectedFilter = filter;
                });
              },
            ),
          ),

          // Top clients (adapté pour téléphone)
          ValueListenableBuilder<List<Client>>(
            valueListenable: _topClientsNotifier,
            builder: (context, topClients, _) {
              if (topClients.isEmpty) return const SizedBox.shrink();

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.star,
                            size: 14, color: Colors.amber.shade700),
                        const SizedBox(width: 8),
                        Text(
                          'TOP CLIENTS',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Liste horizontale des top clients
                    SizedBox(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: topClients.length,
                        itemBuilder: (context, index) {
                          final client = topClients[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: _buildTopClientBadge(client, index + 1),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // Liste des clients
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.vert),
                  )
                : ValueListenableBuilder<List<Client>>(
                    valueListenable: _clientsNotifier,
                    builder: (context, _, __) {
                      final filteredClients = _getFilteredClients();

                      if (filteredClients.isEmpty) {
                        return _buildEmptyState();
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredClients.length,
                        itemBuilder: (context, index) {
                          final client = filteredClients[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ModelClientPhone(
                              client: client,
                              classement: _topClientsNotifier.value
                                      .contains(client)
                                  ? _topClientsNotifier.value.indexOf(client) +
                                      1
                                  : null,
                              onTap: () => _showViewClientPanel(client),
                              onMenuTap: _canManageClients()
                                  ? (action) =>
                                      _handleClientAction(action, client)
                                  : null,
                              showMenu: _canManageClients(),
                              tooltip: 'Options',
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

// Badge pour les top clients
  Widget _buildTopClientBadge(Client client, int rank) {
    Color rankColor;
    if (rank == 1) {
      rankColor = Colors.amber.shade600; // Or
    } else if (rank == 2) {
      rankColor = Colors.blueGrey.shade400; // Argent
    } else {
      rankColor = Colors.brown.shade400; // Bronze
    }

    return Container(
      width: 80,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: rankColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: rankColor.withOpacity(0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: rankColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            client.nomClient,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: rankColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          Text(
            '${client.nombreAchats} achats',
            style: TextStyle(
              color: rankColor.withOpacity(0.8),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

// État vide (aucun client trouvé)
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_off_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun client trouvé',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Essayez avec d\'autres termes de recherche'
                : 'Ajoutez des clients pour les voir ici',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
