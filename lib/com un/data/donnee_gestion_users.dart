import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_roles.dart';

import 'package:gestion_apps/com%20un/firebasedata/ilhami_user_service.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';


class DonneeUsers {
  // Instance singleton
  static final DonneeUsers _instance = DonneeUsers._internal();

  // 📋 INSTANCES DES CLASSES DE RÔLES
  final DonneesRoles _donneesRoles = DonneesRoles();
  final DonneesRolesCom _donneesRolesCom = DonneesRolesCom();
  final DonneesRolesYedie _donneesRolesYedie = DonneesRolesYedie();

  factory DonneeUsers() {
    return _instance;
  }

  // Firebase
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final String _collectionPath = 'appsusers';

  final AppsUserService _userService = AppsUserService();

  // Variables pour suivre l'état
  Map<String, bool> _derniereActivite = {};
  Map<String, bool> _premiereConnexion = {};

  DonneeUsers._internal();

  // 🎯 MÉTHODE MISE À JOUR POUR SUPPORTER LES DIFFÉRENTS TYPES D'UTILISATEURS
  List<String> getNomsRolesParCategorie(String categorie, {String? userType}) {
    // Si aucun type d'utilisateur spécifié, utiliser les rôles par défaut (Classique)
    switch (userType?.trim()) {
      case 'PREMIUM':
        return _donneesRolesCom.getNomsRolesParCategorie(categorie);

      case 'YEDIE':
        return _donneesRolesYedie.getNomsRolesParCategorie(categorie);

      case 'CLASSIQUE':
      default:
        return _donneesRoles.getNomsRolesParCategorie(categorie);
    }
  }

  // 🎯 NOUVELLE MÉTHODE POUR OBTENIR TOUS LES RÔLES SELON LE TYPE
  List<Role> getRolesParCategorie(String categorie, {String? userType}) {
    switch (userType?.trim()) {
      case 'PREMIUM':
        return _donneesRolesCom.getRolesParCategorie(categorie);

      case 'YEDIE':
        return _donneesRolesYedie.getRolesParCategorie(categorie);

      case 'CLASSIQUE':
      default:
        return _donneesRoles.getRolesParCategorie(categorie);
    }
  }

  // 🎯 NOUVELLE MÉTHODE POUR OBTENIR TOUS LES RÔLES DISPONIBLES SELON LE TYPE
  List<Role> getTousRolesParType(String? userType) {
    switch (userType?.trim()) {
      case 'PREMIUM':
        return _donneesRolesCom.getTousRoles();

      case 'YEDIE':
        return _donneesRolesYedie.getTousRoles();

      case 'CLASSIQUE':
      default:
        return _donneesRoles.getTousRoles();
    }
  }

  // 🎯 MÉTHODE MISE À JOUR POUR L'EXTRACTION DES RÔLES PAR CATÉGORIE
  List<String> _extractRolesByCategory(List<dynamic> roles, String category,
      {String? userType}) {
    List<String> result = [];
    Map<String, String> roleCategories = {};

    // Mapping des rôles à leurs catégories selon le type d'utilisateur
    for (String role
        in getNomsRolesParCategorie('interne', userType: userType)) {
      roleCategories[role] = 'interne';
    }
    for (String role
        in getNomsRolesParCategorie('externe', userType: userType)) {
      roleCategories[role] = 'externe';
    }
    for (String role
        in getNomsRolesParCategorie('interne_super', userType: userType)) {
      roleCategories[role] = 'interne_super';
    }

    // Filtrer les rôles par catégorie
    for (var role in roles) {
      if (role is String && roleCategories[role] == category) {
        result.add(role);
      }
    }

    return result;
  }

  // 🎯 MISE À JOUR DES MÉTHODES QUI UTILISENT _extractRolesByCategory
  Future<List<User>> getTousLesUtilisateursAsync() async {
    try {
      QuerySnapshot snapshot =
          await _firestore.collection(_collectionPath).get();

      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Obtenir le type d'utilisateur pour extraire les bons rôles
        String? userType = data['userType'];

        List<Magasin> magasins = [];
        if (data['magasinId'] != null) {
          // Logique pour récupérer les magasins
        }

        return User(
          idUtilisateur: doc.id,
          nomUtilisateur: data['nom'] ?? '',
          telephone: data['telephone'] ?? '',
          photoUrl: data['photoUrl'] ?? '',
          estEnLigne: data['isOnline'] ?? false,
          estInterne: data['isAffectedToMagasin'] ?? false,
          ville: data['ville'] ?? '',
          rolesInternes: _extractRolesByCategory(data['role'] ?? [], 'interne',
              userType: userType),
          rolesExternes: _extractRolesByCategory(data['role'] ?? [], 'externe',
              userType: userType),
          rolesSuperUsers: _extractRolesByCategory(
              data['role'] ?? [], 'interne_super',
              userType: userType),
          magasin: magasins,
          password: '',
          date: data['createdAt'] ?? Timestamp.now(),
          magasinId: data['currentMagasinId'] ?? '',
          userType: userType,
        );
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des utilisateurs: $e');
      return [];
    }
  }

  Future<List<User>> getUsersNonAffectesByRolesAsync(
    List<String> roleNames, {
    String? userType,
    String? roleCategory,
  }) async {
    try {
      // Validation des paramètres d'entrée
      if (roleNames.isEmpty) {
        print(
            'ATTENTION: Liste de rôles vide fournie à getUsersNonAffectesByRolesAsync');
        return [];
      }

      List<User> utilisateursCorrespondants = [];

      // 1. REQUÊTE FIRESTORE - Utilisateurs non affectés
      Query query = _firestore
          .collection(_collectionPath)
          .where('isAffectedToMagasin', isEqualTo: false);

      // 2. FILTRAGE PAR TYPE D'UTILISATEUR (si spécifié)
      if (userType != null && userType.trim().isNotEmpty) {
        query = query.where('userType', isEqualTo: userType.trim());
      }

      QuerySnapshot snapshot = await query.get();

      print(
          '📊 ${snapshot.docs.length} utilisateurs non affectés trouvés dans la base');

      // 3. TRAITEMENT DE CHAQUE UTILISATEUR
      for (var doc in snapshot.docs) {
        try {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          String? docUserType = data['userType'];

          // Extraction des rôles par catégorie selon le type d'utilisateur
          List<String> rolesInternes = _extractRolesByCategory(
              data['role'] ?? [], 'interne',
              userType: docUserType);
          List<String> rolesExternes = _extractRolesByCategory(
              data['role'] ?? [], 'externe',
              userType: docUserType);
          List<String> rolesSuperUsers = _extractRolesByCategory(
              data['role'] ?? [], 'interne_super',
              userType: docUserType);

          // 4. VÉRIFICATION DES RÔLES SELON LA CATÉGORIE DEMANDÉE
          List<String> rolesToCheck = [];

          if (roleCategory == null) {
            // Si aucune catégorie spécifiée, vérifier dans toutes les catégories
            rolesToCheck = [
              ...rolesInternes,
              ...rolesExternes,
              ...rolesSuperUsers
            ];
          } else {
            // Vérifier seulement dans la catégorie spécifiée
            switch (roleCategory.toLowerCase()) {
              case 'interne':
                rolesToCheck = rolesInternes;
                break;
              case 'externe':
                rolesToCheck = rolesExternes;
                break;
              case 'interne_super':
                rolesToCheck = rolesSuperUsers;
                break;
              default:
                print('⚠️ Catégorie de rôle inconnue: $roleCategory');
                continue; // Passer à l'utilisateur suivant
            }
          }

          // 5. VÉRIFICATION SI L'UTILISATEUR A AU MOINS UN DES RÔLES RECHERCHÉS
          bool hasMatchingRole = roleNames.any((searchRole) => rolesToCheck.any(
              (userRole) =>
                  userRole.toLowerCase().trim() ==
                  searchRole.toLowerCase().trim()));

          if (!hasMatchingRole) {
            continue; // Passer à l'utilisateur suivant si aucun rôle ne correspond
          }

          // 6. DOUBLE VÉRIFICATION - S'assurer que l'utilisateur a bien des rôles internes
          bool hasInternalRoles =
              rolesInternes.isNotEmpty || rolesSuperUsers.isNotEmpty;

          if (!hasInternalRoles) {
            print('⚠️ Utilisateur ${data['nom']} ignoré: aucun rôle interne');
            continue;
          }

          // 7. CONSTRUCTION DE L'OBJET USER
          User user = User(
            idUtilisateur: doc.id,
            nomUtilisateur: data['nom'] ?? data['nomUtilisateur'] ?? '',
            telephone: data['telephone'] ?? '',
            photoUrl: data['photoUrl'] ?? '',
            estEnLigne: data['isOnline'] ?? false,
            estInterne: true, // Il a des rôles internes
            ville: data['ville'] ?? '',
            rolesInternes: rolesInternes,
            rolesExternes: rolesExternes,
            rolesSuperUsers: rolesSuperUsers,
            magasin: [], // Liste vide car non affecté
            password: '',
            date: data['createdAt'] ?? Timestamp.now(),
            magasinId: data['currentMagasinId'] ?? '',
            userType: docUserType,
          );

          utilisateursCorrespondants.add(user);
        } catch (e) {
          print('❌ Erreur lors du traitement de l\'utilisateur ${doc.id}: $e');
          continue; // Continuer avec l'utilisateur suivant
        }
      }

      // 8. TRI FINAL PAR NOM POUR UNE MEILLEURE UX
      utilisateursCorrespondants.sort((a, b) => a.nomUtilisateur
          .toLowerCase()
          .compareTo(b.nomUtilisateur.toLowerCase()));

      // 9. RÉSULTAT FINAL

      return utilisateursCorrespondants;
    } catch (e) {
      print('❌ Erreur dans getUsersNonAffectesByRolesAsync: $e');
      print('   - Rôles recherchés: $roleNames');
      print('   - Type utilisateur: $userType');
      print('   - Catégorie: $roleCategory');
      return [];
    }
  }

  Future<List<User>> getUsersNonAffectesBySingleRoleAsync(
    String roleName, {
    String? userType,
    String? roleCategory,
  }) async {
    return await getUsersNonAffectesByRolesAsync(
      [roleName],
      userType: userType,
      roleCategory: roleCategory,
    );
  }

  Future<List<User>> getUsersNonAffectesByTypeAndCategoryAsync(
    String userType,
    String roleCategory,
  ) async {
    try {
      // Récupérer tous les rôles de cette catégorie pour ce type d'utilisateur
      List<String> allRolesInCategory =
          getNomsRolesParCategorie(roleCategory, userType: userType);

      if (allRolesInCategory.isEmpty) {
        print(
            '⚠️ Aucun rôle trouvé pour le type "$userType" et la catégorie "$roleCategory"');
        return [];
      }

      return await getUsersNonAffectesByRolesAsync(
        allRolesInCategory,
        userType: userType,
        roleCategory: roleCategory,
      );
    } catch (e) {
      print('❌ Erreur dans getUsersNonAffectesByTypeAndCategoryAsync: $e');
      return [];
    }
  }

  // 🎯 MISE À JOUR DE getUtilisateursNonAdminAsync
  Future<List<User>> getUtilisateursNonAdminAsync() async {
    try {
      QuerySnapshot snapshot =
          await _firestore.collection(_collectionPath).get();
      List<User> usersNonAdmin = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String? userType = data['userType'];

        // Vérifier si l'utilisateur est admin
        bool isAdmin = false;
        if (data['role'] != null) {
          List<String> roles =
              (data['role'] as List).map((e) => e.toString()).toList();
          isAdmin = roles.any((role) => role.toLowerCase() == 'admin');
        }

        if (!isAdmin) {
          List<Magasin> magasins = [];
          if (data['magasinId'] != null) {
            // Logique pour récupérer les magasins
          }

          usersNonAdmin.add(User(
            idUtilisateur: doc.id,
            nomUtilisateur: data['nom'] ?? '',
            telephone: data['telephone'] ?? '',
            photoUrl: data['photoUrl'] ?? '',
            estEnLigne: data['isOnline'] ?? false,
            estInterne: data['isAffectedToMagasin'] ?? false,
            ville: data['ville'] ?? '',
            rolesInternes: _extractRolesByCategory(
                data['role'] ?? [], 'interne',
                userType: userType),
            rolesExternes: _extractRolesByCategory(
                data['role'] ?? [], 'externe',
                userType: userType),
            rolesSuperUsers: _extractRolesByCategory(
                data['role'] ?? [], 'interne_super',
                userType: userType),
            magasin: magasins,
            password: '',
            magasinId: data['currentMagasinId'] ?? '',
            date: data['createdAt'] ?? Timestamp.now(),
            userType: userType,
          ));
        }
      }

      return usersNonAdmin;
    } catch (e) {
      print('Erreur lors de la récupération des utilisateurs non-admin: $e');
      return [];
    }
  }

  // 🎯 MISE À JOUR DE getUtilisateurCompletAsync
  Future<User?> getUtilisateurCompletAsync(String userId) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection(_collectionPath).doc(userId).get();

      if (!doc.exists) {
        return null;
      }

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      String? userType = data['userType'];

      List<Magasin> magasins = [];
      if (data['magasinId'] != null) {
        // Récupérer le magasin
      }

      return User(
        idUtilisateur: doc.id,
        nomUtilisateur: data['nom'] ?? '',
        telephone: data['telephone'] ?? '',
        photoUrl: data['photoUrl'] ?? '',
        estEnLigne: data['isOnline'] ?? false,
        estInterne: data['isEmployee'] ?? false,
        ville: data['ville'] ?? '',
        rolesInternes: _extractRolesByCategory(data['role'] ?? [], 'interne',
            userType: userType),
        rolesExternes: _extractRolesByCategory(data['role'] ?? [], 'externe',
            userType: userType),
        rolesSuperUsers: _extractRolesByCategory(
            data['role'] ?? [], 'interne_super',
            userType: userType),
        magasin: magasins,
        password: '',
        date: data['createdAt'] ?? Timestamp.now(),
        magasinId: data['currentMagasinId'] ?? '',
        userType: userType,
      );
    } catch (e) {
      print('Erreur lors de la récupération de l\'utilisateur: $e');
      return null;
    }
  }

  /**
   * Retourne les utilisateurs internes qui sont soit dans le magasin spécifié,
   * soit ne sont dans aucun magasin.
   * 
   * @param magasinId L'ID du magasin pour lequel on veut filtrer les utilisateurs
   * @return Liste d'utilisateurs internes disponibles pour ce magasin
   */
  Future<List<User>> getUtilisateursDisponiblesPourMagasinAsync(
      String magasinId) async {
    try {
      // 1. Récupérer tous les utilisateurs non-admin
      List<User> tousLesUtilisateurs = await getUtilisateursNonAdminAsync();

      // 2. Filtrer pour ne garder que les utilisateurs internes
      List<User> utilisateursDisponibles = [];

      for (User user in tousLesUtilisateurs) {
        // Vérifier si l'utilisateur est interne (a au moins un rôle interne)
        bool estUtilisateurInterne = user.estInterne ||
            user.rolesInternes.isNotEmpty ||
            user.rolesSuperUsers.isNotEmpty;

        if (!estUtilisateurInterne) {
          // Ignorer les utilisateurs qui ne sont pas internes
          continue;
        }

        // Vérifier l'association actuelle de l'utilisateur avec un magasin
        bool estDansCeMagasin = false;
        bool estDansUnAutreMagasin = false;

        // Vérifier d'abord le champ magasinId si disponible
        if (user.magasinId?.isNotEmpty ?? false) {
          if (user.magasinId == magasinId) {
            estDansCeMagasin = true;
          } else {
            estDansUnAutreMagasin = true;
          }
        }

        // Vérifier aussi la liste des magasins si le champ magasinId n'est pas concluant
        if (!estDansCeMagasin &&
            !estDansUnAutreMagasin &&
            user.magasin.isNotEmpty) {
          for (var magasin in user.magasin) {
            String magasinIdFromList = '';

            // Extraire l'ID selon le type
            if (magasin is String) {
              magasinIdFromList = magasin
                  .id; // Assuming 'id' is the string property of 'Magasin'
            } else if (magasin is Map) {
              magasinIdFromList = magasin.id ?? '';
            } else if (magasin.id != null) {
              magasinIdFromList = magasin.id;
            }

            if (magasinIdFromList == magasinId) {
              estDansCeMagasin = true;
            } else if (magasinIdFromList.isNotEmpty) {
              estDansUnAutreMagasin = true;
            }
          }
        }

        // Règle de filtrage:
        // 1. Inclure les utilisateurs déjà dans ce magasin
        // 2. Inclure les utilisateurs qui ne sont dans aucun magasin
        if (estDansCeMagasin || (!estDansUnAutreMagasin && !user.estInterne)) {
          utilisateursDisponibles.add(user);
        }
      }

      // 3. Trier par nom pour une meilleure expérience utilisateur
      utilisateursDisponibles.sort((a, b) => a.nomUtilisateur
          .toLowerCase()
          .compareTo(b.nomUtilisateur.toLowerCase()));

      print(
          'DEBUG: ${utilisateursDisponibles.length} utilisateurs disponibles pour le magasin $magasinId');
      return utilisateursDisponibles;
    } catch (e) {
      print(
          'Erreur lors de la récupération des utilisateurs disponibles pour le magasin: $e');
      return [];
    }
  }

  // Fonction alternative avec une approche plus directe via Firestore
  Future<List<User>> getUtilisateursDisponiblesPourMagasinFirestoreAsync(
      String magasinId) async {
    try {
      List<User> utilisateursDisponibles = [];

      // 1. Récupérer les utilisateurs qui sont dans ce magasin
      QuerySnapshot usersInThisStore = await _firestore
          .collection(_collectionPath)
          .where('currentMagasinId', isEqualTo: magasinId)
          .get();

      for (var doc in usersInThisStore.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String? userType = data['userType'];

        // Vérifier si l'utilisateur a des rôles internes
        List<String> rolesInternes = _extractRolesByCategory(
            data['role'] ?? [], 'interne',
            userType: userType);
        List<String> rolesSuperUsers = _extractRolesByCategory(
            data['role'] ?? [], 'interne_super',
            userType: userType);

        if (rolesInternes.isNotEmpty || rolesSuperUsers.isNotEmpty) {
          utilisateursDisponibles.add(User(
            idUtilisateur: doc.id,
            nomUtilisateur: data['nom'] ?? '',
            telephone: data['telephone'] ?? '',
            photoUrl: data['photoUrl'] ?? '',
            estEnLigne: data['isOnline'] ?? false,
            estInterne: true,
            ville: data['ville'] ?? '',
            rolesInternes: rolesInternes,
            rolesExternes: _extractRolesByCategory(
                data['role'] ?? [], 'externe',
                userType: userType),
            rolesSuperUsers: rolesSuperUsers,
            magasin: [], // À remplir si nécessaire
            password: '',
            date: data['createdAt'] ?? Timestamp.now(),
            magasinId: data['currentMagasinId'] ?? '',
            userType: userType,
          ));
        }
      }

      // 2. Récupérer les utilisateurs qui ne sont dans aucun magasin
      QuerySnapshot usersWithNoStore = await _firestore
          .collection(_collectionPath)
          .where('isAffectedToMagasin', isEqualTo: false)
          .get();

      for (var doc in usersWithNoStore.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String? userType = data['userType'];

        // Vérifier si l'utilisateur a des rôles internes
        List<String> rolesInternes = _extractRolesByCategory(
            data['role'] ?? [], 'interne',
            userType: userType);
        List<String> rolesSuperUsers = _extractRolesByCategory(
            data['role'] ?? [], 'interne_super',
            userType: userType);

        if (rolesInternes.isNotEmpty || rolesSuperUsers.isNotEmpty) {
          utilisateursDisponibles.add(User(
            idUtilisateur: doc.id,
            nomUtilisateur: data['nom'] ?? '',
            telephone: data['telephone'] ?? '',
            photoUrl: data['photoUrl'] ?? '',
            estEnLigne: data['isOnline'] ?? false,
            estInterne: true,
            ville: data['ville'] ?? '',
            rolesInternes: rolesInternes,
            rolesExternes: _extractRolesByCategory(
                data['role'] ?? [], 'externe',
                userType: userType),
            rolesSuperUsers: rolesSuperUsers,
            magasin: [], // Vide car pas de magasin
            password: '',
            date: data['createdAt'] ?? Timestamp.now(),
            magasinId: '',
            userType: userType,
          ));
        }
      }

      // 3. Trier par nom
      utilisateursDisponibles.sort((a, b) => a.nomUtilisateur
          .toLowerCase()
          .compareTo(b.nomUtilisateur.toLowerCase()));

      return utilisateursDisponibles;
    } catch (e) {
      print(
          'Erreur lors de la récupération des utilisateurs disponibles pour le magasin: $e');
      return [];
    }
  }

  Future<List<User>> getUtilisateursInternesAsync() async {
    try {
      // Récupérer tous les utilisateurs non-admin d'abord
      List<User> usersNonAdmin = await getUtilisateursNonAdminAsync();

      // Filtrer pour ne garder que ceux qui ont au moins un rôle interne
      List<User> usersInternes = usersNonAdmin.where((user) {
        // Vérifier si l'utilisateur a au moins un rôle interne
        return user.rolesInternes.isNotEmpty || user.rolesSuperUsers.isNotEmpty;
      }).toList();

      return usersInternes;
    } catch (e) {
      print('Erreur lors de la récupération des utilisateurs internes: $e');
      return [];
    }
  }

  // Version alternative qui filtre à partir des utilisateurs non-admin
  Future<List<User>> getUtilisateursInternesNonAffectesAsync() async {
    try {
      // Récupérer tous les documents utilisateurs
      QuerySnapshot snapshot =
          await _firestore.collection(_collectionPath).get();

      List<User> usersInternesNonAffectes = [];

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String? userType = data['userType'];

        // Extraire les rôles par catégorie
        List<String> rolesInternes = _extractRolesByCategory(
            data['role'] ?? [], 'interne',
            userType: userType);
        List<String> rolesSuperUsers = _extractRolesByCategory(
            data['role'] ?? [], 'interne_super',
            userType: userType);

        // Vérifier si l'utilisateur a au moins un rôle interne
        bool hasInternalRoles =
            rolesInternes.isNotEmpty || rolesSuperUsers.isNotEmpty;

        // Vérifier s'il n'est pas affecté à un magasin
        bool isNotAffected = !(data['isAffectedToMagasin'] ?? false);

        // Debug
        print(
            'User ${data['nom']} - Rôles internes: $hasInternalRoles, Non affecté: $isNotAffected');

        // Si l'utilisateur a des rôles internes mais n'est pas affecté à un magasin
        if (hasInternalRoles && isNotAffected) {
          usersInternesNonAffectes.add(User(
            idUtilisateur: doc.id,
            nomUtilisateur: data['nom'] ?? '',
            telephone: data['telephone'] ?? '',
            photoUrl: data['photoUrl'] ?? '',
            estEnLigne: data['isOnline'] ?? false,
            estInterne:
                true, // Il a des rôles internes même s'il n'est pas affecté
            ville: data['ville'] ?? '',
            rolesInternes: rolesInternes,
            rolesExternes: _extractRolesByCategory(
                data['role'] ?? [], 'externe',
                userType: userType),
            rolesSuperUsers: rolesSuperUsers,
            magasin: [], // Liste vide car non affecté
            password: '',
            date: data['createdAt'] ?? Timestamp.now(),
            magasinId: data['currentMagasinId'] ?? '',
            userType: userType,
          ));
        }
      }

      return usersInternesNonAffectes;
    } catch (e) {
      print(
          'Erreur lors de la récupération des utilisateurs internes non affectés: $e');
      return [];
    }
  }

  // Méthodes de compatibilité (synchrones)
  List<User> getUtilisateursNonAdmin() {
    print(
        'ATTENTION: Vous utilisez getUtilisateursNonAdmin() qui est synchrone. Préférez getUtilisateursNonAdminAsync()');
    return [];
  }

  List<User> getUtilisateursInternes() {
    print(
        'ATTENTION: Vous utilisez getUtilisateursInternes() qui est synchrone. Préférez getUtilisateursInternesAsync()');
    return [];
  }

  List<User> getTousLesUtilisateurs() {
    print(
        'ATTENTION: Vous utilisez getTousLesUtilisateurs() qui est synchrone. Préférez getTousLesUtilisateursAsync()');
    return [];
  }

  User? getUtilisateurComplet(String userId) {
    print(
        'ATTENTION: Vous utilisez getUtilisateurComplet() qui est synchrone. Préférez getUtilisateurCompletAsync()');
    return null;
  }

  List<User> getUtilisateursNonAffectes() {
    print(
        'ATTENTION: Vous utilisez getUtilisateursNonAffectes() qui est synchrone. Préférez getUtilisateursInternesNonAffectesAsync()');
    return [];
  } // Méthodes de compatibilité pour l'activité des utilisateurs

  bool aEuActiviteRecente(String idUtilisateur) {
    return _derniereActivite[idUtilisateur] ?? false;
  }

  void reinitialiserActivite(String idUtilisateur) {
    _derniereActivite[idUtilisateur] = false;
  }

  // Méthodes de compatibilité pour la première connexion
  bool estPremiereConnexion(String userId) {
    return _premiereConnexion[userId] ?? true;
  }

  void marquerPremiereConnexionTerminee(String userId) {
    _premiereConnexion[userId] = false;
  }

  // Mettre à jour un utilisateur
  Future<bool> updateUtilisateurAsync(User user) async {
    try {
      // Combiner tous les rôles en une seule liste
      List<String> allRoles = [
        ...user.rolesInternes,
        ...user.rolesExternes,
        ...user.rolesSuperUsers
      ];

      Map<String, dynamic> userData = {
        'nom': user.nomUtilisateur,
        'telephone': user.telephone,
        'ville': user.ville,
        'isEmployee': user.estInterne,
        'role': allRoles,
        'active': true,
        'userType': user.userType,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Ajouter les données du magasin si présentes
      if (user.magasin.isNotEmpty) {
        userData['magasinId'] = user.magasin.first.id;
      }

      // Mettre à jour le statut en ligne
      userData['isOnline'] = user.estEnLigne;

      // Mise à jour dans Firestore
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: user.idUtilisateur,
        data: userData,
        merge: true,
      );

      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour de l\'utilisateur: $e');
      return false;
    }
  }

  // Mettre à jour le statut en ligne d'un utilisateur
  Future<bool> mettreAJourStatutEnLigneAsync(
      String idUtilisateur, bool estEnLigne) async {
    try {
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: idUtilisateur,
        data: {
          'isOnline': estEnLigne,
          'lastSeen': FieldValue.serverTimestamp(),
        },
        merge: true,
      );

      _derniereActivite[idUtilisateur] = true;
      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour du statut en ligne: $e');
      return false;
    }
  }

  // Rechercher des utilisateurs
  Future<List<User>> rechercherUtilisateursAsync(String terme) async {
    if (terme.isEmpty) return await getTousLesUtilisateursAsync();

    try {
      // Récupérer tous les utilisateurs
      List<User> allUsers = await getTousLesUtilisateursAsync();

      // Filtrer localement (pour une recherche plus avancée, utilisez Firestore queries)
      final termeRecherche = terme.toLowerCase();
      return allUsers
          .where((user) =>
              user.nomUtilisateur.toLowerCase().contains(termeRecherche) ||
              user.telephone.toLowerCase().contains(termeRecherche) ||
              user.ville.toLowerCase().contains(termeRecherche))
          .toList();
    } catch (e) {
      print('Erreur lors de la recherche d\'utilisateurs: $e');
      return [];
    }
  }

  // Supprimer un utilisateur
  Future<bool> supprimerUtilisateur(String idUtilisateur) async {
    try {
      await _firebaseHelper.deleteDocument(
        collectionPath: _collectionPath,
        documentId: idUtilisateur,
      );
      return true;
    } catch (e) {
      print('Erreur lors de la suppression de l\'utilisateur: $e');
      return false;
    }
  }

  // Méthode pour désactiver un utilisateur
  Future<bool> desactiverUtilisateur(String userId) async {
    try {
      return await bloquerUtilisateur(userId);
    } catch (e) {
      print('Erreur lors de la désactivation de l\'utilisateur: $e');
      return false;
    }
  }

  // Activer un utilisateur
  Future<bool> activerUtilisateur(String userId) async {
    try {
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: userId,
        data: {
          'active': true,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        merge: true,
      );
      return true;
    } catch (e) {
      print('Erreur lors de l\'activation de l\'utilisateur: $e');
      return false;
    }
  }

  // Bloquer un utilisateur
  Future<bool> bloquerUtilisateur(String idUtilisateur) async {
    try {
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: idUtilisateur,
        data: {
          'active': false,
          'blockedAt': FieldValue.serverTimestamp(),
        },
        merge: true,
      );
      return true;
    } catch (e) {
      print('Erreur lors du blocage de l\'utilisateur: $e');
      return false;
    }
  }

  // Vérifier si un utilisateur est actif
  Future<bool> isUserActive(String userId) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection(_collectionPath).doc(userId).get();

      if (!doc.exists) {
        return false;
      }

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      return data['active'] == true;
    } catch (e) {
      print('Erreur lors de la vérification du statut: $e');
      return false;
    }
  }

  // Statistiques
  Future<Map<String, int>> getStatistiquesAsync() async {
    try {
      List<User> users = await getTousLesUtilisateursAsync();

      return {
        'nombreTotal': users.length,
        'nombreEnLigne': users.where((user) => user.estEnLigne).length,
        'nombreInternes': users.where((user) => user.estInterne).length,
        'nombreExternes': users.where((user) => !user.estInterne).length,
      };
    } catch (e) {
      print('Erreur lors de la récupération des statistiques: $e');
      return {
        'nombreTotal': 0,
        'nombreEnLigne': 0,
        'nombreInternes': 0,
        'nombreExternes': 0,
      };
    }
  }

  // Obtenir tous les rôles d'un utilisateur
  Future<List<Role>> getRolesForUserAsync(String userId) async {
    User? user = await getUtilisateurCompletAsync(userId);
    if (user == null) return [];

    List<Role> allRoles = [];

    // Obtenir le type d'utilisateur pour utiliser les bons rôles
    String? userType = user.userType;

    // Ajouter les rôles internes
    for (var roleName in user.rolesInternes) {
      allRoles.add(Role(
          id: 'role_${roleName.replaceAll(' ', '_').toLowerCase()}',
          nom: roleName,
          categorie: 'interne'));
    }

    // Ajouter les rôles externes
    for (var roleName in user.rolesExternes) {
      allRoles.add(Role(
          id: 'role_${roleName.replaceAll(' ', '_').toLowerCase()}',
          nom: roleName,
          categorie: 'externe'));
    }

    // Ajouter les super rôles
    for (var roleName in user.rolesSuperUsers) {
      allRoles.add(Role(
          id: 'role_${roleName.replaceAll(' ', '_').toLowerCase()}',
          nom: roleName,
          categorie: 'interne_super'));
    }

    return allRoles;
  }

  // Méthodes de compatibilité synchrones
  bool updateUtilisateurComplet(User updatedUser) {
    print(
        'ATTENTION: Vous utilisez updateUtilisateurComplet() qui est synchrone. Préférez updateUtilisateurAsync()');
    return false;
  }

  bool mettreAJourUtilisateur(User utilisateur) {
    print(
        'ATTENTION: Vous utilisez mettreAJourUtilisateur() qui est synchrone. Préférez updateUtilisateurAsync()');
    return false;
  }

  bool mettreAJourStatutEnLigne(String idUtilisateur, bool estEnLigne) {
    print(
        'ATTENTION: Vous utilisez mettreAJourStatutEnLigne() qui est synchrone. Préférez mettreAJourStatutEnLigneAsync()');
    return false;
  }

  List<User> rechercherUtilisateurs(String terme) {
    print(
        'ATTENTION: Vous utilisez rechercherUtilisateurs() qui est synchrone. Préférez rechercherUtilisateursAsync()');
    return [];
  }

  List<Role> getRolesForUser(String userId) {
    print(
        'ATTENTION: Vous utilisez getRolesForUser() qui est synchrone. Préférez getRolesForUserAsync()');
    return [];
  }

  // Getters de compatibilité (à utiliser avec précaution)
  int get nombreTotal => 0;
  int get nombreEnLigne => 0;
  int get nombreInternes => 0;
  int get nombreExternes => 0;
}
