// responsive/telephone/gestion_utilisateur/gestion_utilisateurs_phone.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20utilisateur%20tablet/tablet_widget_liste.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20utlisateur/ajouter_utilisateur_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20utlisateur/modifier_utilisateur_phone.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionUtilisateursPhone extends StatefulWidget {
  const GestionUtilisateursPhone({super.key});

  @override
  State<GestionUtilisateursPhone> createState() =>
      _GestionUtilisateursPhoneState();
}

class _GestionUtilisateursPhoneState extends State<GestionUtilisateursPhone>
    with WidgetsBindingObserver {
  // Contrôleurs et états
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  // Services et données
  final ProfilService _profilService = ProfilService();
  final DonneeUsers _dbUsers = DonneeUsers();
  final DonneesMagasins _dbMagasins = DonneesMagasins();

  // États utilisateurs
  List<User> _localUsers = [];
  Map<String, bool> _userActiveStatus = {};
  bool _isLoading = true;

  // Permissions
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageAccounts = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _verifierRole();
    _fetchUsers();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fetchUsers();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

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

      _fetchUsers();
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      _fetchUsers();
    }
  }

  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Vous n\'avez pas les droits pour effectuer cette action'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _fetchUsers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<User> users = await _dbUsers.getUtilisateursNonAdminAsync();

      _userActiveStatus.clear();
      for (var user in users) {
        bool isActive = await _getUserActiveStatus(user.idUtilisateur);
        _userActiveStatus[user.idUtilisateur] = isActive;
      }

      if (mounted) {
        setState(() {
          _localUsers = users;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors de la récupération des utilisateurs: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des utilisateurs: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<bool> _getUserActiveStatus(String userId) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(userId)
          .get();

      if (!doc.exists) return false;

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      return data['active'] == true;
    } catch (e) {
      print('Erreur lors de la vérification du statut actif: $e');
      return false;
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  void _onRefresh() {
    _fetchUsers();
  }

  void _onUserTap(User user) {
    _showUserDetails(user);
  }

  void _onMenuAction(String action, User user) {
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

  void _onAddUser() {
    _navigateToAddUserScreen();
  }

  List<User> _getFilteredUsers() {
    List<User> users;

    if (_searchQuery.isNotEmpty) {
      users = _localUsers
          .where((user) =>
              user.nomUtilisateur.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              user.telephone.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              user.ville.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    } else {
      users = _localUsers;
    }

    switch (_selectedFilter) {
      case 'En ligne':
        return users.where((user) => user.estEnLigne).toList();
      case 'Hors ligne':
        return users.where((user) => !user.estEnLigne).toList();
      case 'Interne':
        return users.where((user) => user.estInterne).toList();
      case 'Externe':
        return users.where((user) => !user.estInterne).toList();
      case 'Actif':
        return users
            .where((user) => _userActiveStatus[user.idUtilisateur] == true)
            .toList();
      case 'Inactif':
        return users
            .where((user) => _userActiveStatus[user.idUtilisateur] == false)
            .toList();
      default:
        return users;
    }
  }

  void _handleUserSaved(Map<String, dynamic> userData) {
    List<Magasin> selectedMagasins = [];
    if (userData['isAffectedToMagasin'] == true &&
        userData['selectedMagasin'] != null) {
      for (var magasin in _dbMagasins.getTousMagasins()) {
        if (magasin.id == userData['selectedMagasin']) {
          selectedMagasins.add(magasin);
          break;
        }
      }
    }

    List<String> rolesInternes = [];
    List<String> rolesExternes = [];
    List<String> rolesSuperUsers = [];

    if (userData['roles'] != null) {
      List<String> roles = List<String>.from(userData['roles'] ?? []);

      for (String role in roles) {
        if (_dbUsers.getNomsRolesParCategorie('interne').contains(role)) {
          rolesInternes.add(role);
        } else if (_dbUsers.getNomsRolesParCategorie('externe').contains(role)) {
          rolesExternes.add(role);
        } else if (_dbUsers.getNomsRolesParCategorie('interne_super').contains(role)) {
          rolesSuperUsers.add(role);
        }
      }
    }

    User newUser = User(
      idUtilisateur: userData['id'] ?? '',
      nomUtilisateur: userData['nomUtilisateur'] ?? '',
      telephone: userData['phone'] ?? '',
      photoUrl: userData['photoUrl'] ?? '',
      estEnLigne: false,
      estInterne: userData['isAffectedToMagasin'] ?? false,
      ville: userData['ville'] ?? '',
      rolesInternes: rolesInternes,
      rolesExternes: rolesExternes,
      rolesSuperUsers: rolesSuperUsers,
      magasin: selectedMagasins,
      password: userData['password'] ?? '',
      date: Timestamp.now(),
      userType: 'Classique',
    );

    _userActiveStatus[newUser.idUtilisateur] = true;

    setState(() {
      _localUsers.add(newUser);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Utilisateur enregistré avec succès'),
        backgroundColor: Colors.green,
      ),
    );

    _fetchUsers();
  }

  void _navigateToAddUserScreen() {
    bool canEdit = _isAdmin || _canManageAccounts;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AjouterUtilisateurPhone(
        onUserAdded: _handleUserSaved,
      ),
    );
  }

  void _showModifierUtilisateur(User user) {
    bool canEdit = _isAdmin || _canManageAccounts;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (context) => ModifierUtilisateurPhone(
        utilisateur: user,
        onClose: () {},
        onModified: (userData) => _handleUserModified(userData, user),
      ),
    );
  }

  void _handleUserModified(Map<String, dynamic> userData, User originalUser) async {
    try {
      List<Magasin> selectedMagasins = [];
      if (userData['isAffectedToMagasin'] == true &&
          userData['selectedMagasin'] != null) {
        for (var magasin in _dbMagasins.getTousMagasins()) {
          if (magasin.id == userData['selectedMagasin']) {
            selectedMagasins.add(magasin);
            break;
          }
        }
      }

      List<String> rolesInternes = [];
      List<String> rolesExternes = [];
      List<String> rolesSuperUsers = [];

      List<String> allRoles = [];
      if (userData['selectedRolesInternes'] != null) {
        allRoles.addAll(List<String>.from(userData['selectedRolesInternes']));
      }
      if (userData['selectedRolesExternes'] != null) {
        allRoles.addAll(List<String>.from(userData['selectedRolesExternes']));
      }
      if (userData['selectedRolesSuperUsers'] != null) {
        allRoles.addAll(List<String>.from(userData['selectedRolesSuperUsers']));
      }

      if (allRoles.isEmpty && userData['roles'] != null) {
        if (userData['roles'] is List) {
          allRoles = userData['roles'].map<String>((e) => e.toString()).toList();
        } else if (userData['roles'] is String) {
          allRoles = [userData['roles']];
        }
      }

      for (String role in allRoles) {
        if (_dbUsers.getNomsRolesParCategorie('interne').contains(role)) {
          rolesInternes.add(role);
        } else if (_dbUsers.getNomsRolesParCategorie('externe').contains(role)) {
          rolesExternes.add(role);
        } else if (_dbUsers.getNomsRolesParCategorie('interne_super').contains(role)) {
          rolesSuperUsers.add(role);
        }
      }

      final modifiedUser = User(
        idUtilisateur: userData['idUtilisateur'] ?? originalUser.idUtilisateur,
        nomUtilisateur: userData['nomUtilisateur'] ??
            userData['nom'] ??
            originalUser.nomUtilisateur,
        telephone: userData['telephone'] ??
            userData['phone'] ??
            originalUser.telephone,
        photoUrl: userData['photoUrl'] ?? originalUser.photoUrl,
        estEnLigne: userData['estEnLigne'] ?? originalUser.estEnLigne,
        estInterne: userData['estInterne'] ??
            userData['isAffectedToMagasin'] ??
            originalUser.estInterne,
        ville: userData['ville'] ?? originalUser.ville,
        rolesInternes: rolesInternes,
        rolesExternes: rolesExternes,
        rolesSuperUsers: rolesSuperUsers,
        magasin: selectedMagasins,
        password: originalUser.password,
        date: originalUser.date,
        userType: 'Classique',
      );

      bool success = await _dbUsers.updateUtilisateurAsync(modifiedUser);

      if (success) {
        final index = _localUsers
            .indexWhere((u) => u.idUtilisateur == originalUser.idUtilisateur);
        if (index != -1) {
          setState(() {
            _localUsers[index] = modifiedUser;
          });
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Mise à jour de ${modifiedUser.nomUtilisateur} effectuée"),
            backgroundColor: Colors.green,
          ),
        );

        _fetchUsers();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Échec de la mise à jour de ${modifiedUser.nomUtilisateur}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("❌ Erreur dans _handleUserModified: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erreur lors de la modification: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Activer l\'utilisateur',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gris),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_outline,
                  color: Colors.green, size: 30),
            ),
            const SizedBox(height: 12),
            Text('Voulez-vous activer ${user.nomUtilisateur} ?',
                textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ANNULER'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              bool success = await _dbUsers.activerUtilisateur(user.idUtilisateur);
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
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('ACTIVER', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Bloquer l\'utilisateur',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gris),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.block_outlined,
                  color: Colors.orange, size: 30),
            ),
            const SizedBox(height: 12),
            Text('Voulez-vous bloquer ${user.nomUtilisateur} ?',
                textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ANNULER'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              bool success = await _dbUsers.bloquerUtilisateur(user.idUtilisateur);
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
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('BLOQUER', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Supprimer l\'utilisateur',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gris),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_forever_outlined,
                  color: Colors.red, size: 30),
            ),
            const SizedBox(height: 12),
            Text('Voulez-vous supprimer ${user.nomUtilisateur} ?',
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text('Cette action est irréversible.',
                style: TextStyle(color: Colors.red, fontSize: 12),
                textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ANNULER'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              bool success = await _dbUsers.supprimerUtilisateur(user.idUtilisateur);
              if (success) {
                setState(() {
                  _localUsers.removeWhere(
                      (u) => u.idUtilisateur == user.idUtilisateur);
                  _userActiveStatus.remove(user.idUtilisateur);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${user.nomUtilisateur} a été supprimé'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('SUPPRIMER', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showUserDetails(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: EdgeInsets.zero,
        title: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.gris.withOpacity(0.05),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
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
                      user.telephone.isNotEmpty ? user.telephone : 'Non renseigné',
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
              Icons.location_on_outlined,
              'Ville',
              user.ville.isNotEmpty ? user.ville : 'Non renseignée',
              Colors.purple,
            ),
            const SizedBox(height: 12),
            _detailRow(
              Icons.badge_outlined,
              'Type d\'utilisateur',
              user.estInterne ? 'Utilisateur interne' : 'Utilisateur externe',
              user.estInterne ? Colors.deepOrange : Colors.orange,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.gris),
            child: const Text('FERMER'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value, Color iconColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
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
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: TabletUsersListWidget(
          isLoading: _isLoading,
          searchController: _searchController,
          localUsers: _localUsers,
          selectedFilter: _selectedFilter,
          searchQuery: _searchQuery,
          userActiveStatus: _userActiveStatus,
          onSearchChanged: _onSearchChanged,
          onFilterChanged: _onFilterChanged,
          onRefresh: _onRefresh,
          getFilteredUsers: _getFilteredUsers,
          onUserTap: _onUserTap,
          onMenuAction: _onMenuAction,
          onAddUser: _onAddUser,
          dbUsers: _dbUsers,
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddUserScreen,
        backgroundColor: AppColors.orange,
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
    );
  }
}