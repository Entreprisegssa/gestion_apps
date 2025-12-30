import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_roles.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/ajouter_utilisateur_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/modifier_utilisateur_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/widget_liste_users.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionUtilisateursOrdi extends StatefulWidget {
  const GestionUtilisateursOrdi({super.key});

  @override
  State<GestionUtilisateursOrdi> createState() =>
      _GestionUtilisateursOrdiState();
}

class _GestionUtilisateursOrdiState extends State<GestionUtilisateursOrdi>
    with WidgetsBindingObserver {
  // Contrôleur pour la recherche
  final TextEditingController _searchController = TextEditingController();

  // États pour les filtres et la recherche
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  // Instance de la base de données utilisateurs
  final DonneeUsers _dbUsers = DonneeUsers();
  final DonneesMagasins _dbMagasins = DonneesMagasins();

  // Liste locale des utilisateurs pour affichage immédiat
  List<User> _localUsers = [];

  // Indique si les données sont en cours de chargement
  bool _isLoading = true;
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageAccounts = false;

  // Map pour stocker le statut actif/inactif des utilisateurs
  Map<String, bool> _userActiveStatus = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Initialiser les états de base
    _localUsers = [];
    _userActiveStatus = {};
    _isLoading = true;

    // Démarrer les tâches d'initialisation
    _initializeData();
  }

  Future<void> _initializeData() async {
    try {
      // Vérifier les rôles en premier
      _verifierRole();

      // Puis charger les utilisateurs
      await _fetchUsers();
    } catch (e) {
      print('❌ Erreur lors de l\'initialisation: $e');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Vérifier le rôle de l'utilisateur et ses permissions
  void _verifierRole() async {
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
          'canManageAccounts': false,
        };
      }

      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _canManageAccounts = _roleFlags['canManageAccounts'] ?? false;
      });
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
    }
  }

  // Afficher un message quand l'utilisateur n'a pas la permission
  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Vous n\'avez pas les droits pour effectuer cette action'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _fetchUsers() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      print("🔄 Début de la récupération des utilisateurs...");

      List<User> users = await _dbUsers.getUtilisateursNonAdminAsync();
      print("📊 ${users.length} utilisateurs récupérés de la base de données");

      // Récupération sécurisée du statut actif
      Map<String, bool> newActiveStatus = {};
      for (var user in users) {
        try {
          bool isActive = await _getUserActiveStatus(user.idUtilisateur);
          newActiveStatus[user.idUtilisateur] = isActive;
        } catch (e) {
          print("⚠️ Erreur statut pour ${user.idUtilisateur}: $e");
          newActiveStatus[user.idUtilisateur] = false;
        }
      }

      if (mounted) {
        setState(() {
          _localUsers = users;
          _userActiveStatus = newActiveStatus;
          _isLoading = false;
        });
        print("✅ Liste des utilisateurs mise à jour avec succès");
      }
    } catch (e) {
      print('❌ Erreur lors de la récupération des utilisateurs: $e');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text('Erreur: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    }
  }

  Future<bool> _getUserActiveStatus(String userId) async {
    try {
      if (userId.isEmpty) return false;

      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(userId)
          .get();

      if (!doc.exists) {
        print("⚠️ Document utilisateur non trouvé: $userId");
        return false;
      }

      Map<String, dynamic>? data = doc.data() as Map<String, dynamic>?;

      if (data == null) {
        print("⚠️ Données utilisateur null pour: $userId");
        return false;
      }

      bool isActive = data['active'] == true;
      print("📊 Statut actif pour $userId: $isActive");

      return isActive;
    } catch (e) {
      print(
          '❌ Erreur lors de la vérification du statut actif pour $userId: $e');
      return false;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  List<User> _getFilteredUsers() {
    try {
      List<User> users = List<User>.from(_localUsers);

      // Filtrage par recherche
      if (_searchQuery.isNotEmpty) {
        users = users.where((user) {
          final searchLower = _searchQuery.toLowerCase();
          return user.nomUtilisateur.toLowerCase().contains(searchLower) ||
              user.telephone.toLowerCase().contains(searchLower) ||
              user.ville.toLowerCase().contains(searchLower);
        }).toList();
      }

      // Filtrage par catégorie
      switch (_selectedFilter) {
        case 'En ligne':
          users = users.where((user) => user.estEnLigne).toList();
          break;
        case 'Hors ligne':
          users = users.where((user) => !user.estEnLigne).toList();
          break;
        case 'Interne':
          users = users.where((user) => user.estInterne).toList();
          break;
        case 'Externe':
          users = users.where((user) => !user.estInterne).toList();
          break;
        case 'Actif':
          users = users
              .where((user) => _userActiveStatus[user.idUtilisateur] == true)
              .toList();
          break;
        case 'Inactif':
          users = users
              .where((user) => _userActiveStatus[user.idUtilisateur] == false)
              .toList();
          break;
        case 'Tous':
        default:
          break;
      }

      return users;
    } catch (e) {
      print('❌ Erreur lors du filtrage des utilisateurs: $e');
      return [];
    }
  }

  void _handleUserSaved(Map<String, dynamic> userData) {
    try {
      print("🔍 Données reçues pour le nouvel utilisateur: $userData");

      final userId =
          userData['userId']?.toString() ?? userData['id']?.toString() ?? '';
      final userName = userData['nom']?.toString() ??
          userData['nomUtilisateur']?.toString() ??
          'Utilisateur';
      final userPhone = userData['telephone']?.toString() ??
          userData['phone']?.toString() ??
          '';
      final userCity = userData['ville']?.toString() ?? '';
      final userPhotoUrl = userData['photoUrl']?.toString() ?? '';
      final isAffectedToMagasin = userData['isAffectedToMagasin'] == true;

      print("🆔 ID utilisateur: $userId");
      print("👤 Nom utilisateur: $userName");
      print("📱 Téléphone: $userPhone");

      // Gestion sécurisée des magasins
      List<Magasin> selectedMagasins = [];
      if (isAffectedToMagasin) {
        final magasinId = userData['magasinId']?.toString() ??
            userData['selectedMagasin']?.toString() ??
            userData['currentMagasinId']?.toString() ??
            '';

        if (magasinId.isNotEmpty) {
          for (var magasin in _dbMagasins.getTousMagasins()) {
            if (magasin.id == magasinId) {
              selectedMagasins.add(magasin);
              print("✅ Magasin trouvé et ajouté: ${magasin.nom}");
              break;
            }
          }
        }
      }

      // Gestion des rôles
      List<String> rolesInternes = [];
      List<String> rolesExternes = [];
      List<String> rolesSuperUsers = [];

      final userRoles = userData['role'] ?? userData['roles'];
      if (userRoles != null) {
        List<String> roles = [];

        if (userRoles is List) {
          roles = userRoles.map((e) => e.toString()).toList();
        } else if (userRoles is String) {
          roles = [userRoles];
        }

        print("🔍 Rôles à traiter: $roles");

        final DonneesRoles donneesRoles = DonneesRoles();
        List<String> rolesInternesDisponibles =
            donneesRoles.getNomsRolesParCategorie('interne');
        List<String> rolesExternesDisponibles =
            donneesRoles.getNomsRolesParCategorie('externe');
        List<String> rolesSuperUsersDisponibles =
            donneesRoles.getNomsRolesParCategorie('interne_super');

        for (String role in roles) {
          if (rolesInternesDisponibles.contains(role)) {
            rolesInternes.add(role);
            print("✅ Rôle interne ajouté: $role");
          } else if (rolesExternesDisponibles.contains(role)) {
            rolesExternes.add(role);
            print("✅ Rôle externe ajouté: $role");
          } else if (rolesSuperUsersDisponibles.contains(role)) {
            rolesSuperUsers.add(role);
            print("✅ Rôle super user ajouté: $role");
          }
        }
      }

      if (userId.isEmpty) {
        throw Exception('ID utilisateur vide ou invalide - userId: $userId');
      }

      User newUser = User(
        idUtilisateur: userId,
        nomUtilisateur: userName,
        telephone: userPhone,
        photoUrl: userPhotoUrl,
        estEnLigne: false,
        estInterne: isAffectedToMagasin,
        ville: userCity,
        rolesInternes: rolesInternes,
        rolesExternes: rolesExternes,
        rolesSuperUsers: rolesSuperUsers,
        magasin: selectedMagasins,
        password: '',
        date: Timestamp.now(),
        userType: 'Classique',
      );

      _userActiveStatus[newUser.idUtilisateur] = true;

      setState(() {
        _localUsers.add(newUser);
      });

      print(
          "✅ Nouvel utilisateur ajouté à la liste locale: ${newUser.nomUtilisateur}");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Text('${newUser.nomUtilisateur} créé avec succès'),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _fetchUsers();
        }
      });
    } catch (e) {
      print("❌ Erreur dans _handleUserSaved: $e");

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                      'Erreur lors de l\'ajout de l\'utilisateur à la liste'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );

        _fetchUsers();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Row(
        children: [
          // Partie gauche - Liste des utilisateurs (3/7 de l'écran)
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
                child: UsersListWidget(
                  isLoading: _isLoading,
                  searchController: _searchController,
                  localUsers: _localUsers,
                  selectedFilter: _selectedFilter,
                  searchQuery: _searchQuery,
                  userActiveStatus: _userActiveStatus,
                  onSearchChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  onFilterChanged: (filter) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                  onRefresh: _fetchUsers,
                  getFilteredUsers: _getFilteredUsers,
                  onUserTap: _showUserDetails,
                  onMenuAction: _handleUserMenuAction,
                  dbUsers: _dbUsers,
                ),
              ),
            ),
          ),

          // Séparateur vertical
          Container(width: 40),

          // Partie droite - Formulaire d'ajout (4/7 de l'écran)
          Expanded(
            flex: 4,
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
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.vert,
                        ),
                      )
                    : (!_isAdmin && !_canManageAccounts)
                        ? _buildNoPermissionWidget()
                        : FormulaireAjoutUtilisateur(
                            onUserSaved: _handleUserSaved,
                          ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoPermissionWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.no_encryption_rounded,
            size: 64,
            color: Colors.red.withOpacity(0.6),
          ),
          const SizedBox(height: 24),
          Text(
            'Accès Restreint',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Vous n\'avez pas les permissions nécessaires\npour ajouter des utilisateurs',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // Gérer les actions du menu utilisateur
  void _handleUserMenuAction(String action, User user) {
    switch (action) {
      case 'edit':
        _showModifierUtilisateur(user);
        break;
      case 'block':
        _showBlockConfirmation(user);
        break;
      case 'activate':
        _showActivateConfirmation(user);
        break;
      case 'delete':
        _showDeleteConfirmation(user);
        break;
    }
  }

  // Afficher les détails d'un utilisateur
  void _showUserDetails(User user) {
    final isActive = _userActiveStatus[user.idUtilisateur] ?? false;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        titlePadding: EdgeInsets.zero,
        title: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.gris.withOpacity(0.05),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: user.photoUrl.isNotEmpty
                    ? NetworkImage(user.photoUrl) as ImageProvider
                    : const AssetImage('assets/images/default_user.png'),
                backgroundColor: Colors.grey[200],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      user.nomUtilisateur,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppColors.gris,
                      ),
                    ),
                    Text(
                      'ID: ${user.idUtilisateur}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: user.estEnLigne ? Colors.green : Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  user.estEnLigne ? 'En ligne' : 'Hors ligne',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow(
              Icons.badge_outlined,
              'Type d\'utilisateur',
              user.estInterne ? 'Utilisateur interne' : 'Utilisateur externe',
              user.estInterne ? Colors.deepOrange : Colors.orange,
            ),
            const SizedBox(height: 12),
            _detailRow(
              Icons.access_time_outlined,
              'Dernière activité',
              _dbUsers.aEuActiviteRecente(user.idUtilisateur)
                  ? 'Récemment actif'
                  : 'Pas d\'activité récente',
              Colors.blueGrey,
            ),
            const SizedBox(height: 12),
            _detailRow(
              isActive ? Icons.check_circle_outline : Icons.block_outlined,
              'Statut du compte',
              isActive ? 'Actif' : 'Inactif',
              isActive ? Colors.green : Colors.red,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('FERMER'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.gris,
            ),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _detailRow(
      IconData icon, String label, String value, Color iconColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.gris,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showBlockConfirmation(User user) {
    bool canEdit = _isAdmin || _canManageAccounts;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Bloquer l\'utilisateur',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.6,
          constraints: const BoxConstraints(maxWidth: 350),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.block_outlined,
                    color: Colors.orange,
                    size: 35,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Êtes-vous sûr de vouloir bloquer l\'utilisateur :',
                style: TextStyle(fontSize: 15, color: AppColors.gris),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  user.nomUtilisateur,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.gris,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cet utilisateur ne pourra plus se connecter à l\'application.',
                style: TextStyle(
                  color: Colors.orange,
                  fontStyle: FontStyle.italic,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 8.0),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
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
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    bool success =
                        await _dbUsers.bloquerUtilisateur(user.idUtilisateur);
                    if (success) {
                      setState(() {
                        _userActiveStatus[user.idUtilisateur] = false;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${user.nomUtilisateur} a été bloqué'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Échec du blocage de l\'utilisateur'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.block, color: Colors.white, size: 16),
                  label: const Text(
                    'BLOQUER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 8.0),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      ),
    );
  }

  void _showActivateConfirmation(User user) {
    bool canEdit = _isAdmin || _canManageAccounts;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Activer l\'utilisateur',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gris),
        ),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.6,
          constraints: const BoxConstraints(maxWidth: 350),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.green,
                    size: 35,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Voulez-vous activer l\'utilisateur :',
                style: TextStyle(fontSize: 15, color: AppColors.gris),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  user.nomUtilisateur,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.gris,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cet utilisateur pourra se connecter à l\'application.',
                style: TextStyle(
                  color: Colors.green,
                  fontStyle: FontStyle.italic,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 8.0),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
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
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    bool success =
                        await _dbUsers.activerUtilisateur(user.idUtilisateur);
                    if (success) {
                      setState(() {
                        _userActiveStatus[user.idUtilisateur] = true;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${user.nomUtilisateur} a été activé'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Échec de l\'activation de l\'utilisateur'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check_circle,
                      color: Colors.white, size: 16),
                  label: const Text(
                    'ACTIVER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 8.0),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      ),
    );
  }

  void _showModifierUtilisateur(User user) {
    bool canEdit = _isAdmin || _canManageAccounts;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: MediaQuery.of(context).size.width * 0.5,
            height: MediaQuery.of(context).size.height,
            child: GestureDetector(
              onTap: () {},
              child: Container(
                color: Colors.black.withOpacity(0.3),
              ),
            ),
          ),
          ModifierUtilisateurOrdi(
            utilisateur: user,
            onClose: () => overlayEntry.remove(),
            onModified: (userData) =>
                _handleUserModified(userData, user, overlayEntry),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(overlayEntry);
  }

  void _handleUserModified(Map<String, dynamic> userData, User originalUser,
      OverlayEntry overlayEntry) {
    print("🔄 Utilisateur modifié: $userData");

    final index = _localUsers
        .indexWhere((u) => u.idUtilisateur == originalUser.idUtilisateur);
    if (index != -1) {
      final updatedUser = User(
        idUtilisateur: originalUser.idUtilisateur,
        nomUtilisateur:
            userData['nom']?.toString() ?? originalUser.nomUtilisateur,
        telephone: userData['telephone']?.toString() ?? originalUser.telephone,
        photoUrl: userData['photoUrl']?.toString() ?? originalUser.photoUrl,
        estEnLigne: originalUser.estEnLigne,
        estInterne: userData['isAffectedToMagasin'] ?? originalUser.estInterne,
        ville: userData['ville']?.toString() ?? originalUser.ville,
        rolesInternes: originalUser.rolesInternes,
        rolesExternes: originalUser.rolesExternes,
        rolesSuperUsers: originalUser.rolesSuperUsers,
        magasin: originalUser.magasin,
        password: originalUser.password,
        date: originalUser.date,
        userType: 'Classique',
      );

      setState(() {
        _localUsers[index] = updatedUser;
      });
    }

    overlayEntry.remove();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Text('${originalUser.nomUtilisateur} modifié avec succès'),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _fetchUsers();
      }
    });
  }

  void _showDeleteConfirmation(User user) {
    bool canEdit = _isAdmin || _canManageAccounts;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Supprimer l\'utilisateur',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gris),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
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
            const SizedBox(height: 16),
            Text(
              'Êtes-vous sûr de vouloir supprimer ${user.nomUtilisateur} ?',
              style: const TextStyle(fontSize: 15, color: AppColors.gris),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12.0, vertical: 8.0),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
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
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    bool success =
                        await _dbUsers.supprimerUtilisateur(user.idUtilisateur);
                    if (success) {
                      setState(() {
                        _localUsers.removeWhere(
                            (u) => u.idUtilisateur == user.idUtilisateur);
                        _userActiveStatus.remove(user.idUtilisateur);
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text('${user.nomUtilisateur} a été supprimé'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Échec de la suppression de l\'utilisateur'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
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
                        horizontal: 12.0, vertical: 8.0),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      ),
    );
  }
}