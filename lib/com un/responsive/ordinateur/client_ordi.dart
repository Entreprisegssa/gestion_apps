import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_client.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/ajouter_client_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/carte_fidelite_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/modifier_client.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/voir_client_ordi.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ClientOrdi extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;

  const ClientOrdi(
      {super.key, required this.magasinId, required this.userData});

  @override
  State<ClientOrdi> createState() => _ClientOrdiState();
}

class _ClientOrdiState extends State<ClientOrdi> with WidgetsBindingObserver {
  // Services
  final ClientService _clientService = ClientService();
  final ProfilService _profilService = ProfilService();

  // État des overlays
  bool _isEditingClient = false;
  bool _isViewingClient = false;
  OverlayEntry? _overlayEntry;
  OverlayEntry? _viewOverlayEntry;

  // Recherche et filtres
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  // Ajoutez cette variable d'état à la classe _ClientOrdiState
  bool _isProcessingAction = false;
  bool _isClosingOverlays = false;

  // État des données
  final ValueNotifier<List<Client>> _clientsNotifier =
      ValueNotifier<List<Client>>([]);
  final ValueNotifier<List<Client>> _topClientsNotifier =
      ValueNotifier<List<Client>>([]);
  bool _isLoading = true;

  // Autorisations
  bool _isAdmin = false;
  bool _isGerant = false;
  bool _isVendeur = false;
  bool _isControleur = false;
  bool _canModifyClient = false;
  Map<String, bool> _roleFlags = {};

  void _manageLoyaltyCard(Client client) {
    if (!_canManageClients()) {
      _afficherMessagePermission();
      return;
    }

    // Appeler le générateur de carte de fidélité
    LoyaltyCardGeneratorOrdi().showLoyaltyCardDialog(context, client);
  }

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
  // Remplacez la méthode _closeAllOverlays par cette version améliorée
  void _closeAllOverlays() {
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
    } catch (e) {
      print('Erreur lors de la fermeture des overlays: $e');
      // Réinitialiser quand même l'état
      if (mounted) {
        setState(() {
          _isEditingClient = false;
          _isViewingClient = false;
          _overlayEntry = null;
          _viewOverlayEntry = null;
        });
      }
    } finally {
      _isClosingOverlays = false;
    }
  }

  // Méthode centralisée pour rafraîchir toutes les données
 Future<void> _refreshAllData() async {
  // S'assurer que l'interface montre l'état de chargement
  if (mounted) {
    setState(() {
      _isLoading = true;
    });
  }

  try {
    // Exécuter les requêtes en parallèle
    await Future.wait([
      _fetchClients(),
      _loadClientRanking(),
    ]);
  } catch (e) {
    print('Erreur lors du rafraîchissement des données: $e');
  } finally {
    // Toujours marquer le chargement comme terminé
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }
}

  Future<void> _verifierRole() async {
  try {
    // S'assurer que l'interface montre l'état de chargement
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    var profilResult = await _profilService.getCurrentUserProfile();

    Map<String, bool> roleFlags = {};
    if (profilResult['success'] &&
        profilResult['data'] != null &&
        profilResult['data']['roleFlags'] != null) {
      roleFlags = Map<String, bool>.from(profilResult['data']['roleFlags']);
    } else {
      roleFlags = {
        'isAdmin': false,
        'isGerant': false,
        'isControleur': false,
        'isVendeur': false,
        'canModifyClient': false,
      };
    }

    if (mounted) {
      setState(() {
        _roleFlags = roleFlags;
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isControleur = _roleFlags['isControleur'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
        _isVendeur = _roleFlags['isVendeur'] ?? false;
        _canModifyClient = _roleFlags['canModifyClient'] ?? false;
      });
    }

    // Charger les données après avoir vérifié les rôles
    await _refreshAllData();
  } catch (e) {
    print('Erreur lors de la vérification des rôles: $e');
    // Charger les données même en cas d'erreur
    await _refreshAllData();
  }
  // NE PAS désactiver l'état de chargement ici, cela sera fait dans _refreshAllData
}

// Améliorez la méthode _afficherMessagePermission
  void _afficherMessagePermission() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Vous n\'avez pas les droits pour effectuer cette action'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  // Charger le classement des clients
  Future<void> _loadClientRanking() async {
    try {
      // Utiliser la méthode getTopClientsAvecRangParMagasin qui existe dans ClientService
      List<Map<String, dynamic>> topClientsAvecRang = await _clientService
          .getTopClientsAvecRangParMagasin(widget.magasinId, limit: 10);

      // Convertir le résultat en liste de clients
      List<Client> topClients = topClientsAvecRang.map((item) {
        // Extraire le client de l'élément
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
// 1. Modifiez la méthode _fetchClients pour toujours charger les clients du magasin courant
  Future<void> _fetchClients() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Toujours récupérer les clients du magasin courant, même pour les admins
      List<Client> clients =
          await _clientService.getClientsParMagasin(widget.magasinId);

      if (mounted) {
        setState(() {
          _clientsNotifier.value = clients;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors de la récupération des clients: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des clients: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Rechercher des clients
  // 2. Modifiez la méthode _searchClients de la même façon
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

  // Afficher le panneau de visualisation
  void _showViewClientPanel(Client client) {
    if (_isViewingClient) {
      _closeAllOverlays();
    }

    setState(() {
      _isViewingClient = true;
    });

    _viewOverlayEntry = OverlayEntry(
      builder: (context) => VisualiserClientOrdi(
        client: client,
        onAction: (action, updatedClient) {
          _handleClientAction(action, updatedClient);

          if (action == 'edit') {
            _closeAllOverlays();
            _showEditClientPanel(updatedClient);
          }
        },
        onClose: _closeAllOverlays,
      ),
    );

    Overlay.of(context).insert(_viewOverlayEntry!);
  }

  // Afficher le panneau d'édition

  void _showEditClientPanel(Client client) {
    if (!_canManageClients()) {
      _afficherMessagePermission();
      return;
    }

    if (_isEditingClient) {
      _closeAllOverlays();
    }

    setState(() {
      _isEditingClient = true;
    });

    // Déterminer le classement du client pour l'affichage
    final topClients = _topClientsNotifier.value;
    int? rank;

    if (topClients.isNotEmpty) {
      final index = topClients.indexWhere((c) => c.idClient == client.idClient);
      if (index != -1) {
        rank = index + 1;
      }
    }

    _overlayEntry = OverlayEntry(
      builder: (context) => ModifierClientOrdi(
        client: client,
        magasinId: widget.magasinId,
        rank: rank, // Maintenant ModifierClientOrdi accepte ce paramètre
        onModified: (updatedClient) {
          // Mettre à jour l'interface après modification
          _updateClientInLists(updatedClient);
          _closeAllOverlays();
        },
        onClose: _closeAllOverlays,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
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
  }

  // Remplacez la méthode _toggleClientStatus par cette version améliorée
  void _toggleClientStatus(Client client) {
    if (!_canManageClients()) {
      _afficherMessagePermission();
      return;
    }

    // Éviter les actions multiples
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

    final bool isActivating = !client.isActive;

    // Créer une copie du client pour éviter les problèmes d'actualisation
    final Client clientCopy = client.copyWith();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: Text(
          isActivating ? 'Activer le client' : 'Désactiver le client',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Container(
          width: MediaQuery.of(dialogContext).size.width * 0.6,
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête avec icône
              Center(
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: (isActivating ? Colors.green : Colors.red)
                        .withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isActivating
                        ? Icons.check_circle_outline
                        : Icons.do_not_disturb_alt,
                    color: isActivating ? Colors.green : Colors.red,
                    size: 40,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Message de confirmation
              Text(
                isActivating
                    ? 'Êtes-vous sûr de vouloir activer le client :'
                    : 'Êtes-vous sûr de vouloir désactiver le client :',
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.gris,
                ),
              ),

              const SizedBox(height: 8),

              // Nom du client
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  clientCopy.nomClient,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.gris,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Informations du client
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(Icons.phone_android,
                              size: 16, color: Colors.orange),
                          const SizedBox(width: 8),
                          Text(
                            'Contact : ${clientCopy.contact}',
                            style: const TextStyle(color: AppColors.gris),
                          ),
                        ],
                      ),
                    ),
                    if (clientCopy.ville.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 16, color: Colors.orange),
                          const SizedBox(width: 8),
                          Text(
                            'Ville : ${clientCopy.ville}',
                            style: const TextStyle(color: AppColors.gris),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Message d'information
              Text(
                isActivating
                    ? 'Ce client sera à nouveau visible dans le système.'
                    : 'Ce client ne sera plus visible pour les utilisateurs mais pourra être réactivé ultérieurement.',
                style: TextStyle(
                  color: isActivating ? Colors.green : Colors.orange,
                  fontStyle: FontStyle.italic,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Bouton Annuler
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 10.0,
                    ),
                    backgroundColor: Colors.grey[200],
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

              // Bouton d'action
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Fermer la boîte de dialogue
                    Navigator.pop(dialogContext);

                    // Exécuter l'opération de changement de statut
                    _executeToggleStatus(clientCopy, isActivating);
                  },
                  icon: Icon(
                      isActivating
                          ? Icons.check_circle_outline
                          : Icons.do_not_disturb_alt,
                      color: Colors.white,
                      size: 18),
                  label: Text(
                    isActivating ? 'ACTIVER' : 'DÉSACTIVER',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isActivating ? Colors.green : Colors.red,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 10.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
      ),
    );
  }

// Ajoutez cette nouvelle méthode pour exécuter le changement de statut
  Future<void> _executeToggleStatus(Client client, bool newStatus) async {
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
        SnackBar(
          content: Text(newStatus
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
              return c.copyWith(isActive: newStatus);
            }
            return c;
          }).toList();
          _clientsNotifier.value = updatedClients;

          // Mise à jour de la liste des top clients
          final updatedTopClients = _topClientsNotifier.value.map((c) {
            if (c.idClient == client.idClient) {
              // Créer une nouvelle instance avec le statut mis à jour
              return c.copyWith(isActive: newStatus);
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
        newStatus,
      );

      // 4. Si un panneau est ouvert, le fermer
      if (_isViewingClient) {
        _closeAllOverlays();
      }

      // 5. Notification de succès
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newStatus
                ? '${client.nomClient} a été activé avec succès'
                : '${client.nomClient} a été désactivé avec succès'),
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

  // Confirmer la suppression d'un client
  // Remplacez la méthode _confirmDeleteClient par cette version améliorée
  void _confirmDeleteClient(Client client) {
    if (!_canManageClients()) {
      _afficherMessagePermission();
      return;
    }

    // Éviter les actions multiples simultanées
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
        content: Container(
          width: MediaQuery.of(dialogContext).size.width * 0.5,
          constraints: const BoxConstraints(maxWidth: 350),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icône d'avertissement
              Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_forever_outlined,
                    color: Colors.red,
                    size: 35,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Message de confirmation
              Text(
                'Êtes-vous sûr de vouloir supprimer ${clientCopy.nomClient} ?',
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.gris,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),

              // Avertissement
              const Text(
                'Cette action est irréversible. Toutes les données associées à ce client seront supprimées.',
                style: TextStyle(
                  color: Colors.red,
                  fontStyle: FontStyle.italic,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Bouton Annuler
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'ANNULER',
                    style: TextStyle(
                      color: AppColors.gris,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Bouton Supprimer
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Fermer d'abord la boîte de dialogue
                    Navigator.of(dialogContext).pop();
                    // Puis appeler la fonction de suppression avec la copie du client
                    _deleteClient(clientCopy);
                  },
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.white, size: 16),
                  label: const Text(
                    'SUPPRIMER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
      ),
    );
  }

// Remplacez la méthode _deleteClient par cette version améliorée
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
      // 1. Sauvegarder l'état actuel pour pouvoir le restaurer en cas d'erreur
      final List<Client> clientsAvantSuppression =
          List<Client>.from(_clientsNotifier.value);
      final List<Client> topClientsAvantSuppression =
          List<Client>.from(_topClientsNotifier.value);

      // 2. Mise à jour optimiste de l'interface utilisateur
      if (mounted) {
        setState(() {
          // Supprimer de la liste locale des clients
          final updatedClients = clientsAvantSuppression
              .where((c) => c.idClient != client.idClient)
              .toList();
          _clientsNotifier.value = updatedClients;

          // Supprimer du top clients si présent
          final updatedTopClients = topClientsAvantSuppression
              .where((c) => c.idClient != client.idClient)
              .toList();
          _topClientsNotifier.value = updatedTopClients;
        });
      }

      // 3. Effectuer la suppression en base de données
      bool success = await _clientService.supprimerClient(
        client.idMagasin,
        client.idClient!,
      );

      // 4. Gérer la réponse
      if (mounted) {
        if (success) {
          // Fermer le panneau de visualisation si ouvert
          _closeAllOverlays();

          // Notifier l'utilisateur
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${client.nomClient} a été supprimé'),
              backgroundColor: Colors.green,
              action: SnackBarAction(
                label: 'ACTUALISER',
                textColor: Colors.white,
                onPressed: _refreshAllData,
              ),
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

  // Enregistrer un nouveau client
  void _handleClientSaved(Map<String, dynamic> clientData) {
    // Créer un nouveau client
    final Client newClient = Client(
      idClient: clientData['idClient'],
      idMagasin: clientData['idMagasin'],
      nomMagasin: clientData['nomMagasin'],
      nomClient: clientData['nomClient'],
      contact: clientData['contact'],
      ville: clientData['ville'] ?? '',
      photoUrl: clientData['photoUrl'] ?? '',
      isActive: true,
      fidelise: clientData['fidelise'] ?? false,
      typeClient: clientData['typeClient'],
      nombreAchats: 0,
      montantTotalAchats: 0.0,
      derniereVisite: null,
      date: Timestamp.fromDate(DateTime.now()),
    );

    // Ajouter à la liste locale
    final clients = List<Client>.from(_clientsNotifier.value);
    clients.add(newClient);
    _clientsNotifier.value = clients;

    // Notifier l'utilisateur
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${newClient.nomClient} a été ajouté avec succès'),
        backgroundColor: Colors.green,
      ),
    );

    // Réinitialiser le formulaire et rafraîchir les données
    _refreshAllData();
  }

// Modifiez la méthode build dans la classe _ClientOrdiState
@override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: AppColors.blanc,
    body: Row(
      children: [
        // Partie gauche - Liste des clients (inchangée)
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: AppColors.vert.withOpacity(0.09),
                    spreadRadius: 5,
                    blurRadius: 2,
                    offset: const Offset(0, 0),
                  ),
                ],
                color: AppColors.gris.withOpacity(0.04),
                borderRadius: BorderRadius.circular(10),
              ),
              child: _buildClientsList(),
            ),
          ),
        ),

        // Partie droite - Formulaire d'ajout ou message de restriction
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.09),
                      spreadRadius: 5,
                      blurRadius: 2,
                      offset: const Offset(0, 0),
                    ),
                  ],
                  color: AppColors.gris.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(10),
                ),
                // Utilisez un widget conditionnel qui affiche uniquement le chargement
                // pendant l'initialisation
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(color: AppColors.vert),
                      )
                    : _canManageClients()
                        ? FormulaireAjoutClient(
                            onClientSaved: _handleClientSaved,
                            magasinId: widget.magasinId,
                          )
                        : _buildNoPermissionsView(),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

  // Affichage lorsque l'utilisateur n'a pas les permissions
  Widget _buildNoPermissionsView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Vous n\'avez pas les permissions nécessaires pour gérer les clients',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  // Construire la liste des clients
  Widget _buildClientsList() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            CircularProgressIndicator(color: AppColors.vert),
            SizedBox(height: 16),
            Text('Chargement des clients...',
                style: TextStyle(color: AppColors.gris)),
          ],
        ),
      );
    }

    return Column(
      children: [
        // En-tête avec titre
        _buildClientListHeader(),

        // Champ de recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ModelChampsDeRecherche(
            controller: _searchController,
            hintText: 'Rechercher un client...',
            onChanged: (value) {
              _searchClients(value);
            },
          ),
        ),

        // Filtres pour les clients
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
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

        // Ajouter un en-tête indiquant le magasin courant (seulement visible pour les admins)
        if (_isAdmin)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _buildMagasinHeader(),
          ),

        // Classement des meilleurs clients
        ValueListenableBuilder<List<Client>>(
          valueListenable: _topClientsNotifier,
          builder: (context, topClients, _) {
            if (topClients.isEmpty) return const SizedBox.shrink();

            return _buildTopClientsSection(topClients);
          },
        ),

        // Liste des clients
        Expanded(
          child: ValueListenableBuilder<List<Client>>(
            valueListenable: _clientsNotifier,
            builder: (context, _, __) {
              final filteredClients = _getFilteredClients();

              if (filteredClients.isEmpty) {
                return _buildEmptyState();
              }

              return _buildClientListView(filteredClients);
            },
          ),
        ),
      ],
    );
  }

  // En-tête de la liste des clients
  Widget _buildClientListHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          const Text(
            'GESTION DES CLIENTS',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.gris,
            ),
          ),
          const Spacer(),

          // Compteur de clients
          ValueListenableBuilder<List<Client>>(
            valueListenable: _clientsNotifier,
            builder: (context, _, __) {
              final count = _getFilteredClients().length;

              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$count clients',
                  style: const TextStyle(
                    color: AppColors.vert,
                    fontWeight: FontWeight.bold,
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
        ],
      ),
    );
  }

  // Section des meilleurs clients
  Widget _buildTopClientsSection(List<Client> topClients) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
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
                Icon(Icons.star, size: 16, color: Colors.amber.shade700),
                const SizedBox(width: 8),
                Text(
                  'TOP CLIENTS', // Supprimez la mention (Global) ou (Magasin)
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade800,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                // Ajouter le nom du magasin pour plus de clarté
                Text(
                  widget.userData['nomMagasin'] ?? '',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Colors.amber.shade800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (int i = 0; i < 3 && i < topClients.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _buildTopClientBadge(topClients[i], i + 1),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMagasinHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.vert.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.store, size: 18, color: AppColors.vert),
          const SizedBox(width: 8),
          Text(
            'Magasin: ${widget.userData['nomMagasin'] ?? 'Non défini'}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.vert,
              fontSize: 14,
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
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: rankColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: rankColor.withOpacity(0.5)),
      ),
      child: Column(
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
                  fontSize: 12,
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

  // Vue de la liste des clients
  Widget _buildClientListView(List<Client> clients) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: clients.length,
      itemBuilder: (context, index) {
        final client = clients[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ModelClientWidget(
            client: client,
            classement: _topClientsNotifier.value.contains(client)
                ? _topClientsNotifier.value.indexOf(client) + 1
                : null,
            onTap: () => _showViewClientPanel(client),
            onMenuTap: _canManageClients()
                ? (action) => _handleClientAction(action, client)
                : null,
            showMenu: _canManageClients(),
            tooltip: 'Options client',
          ),
        );
      },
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
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun client trouvé',
            style: TextStyle(
              fontSize: 18,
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

          // Ajouter un bouton d'action si approprié
          if (_canManageClients() && _searchQuery.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: ElevatedButton.icon(
                onPressed: () {}, // Le formulaire est déjà visible à droite
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un client'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.vert,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
