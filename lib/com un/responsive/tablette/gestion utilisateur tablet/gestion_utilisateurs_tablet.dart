// responsive/tablette/gestion utilisateur tablet/gestion_utilisateurs_tablet.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_roles.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20utilisateur%20tablet/ajouter_utilisateur_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20utilisateur%20tablet/modifier_utilisateur_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20utilisateur%20tablet/tablet_widget_liste.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionUtilisateursTablet extends StatefulWidget {
  const GestionUtilisateursTablet({super.key});

  @override
  State<GestionUtilisateursTablet> createState() =>
      _GestionUtilisateursTabletState();
}

class _GestionUtilisateursTabletState extends State<GestionUtilisateursTablet>
    with WidgetsBindingObserver {
  // Contrôleurs et états
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  // Services et données
  final DonneeUsers _dbUsers = DonneeUsers();
  final DonneesMagasins _dbMagasins = DonneesMagasins();
  final ProfilService _profilService = ProfilService();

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
        content: Text(
          'Vous n\'avez pas les droits pour effectuer cette action',
        ),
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

  List<User> _getFilteredUsers() {
    List<User> users;

    // Filtrage par recherche
    if (_searchQuery.isNotEmpty) {
      users = _localUsers
          .where(
            (user) =>
                user.nomUtilisateur.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                user.telephone.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                user.ville.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    } else {
      users = _localUsers;
    }

    // Filtrage par catégorie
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
        } else if (_dbUsers
            .getNomsRolesParCategorie('externe')
            .contains(role)) {
          rolesExternes.add(role);
        } else if (_dbUsers
            .getNomsRolesParCategorie('interne_super')
            .contains(role)) {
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

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AjouterUtilisateurTablet(onUserAdded: _handleUserSaved),
      ),
    );
  }

  void _handleMenuAction(String action, User user) {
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
      case 'details':
        _showUserDetails(user);
        break;
    }
  }

  void _showUserDetails(User user) {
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
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.gris),
            child: const Text('FERMER'),
          ),
        ],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
    Color iconColor,
  ) {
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
              child: Container(color: Colors.black.withOpacity(0.3)),
            ),
          ),
          ModifierUtilisateurTablet(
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

  void _handleUserModified(
    Map<String, dynamic> userData,
    User originalUser,
    OverlayEntry overlayEntry,
  ) {
    print("🔄 Utilisateur modifié: $userData");

    try {
      List<Magasin> selectedMagasins = [];
      if (userData['isAffectedToMagasin'] == true &&
          userData['selectedMagasin'] != null) {
        for (var magasin in _dbMagasins.getTousMagasins()) {
          if (magasin.id == userData['selectedMagasin']) {
            selectedMagasins.add(magasin);
            print("✅ Magasin sélectionné: ${magasin.nom}");
            break;
          }
        }
      }

      List<String> rolesInternes = [];
      List<String> rolesExternes = [];
      List<String> rolesSuperUsers = [];

      dynamic userRoles =
          userData['roles'] ??
          userData['role'] ??
          userData['selectedRoles'] ??
          userData['selectedRolesInternes'] ??
          userData['selectedRolesExternes'] ??
          userData['selectedRolesSuperUsers'];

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

      if (allRoles.isEmpty && userRoles != null) {
        if (userRoles is List) {
          allRoles = userRoles.map((e) => e.toString()).toList();
        } else if (userRoles is String) {
          allRoles = [userRoles];
        }
      }

      print("🔍 Rôles à traiter pour modification: $allRoles");

      if (allRoles.isNotEmpty) {
        final DonneesRoles donneesRoles = DonneesRoles();
        List<String> rolesInternesDisponibles = donneesRoles
            .getNomsRolesParCategorie('interne');
        List<String> rolesExternesDisponibles = donneesRoles
            .getNomsRolesParCategorie('externe');
        List<String> rolesSuperUsersDisponibles = donneesRoles
            .getNomsRolesParCategorie('interne_super');

        for (String role in allRoles) {
          if (rolesInternesDisponibles.contains(role)) {
            rolesInternes.add(role);
            print("✅ Rôle interne modifié: $role");
          } else if (rolesExternesDisponibles.contains(role)) {
            rolesExternes.add(role);
            print("✅ Rôle externe modifié: $role");
          } else if (rolesSuperUsersDisponibles.contains(role)) {
            rolesSuperUsers.add(role);
            print("✅ Rôle super user modifié: $role");
          }
        }
      } else {
        rolesInternes = List.from(originalUser.rolesInternes);
        rolesExternes = List.from(originalUser.rolesExternes);
        rolesSuperUsers = List.from(originalUser.rolesSuperUsers);
      }

      final modifiedUser = User(
        idUtilisateur: userData['idUtilisateur'] ?? originalUser.idUtilisateur,
        nomUtilisateur:
            userData['nomUtilisateur'] ??
            userData['nom'] ??
            originalUser.nomUtilisateur,
        telephone:
            userData['telephone'] ??
            userData['phone'] ??
            originalUser.telephone,
        photoUrl: userData['photoUrl'] ?? originalUser.photoUrl,
        estEnLigne: userData['estEnLigne'] ?? originalUser.estEnLigne,
        estInterne:
            userData['estInterne'] ??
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

      _dbUsers
          .updateUtilisateurAsync(modifiedUser)
          .then((success) {
            if (mounted) {
              if (success) {
                final index = _localUsers.indexWhere(
                  (u) => u.idUtilisateur == originalUser.idUtilisateur,
                );
                if (index != -1) {
                  setState(() {
                    _localUsers[index] = modifiedUser;
                  });
                  print("✅ Liste locale mise à jour à l'index $index");
                }

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${modifiedUser.nomUtilisateur} modifié avec succès',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.green[600],
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    duration: const Duration(seconds: 3),
                  ),
                );

                Future.delayed(const Duration(milliseconds: 500), () {
                  if (mounted) {
                    _fetchUsers();
                  }
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Échec de la mise à jour de ${modifiedUser.nomUtilisateur}",
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.red[600],
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            }
          })
          .catchError((error) {
            print("❌ Erreur lors de la mise à jour: $error");
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.white),
                      const SizedBox(width: 8),
                      Expanded(child: Text("Erreur de modification: $error")),
                    ],
                  ),
                  backgroundColor: Colors.red[600],
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              );
            }
          });

      overlayEntry.remove();
      print("✅ Overlay fermé");
    } catch (e) {
      print("❌ Erreur dans _handleUserModified: $e");

      overlayEntry.remove();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text("Erreur lors de la modification: $e")),
              ],
            ),
            backgroundColor: Colors.red[600],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            duration: const Duration(seconds: 4),
          ),
        );

        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            _fetchUsers();
          }
        });
      }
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
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);

                    bool success = await _dbUsers.activerUtilisateur(
                      user.idUtilisateur,
                    );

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
                          content: Text(
                            'Échec de l\'activation de l\'utilisateur',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.check_circle,
                    color: Colors.white,
                    size: 16,
                  ),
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
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: 20.0,
        ),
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
        title: const Text(
          'Bloquer l\'utilisateur',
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
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);

                    bool success = await _dbUsers.bloquerUtilisateur(
                      user.idUtilisateur,
                    );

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
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: 20.0,
        ),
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
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);

                    bool success = await _dbUsers.supprimerUtilisateur(
                      user.idUtilisateur,
                    );

                    if (success) {
                      setState(() {
                        _localUsers.removeWhere(
                          (u) => u.idUtilisateur == user.idUtilisateur,
                        );
                        _userActiveStatus.remove(user.idUtilisateur);
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${user.nomUtilisateur} a été supprimé',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Échec de la suppression de l\'utilisateur',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                    size: 16,
                  ),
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
          onSearchChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
          onFilterChanged: (filter) {
            setState(() {
              _selectedFilter = filter;
              if (filter == 'Tous') {
                _searchController.clear();
                _searchQuery = '';
              }
            });
          },
          onRefresh: _fetchUsers,
          getFilteredUsers: _getFilteredUsers,
          onUserTap: _showUserDetails,
          onMenuAction: _handleMenuAction,
          onAddUser: _navigateToAddUserScreen,
          dbUsers: _dbUsers,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddUserScreen,
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text(
          'Nouvel utilisateur',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        elevation: 4,
        extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
