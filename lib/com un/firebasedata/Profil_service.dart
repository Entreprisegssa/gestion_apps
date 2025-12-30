import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_roles.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';


class ProfilService {
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final _collectionPath = 'appsusers';
  final _auth = FirebaseAuth.instance;

  // Instances des classes de données de rôles
  final DonneesRoles _donneesRoles = DonneesRoles();
  final DonneesRolesCom _donneesRolesCom = DonneesRolesCom();
  final DonneesRolesYedie _donneesRolesYedie = DonneesRolesYedie();

  // Singleton pattern
  static final ProfilService _instance = ProfilService._internal();
  factory ProfilService() => _instance;
  ProfilService._internal();

  // Obtenir l'ID de l'utilisateur actuellement connecté
  get currentUserId => _auth.currentUser?.uid;

  // Récupérer les données complètes de l'utilisateur connecté
  Future<Map<dynamic, dynamic>> getCurrentUserProfile() async {
    if (currentUserId == null) {
      return {
        'success': false,
        'message': 'Aucun utilisateur connecté',
        'data': null
      };
    }

    return getUserProfile(currentUserId);
  }

  // Récupérer les données d'un utilisateur spécifique par ID
  Future<Map<dynamic, dynamic>> getUserProfile(userId) async {
    try {
      // Récupérer le document utilisateur depuis Firestore
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return {
          'success': false,
          'message': 'Utilisateur non trouvé dans la base de données',
          'data': null
        };
      }

      // Convertir les données du document en Map
      Map<dynamic, dynamic> userData = userDoc.data() as Map<dynamic, dynamic>;

      // Si l'utilisateur est associé à un magasin, récupérer les informations du magasin
      var magasinId = userData['magasinId'];
      var magasinName = 'Non assigné';

      if (magasinId != null) {
        try {
          DocumentSnapshot magasinDoc = await FirebaseFirestore.instance
              .collection('magasins')
              .doc(magasinId)
              .get();

          if (magasinDoc.exists) {
            Map<dynamic, dynamic> magasinData =
                magasinDoc.data() as Map<dynamic, dynamic>;
            magasinName = magasinData['nom'] ?? 'Magasin sans nom';
          }
        } catch (e) {
          print('Erreur lors de la récupération du magasin: $e');
        }
      }

      // Obtenir les permissions et booléens de rôles
      var roleData = _processRoles(userData['role']);
      var mainRole = roleData['mainRole'];
      var permissions = roleData['permissions'];
      var roleFlags = roleData['roleFlags'];

      // Formater les données pour l'affichage dans le profil
      Map<dynamic, dynamic> profileData = {
        'name': userData['nom'] ?? 'Nom non défini',
        'phone': userData['telephone'] ?? 'Téléphone non défini',
        'password': '********', // Le mot de passe est toujours masqué
        'city': userData['ville'] ?? 'Ville non définie',
        'store': magasinName,
        'role': mainRole, // Rôle principal formaté
        'permissions': permissions, // Liste des permissions
        'roleFlags':
            roleFlags, // Booléens par rôle pour les restrictions d'accès
        'photoUrl':
            userData['photoUrl'], // URL de la photo de profil si disponible
        'active': userData['active'] ?? true,
        'isEmployee': userData['isEmployee'] ?? true,
        'raw': userData // Conserver les données brutes si nécessaire
      };

      return {
        'success': true,
        'message': 'Profil utilisateur récupéré avec succès',
        'data': profileData
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de la récupération du profil: $e',
        'data': null
      };
    }
  }

  // Traiter les rôles pour obtenir le rôle principal, les permissions et les drapeaux de rôle
  Map<String, dynamic> _processRoles(dynamic roles) {
    // Par défaut, pas de permissions
    Map<String, bool> roleFlags =
        _getDefaultRoleFlags(grantAllPermissions: false);

    // Convertir les rôles en liste d'IDs ou de noms
    List<String> rolesList = _convertRolesToList(roles);

    // Définir les drapeaux de rôle spécifiques basés sur les rôles attribués
    roleFlags = _setRoleFlags(rolesList, roleFlags);

    // Déterminer le rôle principal et les permissions visibles
    var roleResults = _determineMainRoleAndPermissions(rolesList, roleFlags);
    String mainRole = roleResults['mainRole'];
    List<String> permissions = roleResults['permissions'];

    return {
      'mainRole': mainRole,
      'permissions': permissions,
      'roleFlags': roleFlags
    };
  }

  // Initialiser tous les drapeaux de rôle avec des valeurs par défaut
  Map<String, bool> _getDefaultRoleFlags({bool grantAllPermissions = false}) {
    return {
      // Rôles principaux
      'isAdmin': false,
      'isGerant': false,
      'isInterne': false,
      'isInterneSuper': false,
      'isExterne': false,
      'isVendeur': false,
      'isControleur': false,

      // Rôles par environnement
      'isRolesUn': false,
      'isRolesYedie': false,
      'isGerantMagasinRolesUn': false,
      'isGerantMagasinRolesYedie': false,

      // Rôles spécialisés par système
      'isVendeurRolesUn': false,
      'isVendeurRolesYedie': false,
      'isResponsableStockRolesUn': false,
      'isResponsableStockRolesYedie': false,
      'isComptableRolesUn': false,
      'isComptableRolesYedie': false,

      // Permissions spécifiques - Environnement principal (DonneesRoles)
      'canSell': grantAllPermissions,
      'canManageStock': grantAllPermissions,
      'canManageTransfers': grantAllPermissions,
      'canManagePrices': grantAllPermissions,
      'canManageProducts': grantAllPermissions,
      'canManageStores': grantAllPermissions,
      'canManageAccounts': grantAllPermissions,

      // Permissions RolesUn (DonneesRolesCom)
      'canMakeEntries': grantAllPermissions,
      'canRealizeExits': grantAllPermissions,
      'canManageProductsAndCategories': grantAllPermissions,
      'canAccessReports': grantAllPermissions,

      // Permissions RolesYedie (DonneesRolesYedie)
      'canManageProductEntries': grantAllPermissions,
      'canRealizeProductExits': grantAllPermissions,
      'canManageProductsAndCategoriesYedie': grantAllPermissions,
      'canManageCompanies': grantAllPermissions,
      'canManageReports': grantAllPermissions,
    };
  }

  // Convertir l'objet rôles en liste
  List<String> _convertRolesToList(dynamic roles) {
    if (roles is List) {
      return List<String>.from(roles.map((r) => r.toString()));
    } else if (roles is String) {
      return [roles.toString()];
    }
    return [];
  }

  // Rechercher un rôle par ID ou nom dans toutes les classes de données
  Role? _findRoleByIdOrName(String roleIdOrName) {
    // Gestion des rôles spéciaux qui ne sont pas dans les classes de données
    if (roleIdOrName.toLowerCase() == 'admin') {
      return Role(id: 'admin', nom: 'Administrateur', categorie: 'special');
    }

    // Recherche par ID d'abord
    Role? role = _donneesRoles.getRoleParId(roleIdOrName);
    if (role != null) return role;

    role = _donneesRolesCom.getRoleParId(roleIdOrName);
    if (role != null) return role;

    role = _donneesRolesYedie.getRoleParId(roleIdOrName);
    if (role != null) return role;

    // Recherche par nom (insensible à la casse)
    String searchName = roleIdOrName.toLowerCase();

    // Dans DonneesRoles
    for (var r in _donneesRoles.getTousRoles()) {
      if (r.nom.toLowerCase() == searchName) return r;
    }

    // Dans DonneesRolesCom
    for (var r in _donneesRolesCom.getTousRoles()) {
      if (r.nom.toLowerCase() == searchName) return r;
    }

    // Dans DonneesRolesYedie
    for (var r in _donneesRolesYedie.getTousRoles()) {
      if (r.nom.toLowerCase() == searchName) return r;
    }

    return null;
  }

  // Définir les drapeaux booléens selon les rôles de l'utilisateur
  Map<String, bool> _setRoleFlags(
      List<String> rolesList, Map<String, bool> flags) {
    print("Rôles à traiter: $rolesList");

    List<Role> foundRoles = [];

    // Première étape : identifier tous les rôles valides
    for (var roleIdOrName in rolesList) {
      Role? role = _findRoleByIdOrName(roleIdOrName);
      if (role != null) {
        foundRoles.add(role);
        print(
            "Rôle trouvé: ${role.nom} (ID: ${role.id}, Catégorie: ${role.categorie})");
      } else {
        print("Rôle non trouvé: $roleIdOrName");
      }
    }

    // Deuxième étape : traiter les rôles par ID pour éviter les ambiguïtés
    for (var role in foundRoles) {
      _processRoleById(role, flags);
    }

    // Troisième étape : logique de détermination des rôles complexes
    _determineComplexRoles(foundRoles, flags);

    print("Flags après traitement: $flags");
    return flags;
  }

  // Traiter un rôle spécifique par son ID
  void _processRoleById(Role role, Map<String, bool> flags) {
    switch (role.id) {
      // === RÔLES SPÉCIAUX (non définis dans les classes de données) ===
      case 'admin':
        flags['isAdmin'] = true;
        _enableAllPermissions(flags);
        break;

      // === ENVIRONNEMENT PRINCIPAL (DonneesRoles) ===
      case 'r001': // Peut vendre
        flags['canSell'] = true;
        flags['isVendeur'] = true;
        break;

      case 'r002': // Peut gérer les entrée en stock
        flags['canManageStock'] = true;
        break;

      case 'r003': // Peut gérer les transferts de produits
        flags['canManageTransfers'] = true;
        break;

      case 'r005': // Peut gérer les prix de ventes
        flags['canManagePrices'] = true;
        break;

      case 'r10': // Contrôleur
        flags['isControleur'] = true;
        flags['canManageTransfers'] = true;
        break;

      case 'r007': // Peut gérer les produits
        flags['canManageProducts'] = true;
        break;

      case 'r008': // Peut gérer les magasins
        flags['canManageStores'] = true;
        break;

      case 'r009': // Peut gérer sous comptes
        flags['canManageAccounts'] = true;
        break;

      // === ENVIRONNEMENT ROLESUN (DonneesRolesCom) ===
      case 'ru001': // Peut faire des entrées
        flags['canMakeEntries'] = true;
        flags['isRolesUn'] = true;
        flags['isResponsableStockRolesUn'] = true;
        break;

      case 'ru002': // Peut réaliser des sorties
        flags['canRealizeExits'] = true;
        flags['isRolesUn'] = true;
        flags['isVendeurRolesUn'] = true;
        break;

      case 'ru003': // Peut gérer les produits et catégories
        flags['canManageProductsAndCategories'] = true;
        flags['isRolesUn'] = true;
        break;

      case 'ru004': // Peut consulter les rapport
        flags['canAccessReports'] = true;
        flags['isRolesUn'] = true;
        flags['isComptableRolesUn'] = true;
        break;

      // === ENVIRONNEMENT ROLESYEDIE (DonneesRolesYedie) ===
      case 'ry001': // Gérant des entrées de produits
        flags['canManageProductEntries'] = true;
        flags['isRolesYedie'] = true;
        flags['isResponsableStockRolesYedie'] = true;
        break;

      case 'ry002': // Réalisateur des sorties de produits
        flags['canRealizeProductExits'] = true;
        flags['isRolesYedie'] = true;
        flags['isVendeurRolesYedie'] = true;
        break;

      case 'ry003': // Gérant des produits et catégories
        flags['canManageProductsAndCategoriesYedie'] = true;
        flags['isRolesYedie'] = true;
        break;

      case 'ry004': // Gérant des entreprises
        flags['canManageCompanies'] = true;
        flags['isRolesYedie'] = true;
        break;

      case 'ry005': // Gérant des rapports
        flags['canManageReports'] = true;
        flags['isRolesYedie'] = true;
        flags['isComptableRolesYedie'] = true;
        break;
    }
  }

  // Déterminer les rôles complexes basés sur les combinaisons de rôles
  void _determineComplexRoles(List<Role> foundRoles, Map<String, bool> flags) {
    // Vérification pour admin (tous les rôles de l'environnement principal externe)
    List<String> adminRoleIds = ['r007', 'r008', 'r009'];
    bool hasAllAdminRoles =
        adminRoleIds.every((id) => foundRoles.any((role) => role.id == id));

    if (hasAllAdminRoles) {
      flags['isAdmin'] = true;
      _enableAllPermissions(flags);
      return; // Les admins ont tous les droits
    }

    // Vérification des catégories pour les rôles automatiques
    bool hasInterneSuperRoles =
        foundRoles.any((role) => role.categorie == 'interne_super');
    if (hasInterneSuperRoles) {
      flags['isInterneSuper'] = true;
      flags['canSell'] = true;
      flags['canManageStock'] = true;
      flags['canManageTransfers'] = true;
      flags['canManagePrices'] = true;
    }

    bool hasExterneRoles =
        foundRoles.any((role) => role.categorie == 'externe');
    if (hasExterneRoles) {
      flags['isExterne'] = true;
    }

    // Logique pour déterminer le gérant classique
    List<String> gerantRoleIds = [
      'r001',
      'r002',
      'r003'
    ]; // vendre, stock, transferts
    int gerantRolesCount = gerantRoleIds
        .where((id) => foundRoles.any((role) => role.id == id))
        .length;

    if (gerantRolesCount >= 2 &&
        !flags['isAdmin']! &&
        !flags['isControleur']!) {
      flags['isGerant'] = true;
      flags['canSell'] = true; // Un gérant peut toujours vendre

      // Un gérant n'est pas un simple vendeur
      if (flags['isVendeur']!) {
        flags['isVendeur'] = false;
      }
    }

    // Logique pour RolesUn - Gérant de magasin
    List<String> rolesUnIds = ['ru001', 'ru002', 'ru003'];
    int rolesUnCount = rolesUnIds
        .where((id) => foundRoles.any((role) => role.id == id))
        .length;
    bool hasReportsAccessUn = flags['canAccessReports']!;

    if (rolesUnCount == 3 && hasReportsAccessUn) {
      flags['isGerantMagasinRolesUn'] = true;
    }

    // Logique pour RolesYedie - Gérant de magasin
    List<String> rolesYedieIds = ['ry001', 'ry002', 'ry003', 'ry004'];
    int rolesYedieCount = rolesYedieIds
        .where((id) => foundRoles.any((role) => role.id == id))
        .length;
    bool hasReportsAccessYedie = flags['canManageReports']!;

    if (rolesYedieCount == 4 && hasReportsAccessYedie) {
      flags['isGerantMagasinRolesYedie'] = true;
    }
  }

  // Activer toutes les permissions
  void _enableAllPermissions(Map<String, bool> flags) {
    flags.forEach((key, value) {
      flags[key] = true;
    });
  }

  // Déterminer le rôle principal et les permissions en fonction des rôles et des flags
  Map<String, dynamic> _determineMainRoleAndPermissions(
      List<String> rolesList, Map<String, bool> roleFlags) {
    // Déterminer le rôle principal basé sur la hiérarchie
    String mainRole = 'Utilisateur';

    // Priorité de détermination du rôle principal
    if (roleFlags['isAdmin'] == true) {
      mainRole = 'Administrateur';
    } else if (roleFlags['isControleur'] == true) {
      mainRole = 'Contrôleur';
    } else if (roleFlags['isGerant'] == true) {
      mainRole = 'Gérant';
    } else if (roleFlags['isGerantMagasinRolesYedie'] == true) {
      mainRole = 'Gérant Yedie';
    } else if (roleFlags['isGerantMagasinRolesUn'] == true) {
      mainRole = 'Gérant Com2';
    } else if (roleFlags['isComptableRolesYedie'] == true) {
      mainRole = 'Comptable Yedie';
    } else if (roleFlags['isComptableRolesUn'] == true) {
      mainRole = 'Comptable Com2';
    } else if (roleFlags['isResponsableStockRolesYedie'] == true) {
      mainRole = 'Responsable Stock Yedie';
    } else if (roleFlags['isResponsableStockRolesUn'] == true) {
      mainRole = 'Responsable Stock Com2';
    } else if (roleFlags['isVendeurRolesYedie'] == true) {
      mainRole = 'Vendeur Yedie';
    } else if (roleFlags['isVendeurRolesUn'] == true) {
      mainRole = 'Vendeur Com2';
    } else if (roleFlags['isRolesYedie'] == true) {
      mainRole = 'Utilisateur Yedie';
    } else if (roleFlags['isRolesUn'] == true) {
      mainRole = 'Utilisateur Com2';
    } else if (roleFlags['isInterneSuper'] == true) {
      mainRole = 'Super Utilisateur Interne';
    } else if (roleFlags['isExterne'] == true) {
      mainRole = 'Administrateur Externe';
    } else if (roleFlags['isVendeur'] == true) {
      mainRole = 'Vendeur';
    }

    // Génération des permissions visibles basées sur les rôles attribués
    List<String> permissions = [];

    // Permissions environnement principal
    if (roleFlags['canSell'] == true) {
      permissions.add('Peut vendre');
    }
    if (roleFlags['canManageStock'] == true) {
      permissions.add('Peut gérer les entrée en stock');
    }
    if (roleFlags['canManageTransfers'] == true) {
      permissions.add('Peut gérer les transferts de produits');
    }
    if (roleFlags['canManagePrices'] == true) {
      permissions.add('Peut gérer les prix de ventes');
    }
    if (roleFlags['canManageProducts'] == true) {
      permissions.add('Peut gérer les produits');
    }
    if (roleFlags['canManageStores'] == true) {
      permissions.add('Peut gérer les magasins');
    }
    if (roleFlags['canManageAccounts'] == true) {
      permissions.add('Peut gérer sous comptes');
    }

    // Permissions RolesUn (Com2)
    if (roleFlags['canMakeEntries'] == true) {
      permissions.add('Peut faire des entrées');
    }
    if (roleFlags['canRealizeExits'] == true) {
      permissions.add('Peut réaliser des sorties');
    }
    if (roleFlags['canManageProductsAndCategories'] == true) {
      permissions.add('Peut gérer les produits et catégories');
    }
    if (roleFlags['canAccessReports'] == true) {
      permissions.add('Peut consulter les rapport');
    }

    // Permissions RolesYedie
    if (roleFlags['canManageProductEntries'] == true) {
      permissions.add('Gérant des entrées de produits');
    }
    if (roleFlags['canRealizeProductExits'] == true) {
      permissions.add('Réalisateur des sorties de produits');
    }
    if (roleFlags['canManageProductsAndCategoriesYedie'] == true) {
      permissions.add('Gérant des produits et catégories');
    }
    if (roleFlags['canManageCompanies'] == true) {
      permissions.add('Gérant des entreprises');
    }
    if (roleFlags['canManageReports'] == true) {
      permissions.add('Gérant des rapports');
    }

    // Pour les administrateurs, simplifier l'affichage
    if (roleFlags['isAdmin'] == true) {
      permissions = ['Toutes les permissions'];
    }

    return {'mainRole': mainRole, 'permissions': permissions};
  }

  // Déconnexion de l'utilisateur
  Future<Map<dynamic, dynamic>> logout() async {
    try {
      await _auth.signOut();
      return {'success': true, 'message': 'Déconnexion réussie'};
    } catch (e) {
      return {'success': false, 'message': 'Erreur lors de la déconnexion: $e'};
    }
  }
}
