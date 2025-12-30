// gestion_magasin_ordi.dart

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/firebasedata/magasin_service.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/ajouter_magasin_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/details_magasin.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/etablissement_liste_widget.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/magasin_notification_class.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/magasin_permission_service.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/modifier_magasin_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/widget_delete_magasin.dart';

import 'package:gestion_apps/variable/couleur.dart';

class GestionMagasinOrdi extends StatefulWidget {
  const GestionMagasinOrdi({super.key});

  @override
  State<GestionMagasinOrdi> createState() => _GestionMagasinOrdiState();
}

class _GestionMagasinOrdiState extends State<GestionMagasinOrdi> {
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
  final _permissionsService = MagasinPermissionsService();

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
        MagasinNotificationsService.showErrorMessage(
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
      case 'Secondaire':
        typeToFilter = 'Magasin Secondaire';
        break;
      case 'Stockage':
        typeToFilter = 'Entrepôt de Stockage';
        break;
      case 'Export':
        typeToFilter = 'Entrepôt d\'Export';
        break;
      default:
        // Recherche flexible pour les anciens types
        final allMagasins = await _dbMagasins.getTousMagasinsAsync();
        final filtered = allMagasins.where((m) {
          // Vérifier que m n'est pas null et est du bon type
          if (m is Magasin) {
            return m.type.toLowerCase().contains(_selectedFilter.toLowerCase());
          }
          return false;
        }).toList();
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
      MagasinNotificationsService.showSuccessMessage(
          context, 'Établissement créé avec succès');
    }
  }

  // Afficher les détails d'un établissement
  void _showMagasinDetails(Magasin magasin) {
    showDialog(
      context: context,
      builder: (context) => MagasinDetailsDialog(
        magasin: magasin,
        dbMagasins: _dbMagasins,
        canEdit: _permissionsService.canEditStores,
        onEdit: () => _showModifierMagasin(magasin),
      ),
    );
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

      MagasinNotificationsService.showSuccessMessage(context,
          '${_dbMagasins.getEtablissementLabel(magasin.type)} réactivé avec succès');
      _loadMagasins();
    } catch (e) {
      MagasinNotificationsService.showErrorMessage(
          context, 'Erreur lors de la réactivation: $e');
    }
  }

  // Méthode de modification de magasin
  void _showModifierMagasin(Magasin magasin) {
    if (!_permissionsService.canEditStores) {
      _permissionsService.afficherMessagePermission(context);
      return;
    }

    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Overlay semi-transparent sur toute la zone GAUCHE uniquement
            Positioned(
              left: 0,
              top: 0,
              width: MediaQuery.of(context).size.width * 0.5,
              height: MediaQuery.of(context).size.height,
              child: GestureDetector(
                onTap: () {
                  overlayEntry.remove();
                },
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                ),
              ),
            ),

            // ✅ NOUVELLE APPROCHE - Panneau de modification SANS hauteur fixe
            Positioned(
              right: 0,
              top: 0,
              bottom: 0, // ✅ Utiliser bottom au lieu de height
              width: MediaQuery.of(context).size.width * 0.5,
              child: Material(
                elevation: 16,
                child: ModifierMagasinOrdi(
                  magasin: magasin,
                  magasinFormController: _magasinFormController,
                  onClose: () {
                    overlayEntry.remove();
                  },
                  onModified: (magasinData) async {
                    // Fermer l'overlay d'abord
                    overlayEntry.remove();

                    try {
                      debugPrint('DEBUG - données reçues pour mise à jour:');
                      magasinData.forEach((key, value) {
                        debugPrint('$key: $value (${value.runtimeType})');
                      });

                      final id = magasinData['id'];

                      List<String> userIdsToAdd = [];
                      if (magasinData.containsKey('userIdsToAdd') &&
                          magasinData['userIdsToAdd'] != null) {
                        userIdsToAdd =
                            List<String>.from(magasinData['userIdsToAdd']);
                      }

                      List<String> userIdsToRemove = [];
                      if (magasinData.containsKey('userIdsToRemove') &&
                          magasinData['userIdsToRemove'] != null) {
                        userIdsToRemove =
                            List<String>.from(magasinData['userIdsToRemove']);
                      }

                      Map<String, dynamic> updateData = {
                        'nom': magasinData['nom'] ?? '',
                        'ville': magasinData['ville'] ?? '',
                        'typeMagasin': magasinData['type'] ?? '',
                        'image': magasinData['photoUrl'] ?? '',
                        'employes': magasinData['employes'] ?? [],
                        'nombreEmployes': magasinData['nombreEmployes'] ?? 0,
                      };

                      await _magasinService.updateMagasin(
                        id,
                        updateData,
                        userIdsToAdd: userIdsToAdd,
                        userIdsToRemove: userIdsToRemove,
                      );

                      setState(() {
                        _magasins = [];
                        _isLoading = true;
                      });

                      await Future.delayed(const Duration(milliseconds: 500));
                      await _loadMagasins();

                      if (mounted) {
                        MagasinNotificationsService.showSuccessMessage(context,
                            "Mise à jour de l'établissement ${updateData['nom']} effectuée");
                      }
                    } catch (e) {
                      debugPrint('Erreur lors de la mise à jour: $e');
                      if (mounted) {
                        MagasinNotificationsService.showErrorMessage(
                            context, "Erreur lors de la mise à jour: $e");
                      }
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // Insérer l'overlay
    Overlay.of(context).insert(overlayEntry);
  }

  // Fonction de confirmation de désactivation
  void _showDeleteMagasinConfirmation(Magasin magasin) {
    if (!_permissionsService.canEditStores) {
      _permissionsService.afficherMessagePermission(context);
      return;
    }

    showDialog(
      context: context,
      builder: (context) => DeleteConfirmationDialog(
        magasin: magasin,
        dbMagasins: _dbMagasins,
        onConfirm: () async {
          try {
            // Utiliser MagasinService pour désactiver le magasin
            await _magasinService.desactiverMagasin(magasin.id);

            final etablissementLabel =
                _dbMagasins.getEtablissementLabel(magasin.type);
            MagasinNotificationsService.showSuccessMessage(context,
                '$etablissementLabel ${magasin.nom} désactivé avec succès');
            await _loadMagasins();
          } catch (e) {
            MagasinNotificationsService.showErrorMessage(
                context, 'Erreur lors de la désactivation: $e');
          }
        },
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
      body: Row(
        children: [
          // Partie gauche - Liste des magasins
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(left: 10, bottom: 10, top: 10),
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
                child: EtablissementsListWidget(
                  searchController: _searchController,
                  selectedFilter: _selectedFilter,
                  searchQuery: _searchQuery,
                  magasins: _magasins,
                  totalMagasins: _totalMagasins,
                  isLoading: _isLoading,
                  dbMagasins: _dbMagasins,
                  getFilteredMagasins:
                      _getFilteredMagasins, // ✅ Paramètre ajouté
                  onSearchChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                    // Plus besoin d'appeler _searchMagasins(), le filtrage se fait dans getFilteredMagasins
                  },
                  onFilterChanged: (filter) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                    // Plus besoin d'appeler _filterMagasins(), le filtrage se fait dans getFilteredMagasins
                  },
                  onMenuTap: _handleMenuAction,
                  onTap: _showMagasinDetails,
                ),
              ),
            ),
          ),

          // Séparateur vertical
          Container(width: 60),

          // Partie droite - Formulaire d'ajout
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(right: 10, bottom: 10, top: 10),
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
                  child: _isLoading
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(
                                  color: AppColors.orange),
                              const SizedBox(height: 16),
                              Text(
                                'Chargement des établissements...',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: AppColors.gris,
                                ),
                              ),
                            ],
                          ),
                        )
                      : _permissionsService.canEditStores
                          ? AjouterMagasinOrdi(
                              controller: _magasinFormController,
                              onMagasinSaved: _handleMagasinSaved,
                            )
                          : _buildAccessRestrictedView(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessRestrictedView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.no_encryption_gmailerrorred,
              size: 48,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Accès limité',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vous n\'avez pas les permissions\nnécessaires pour ajouter des établissements',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}
