class Utils {
  /// Vérifie si un utilisateur est affecté à un magasin et détermine son rôle
  static Map<String, dynamic> checkUserMagasinStatus(
      Map<String, dynamic> userData) {
    // Vérifier si l'utilisateur existe et a un ID
    final String? userId = userData['userId'];
    if (userId == null) {
      return {
        'isInMagasin': false,
        'magasinId': null,
        'userId': null,
        'userName': '',
        'isGerant': false,
        'isVendeur': false,
        'isAdmin': false,
        'isControleur': false, // Ajout du rôle contrôleur
      };
    }

    // Récupérer l'ID du magasin
    final String? magasinId =
        userData['currentMagasinId'] ?? userData['magasinId'];

    // L'utilisateur est dans un magasin si:
    // 1. Au moins une des deux propriétés est true OU
    // 2. L'ID du magasin est défini et non vide
    final bool isAffectedToMagasin = userData['isAffectedToMagasin'] ?? false;
    final bool affecterMagasin = userData['affecterMagasin'] ?? false;
    final bool hasMagasinId = magasinId != null && magasinId.isNotEmpty;

    // Considérer l'utilisateur dans un magasin si l'un des critères est rempli
    final bool isInMagasin =
        isAffectedToMagasin || affecterMagasin || hasMagasinId;

    // Déterminer les rôles de l'utilisateur
    bool isGerant = false;
    bool isVendeur = false;
    bool isAdmin = false;
    bool isControleur = false; // Ajout du rôle contrôleur

    // Vérifier les rôles dans le tableau 'role' si présent
    if (userData.containsKey('role') && userData['role'] is List) {
      List<dynamic> roles = userData['role'];

      // Un utilisateur est administrateur s'il a le rôle "admin"
      isAdmin = roles.contains("admin");

      // Un utilisateur est contrôleur s'il a le rôle "controleur" (avec ou sans accents)
      isControleur = roles.contains("controleur") ||
          roles.contains("contrôleur") ||
          roles.contains("contrôle");

      // Si l'utilisateur n'est ni admin ni contrôleur, vérifier s'il est gérant
      if (!isAdmin && !isControleur) {
        // Un utilisateur est considéré comme gérant s'il a au moins 2 des 3 permissions internes
        int internPermissionsCount = 0;
        if (roles.contains("Peut vendre")) internPermissionsCount++;
        if (roles.contains("Peut gérer les entrée en stock"))
          internPermissionsCount++;
        if (roles.contains("Peut gérer les transferts de produits"))
          internPermissionsCount++;

        isGerant = internPermissionsCount >= 2;
      }

      // Un utilisateur est considéré comme vendeur s'il a uniquement la permission "Peut vendre"
      // et n'est ni admin, ni contrôleur, ni gérant
      isVendeur = roles.contains("Peut vendre") &&
          !isAdmin &&
          !isControleur &&
          !isGerant;
    }

    return {
      'isInMagasin': isInMagasin,
      'magasinId': magasinId,
      'userId': userId,
      'userName': userData['nom'] ?? '',
      'isGerant': isGerant,
      'isVendeur': isVendeur,
      'isAdmin': isAdmin,
      'isControleur': isControleur, // Ajout du rôle contrôleur
    };
  }

  /// Version alternative qui retourne directement un booléen
  /// si on veut juste savoir si l'utilisateur est dans un magasin
  static bool isUserInMagasin(Map<String, dynamic> userData) {
    final bool isAffectedToMagasin = userData['isAffectedToMagasin'] ?? false;
    final bool affecterMagasin = userData['affecterMagasin'] ?? false;
    final String? magasinId =
        userData['currentMagasinId'] ?? userData['magasinId'];
    final bool hasMagasinId = magasinId != null && magasinId.isNotEmpty;

    return isAffectedToMagasin || affecterMagasin || hasMagasinId;
  }

  /// Récupère l'ID du magasin d'un utilisateur s'il est affecté
  static String? getUserMagasinId(Map<String, dynamic> userData) {
    if (isUserInMagasin(userData)) {
      return userData['currentMagasinId'] ?? userData['magasinId'];
    }
    return null;
  }

  /// Vérifie si l'utilisateur est un gérant de magasin
  static bool isUserGerant(Map<String, dynamic> userData) {
    if (userData.containsKey('role') && userData['role'] is List) {
      List<dynamic> roles = userData['role'];

      // Vérifier d'abord que l'utilisateur n'est ni admin ni contrôleur
      if (roles.contains("admin") ||
          roles.contains("controleur") ||
          roles.contains("contrôleur") ||
          roles.contains("contrôle")) {
        return false;
      }

      // Un gérant a au moins 2 des 3 permissions internes
      int internPermissionsCount = 0;
      if (roles.contains("Peut vendre")) internPermissionsCount++;
      if (roles.contains("Peut gérer les entrée en stock"))
        internPermissionsCount++;
      if (roles.contains("Peut gérer les transferts de produits"))
        internPermissionsCount++;

      return internPermissionsCount >= 2;
    }
    return false;
  }

  /// Vérifie si l'utilisateur est un contrôleur
  static bool isUserControleur(Map<String, dynamic> userData) {
    if (userData.containsKey('role') && userData['role'] is List) {
      List<dynamic> roles = userData['role'];
      return roles.contains("controleur") ||
          roles.contains("contrôleur") ||
          roles.contains("contrôle");
    }
    return false;
  }

  /// Vérifie si l'utilisateur est un simple vendeur
  static bool isUserVendeur(Map<String, dynamic> userData) {
    if (userData.containsKey('role') && userData['role'] is List) {
      List<dynamic> roles = userData['role'];

      // Vérifier d'abord que l'utilisateur n'est ni admin, ni contrôleur, ni gérant
      if (isUserAdmin(userData) ||
          isUserControleur(userData) ||
          isUserGerant(userData)) {
        return false;
      }

      // Un simple vendeur a la permission "Peut vendre"
      return roles.contains("Peut vendre");
    }
    return false;
  }

  /// Vérifie si l'utilisateur est un administrateur
  static bool isUserAdmin(Map<String, dynamic> userData) {
    if (userData.containsKey('role') && userData['role'] is List) {
      List<dynamic> roles = userData['role'];
      return roles.contains("admin");
    }
    return false;
  }

  /// Obtient le rôle principal de l'utilisateur sous forme de chaîne
  static String getUserRoleName(Map<String, dynamic> userData) {
    if (isUserAdmin(userData)) return "Administrateur";
    if (isUserControleur(userData)) return "Contrôleur";
    if (isUserGerant(userData)) return "Gérant";
    if (isUserVendeur(userData)) return "Vendeur";
    return "Utilisateur";
  }
}
