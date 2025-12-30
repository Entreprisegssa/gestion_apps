// responsive/telephone/gestion magasin/gestion_magasin_phone.dar
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/firebasedata/magasin_service.dart';

import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20magasin/ajouter_magasin_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20magasin/list_magasin_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20magasin/magasin_notification_service_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20magasin/magasin_service_permission_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20magasin/modifier_magasin_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20magasin/suppression_magasin_phone.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionMagasinPhone extends StatefulWidget {
  const GestionMagasinPhone({super.key});

  @override
  State<GestionMagasinPhone> createState() => _GestionMagasinPhoneState();
}

class _GestionMagasinPhoneState extends State<GestionMagasinPhone> {
  // Contrôleur pour la recherche
  final TextEditingController _searchController = TextEditingController();

  // États pour les filtres et la recherche
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  // Instance de la base de données utilisateurs
  final DonneeUsers _dbUsers = DonneeUsers();

  // Instance de la base de données magasins
  final DonneesMagasins _dbMagasins = DonneesMagasins();

  // Instance de MagasinService pour les opérations
  final MagasinService _magasinService = MagasinService();

  // Contrôleur pour le formulaire
  final _magasinFormController = MagasinFormController();

  // Service de gestion des permissions
  final _permissionsService = MagasinPermissionsServicePhone();

  // Liste des magasins
  List<Magasin> _magasins = [];

  // État de chargement
  bool _isLoading = true;

  // Nombre total de magasins
  int _totalMagasins = 0;

  @override
  void initState() {
    super.initState();
    _verifierRole();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Charger les magasins de manière asynchrone
  Future<void> _loadMagasins() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Récupérer le nombre total de magasins
      final totalCount = await _dbMagasins.getNombreTotalAsync();

      // Récupérer tous les magasins
      final magasins = await _dbMagasins.getTousMagasinsAsync();

      setState(() {
        _magasins = magasins;
        _totalMagasins = totalCount;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur lors du chargement des établissements: $e');
      setState(() {
        _isLoading = false;
      });

      // Afficher un message d'erreur
      if (mounted) {
        MagasinNotificationsServicePhone.showErrorMessage(
            context, 'Erreur lors du chargement des établissements: $e');
      }
    }
  }

  // Vérifier le rôle de l'utilisateur et ses permissions
  void _verifierRole() async {
    await _permissionsService.verifierRole();
    // Charger les données une fois les rôles vérifiés
    _loadMagasins();
  }

  // Rechercher des magasins
  Future<void> _searchMagasins(String query) async {
    if (query.isNotEmpty) {
      final filteredMagasins = await _dbMagasins.rechercherMagasinsAsync(query);
      setState(() {
        _magasins = filteredMagasins;
      });
    } else {
      _loadMagasins();
    }
  }

  // Filtrer les magasins par type
  void _filterMagasins() async {
    if (_selectedFilter == 'Tous') {
      _loadMagasins();
      return;
    }

    // Mapping des anciens filtres vers les nouveaux types
    String typeToFilter = _selectedFilter;
    switch (_selectedFilter) {
      case 'Principal':
        typeToFilter = 'Magasin Principal';
        break;
      case 'Général':
        typeToFilter = 'Magasin Général';
        break;
      case 'Secondaire':
        typeToFilter = 'Magasin Secondaire';
        break;
      case 'Sous magasin':
        typeToFilter = 'Sous magasin';
        break;
      default:
        // Recherche flexible pour les anciens types
        // Recherche flexible pour les anciens types
        final allMagasins = await _dbMagasins.getTousMagasinsAsync();
        final filtered = allMagasins.where((m) {
          // Vérifier que m n'est pas null et est du bon type
          if (m is Magasin) {
            return m.type.toLowerCase().contains(_selectedFilter.toLowerCase());
          }
          return false;
        }).toList();
        setState(() {
          _magasins = filtered;
        });
        return;
    }

    try {
      final filteredMagasins =
          await _dbMagasins.getMagasinsParTypeAsync(typeToFilter);
      setState(() {
        _magasins = filteredMagasins;
      });
    } catch (e) {
      debugPrint('Erreur lors du filtrage: $e');
    }
  }

  // Gérer l'enregistrement d'un nouveau magasin
  void _handleMagasinSaved() async {
    await _loadMagasins();
    if (mounted) {
      MagasinNotificationsServicePhone.showSuccessMessage(
          context, 'Établissement créé avec succès');
    }
  }

  // Gérer les actions du menu
  void _handleMenuAction(Magasin magasin, String action) {
    switch (action) {
      case 'edit':
        if (_permissionsService.canEditStores) {
          _showModifierMagasin(magasin);
        } else {
          _permissionsService.afficherMessagePermission(context);
        }
        break;
      case 'block':
        if (_permissionsService.canEditStores) {
          _showDeleteMagasinConfirmation(magasin);
        } else {
          _permissionsService.afficherMessagePermission(context);
        }
        break;
      case 'activate':
        if (_permissionsService.canEditStores) {
          _reactiverMagasin(magasin);
        } else {
          _permissionsService.afficherMessagePermission(context);
        }
        break;
    }
  }

  // Réactiver un magasin
  Future<void> _reactiverMagasin(Magasin magasin) async {
    try {
      // await _magasinService.reactiverMagasin(magasin.id);

      MagasinNotificationsServicePhone.showSuccessMessage(context,
          '${_dbMagasins.getEtablissementLabel(magasin.type)} réactivé avec succès');
      _loadMagasins();
    } catch (e) {
      MagasinNotificationsServicePhone.showErrorMessage(
          context, 'Erreur lors de la réactivation: $e');
    }
  }

  // Afficher les détails d'un établissement (placeholder pour future implémentation)
  void _showMagasinDetails(Magasin magasin) {
    // TODO: Implémenter le widget de détails pour téléphone
    MagasinNotificationsServicePhone.showInfoMessage(
        context, 'Détails de ${magasin.nom}');
  }

  // Méthode de modification de magasin
  void _showModifierMagasin(Magasin magasin) {
    if (!_permissionsService.canEditStores) {
      _permissionsService.afficherMessagePermission(context);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (context) => ModifierMagasinPhone(
        magasin: magasin,
        onClose: () {},
        onModified: (magasinData) async {
          try {
            // Déboguer les données reçues
            debugPrint('DEBUG - données reçues pour mise à jour:');
            magasinData.forEach((key, value) {
              debugPrint('$key: $value (${value.runtimeType})');
            });

            // Extraire et valider les valeurs essentielles
            final id = magasinData['id'];

            // Listes d'utilisateurs à ajouter et retirer
            List<String> userIdsToAdd = [];
            if (magasinData.containsKey('userIdsToAdd') &&
                magasinData['userIdsToAdd'] != null) {
              userIdsToAdd = List<String>.from(magasinData['userIdsToAdd']);
            }

            List<String> userIdsToRemove = [];
            if (magasinData.containsKey('userIdsToRemove') &&
                magasinData['userIdsToRemove'] != null) {
              userIdsToRemove =
                  List<String>.from(magasinData['userIdsToRemove']);
            }

            // Préparer les données pour la mise à jour
            Map<String, dynamic> updateData = {
              'nom': magasinData['nom'] ?? '',
              'ville': magasinData['ville'] ?? '',
              'typeMagasin': magasinData['type'] ?? '',
              'image': magasinData['photoUrl'] ?? '',
              'employes': magasinData['employes'] ?? [],
              'nombreEmployes': magasinData['nombreEmployes'] ?? 0,
            };

            // Mettre à jour le magasin avec les données et les utilisateurs
            await _magasinService.updateMagasin(
              id,
              updateData,
              userIdsToAdd: userIdsToAdd,
              userIdsToRemove: userIdsToRemove,
            );

            // Forcer un rafraîchissement
            setState(() {
              _magasins = [];
              _isLoading = true;
            });

            // Attendre un délai pour s'assurer que Firebase a terminé
            await Future.delayed(const Duration(milliseconds: 500));

            // Recharger la liste des magasins
            await _loadMagasins();

            // Afficher une confirmation
            MagasinNotificationsServicePhone.showSuccessMessage(context,
                "Mise à jour de l'établissement ${updateData['nom']} effectuée");
          } catch (e) {
            debugPrint('Erreur lors de la mise à jour: $e');
            MagasinNotificationsServicePhone.showErrorMessage(
                context, "Erreur lors de la mise à jour: $e");
          }
        },
      ),
    );
  }

  // Fonction de confirmation de désactivation
  void _showDeleteMagasinConfirmation(Magasin magasin) {
    if (!_permissionsService.canEditStores) {
      _permissionsService.afficherMessagePermission(context);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => DeleteConfirmationDialogPhone(
        magasin: magasin,
        dbMagasins: _dbMagasins,
        onConfirm: () async {
          try {
            // Utiliser MagasinService pour désactiver le magasin
            await _magasinService.desactiverMagasin(magasin.id);

            final etablissementLabel =
                _dbMagasins.getEtablissementLabel(magasin.type);
            MagasinNotificationsServicePhone.showSuccessMessage(context,
                '$etablissementLabel ${magasin.nom} désactivé avec succès');
            await _loadMagasins();
          } catch (e) {
            MagasinNotificationsServicePhone.showErrorMessage(
                context, 'Erreur lors de la désactivation: $e');
          }
        },
      ),
    );
  }

  // Navigation vers l'écran d'ajout de magasin
  void _navigateToAddMagasinScreen() {
    if (!_permissionsService.canEditStores) {
      _permissionsService.afficherMessagePermission(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AjouterMagasinPhone(
          controller: _magasinFormController,
          onMagasinSaved:
              _handleMagasinSaved, // CHANGÉ: Directement la fonction sans paramètre
        ),
      ),
    );
  }

  List<Magasin> _getFilteredMagasins() {
    List<Magasin> filtered = _magasins;

    // Appliquer le filtre par type
    if (_selectedFilter != 'Tous') {
      filtered = filtered.where((magasin) {
        // Correspondance exacte avec le type
        if (magasin.type == _selectedFilter) {
          return true;
        }

        // Mapping pour compatibilité avec anciens filtres
        switch (_selectedFilter) {
          case 'Principal':
            return magasin.type == 'Magasin Principal';
          case 'Secondaire':
            return magasin.type == 'Magasin Secondaire';
          case 'Stockage':
            return magasin.type == 'Entrepôt de Stockage';
          case 'Export':
            return magasin.type == 'Entrepôt d\'Export';
          default:
            // Recherche flexible pour compatibilité
            return magasin.type
                .toLowerCase()
                .contains(_selectedFilter.toLowerCase());
        }
      }).toList();
    }

    // Appliquer le filtre de recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((magasin) {
        final query = _searchQuery.toLowerCase();
        return magasin.nom.toLowerCase().contains(query) ||
            magasin.ville.toLowerCase().contains(query) ||
            magasin.type.toLowerCase().contains(query);
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Padding(
        padding: const EdgeInsets.all(1.0),
        child: Column(
          children: [
            // Liste des magasins (prend toute la largeur sur téléphone)
            Expanded(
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
                child: EtablissementsListWidgetPhone(
                  searchController: _searchController,
                  selectedFilter: _selectedFilter,
                  searchQuery: _searchQuery,
                  magasins: _magasins,
                  totalMagasins: _totalMagasins,
                  isLoading: _isLoading,
                  dbMagasins: _dbMagasins,
                  onSearchChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                    _searchMagasins(value);
                  },
                  onFilterChanged: (filter) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                    _filterMagasins();
                  },
                  onMenuTap: _handleMenuAction,
                  onTap: _showMagasinDetails,
                  getFilteredMagasins: _getFilteredMagasins,
                ),
              ),
            ),
          ],
        ),
      ),
      // FloatingActionButton pour ajouter un magasin
      floatingActionButton: _permissionsService.canEditStores
          ? FloatingActionButton(
              onPressed: _navigateToAddMagasinScreen,
              backgroundColor: AppColors.orange,
              child: const Icon(Icons.storefront, color: Colors.white),
            )
          : null,
    );
  }
}
