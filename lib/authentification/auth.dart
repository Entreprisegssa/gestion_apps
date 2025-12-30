import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections pour les différents types d'utilisateurs
  static const String COLLECTION_ADMIN_GSSA = 'admingssa';
  static const String COLLECTION_apps_USERS = 'appsusers';

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Méthode pour obtenir le stream d'état d'utilisateur complet (avec type)
  Stream<Map<String, dynamic>?> get userStateStream =>
      _auth.authStateChanges().asyncMap((User? user) async {
        if (user == null) {
          return null;
        }

        final userType = await _getUserType(user.uid);
        return {
          'user': user,
          'userType': userType,
        };
      });

  /// Convertit un numéro de téléphone en format email
  /// Example: "0102030405" -> "0102030405@gestion-apps.com"
  String _convertPhoneToEmail(String phone) {
    // Nettoyer le numéro de téléphone (enlever les espaces et tirets)
    String cleanPhone = phone.replaceAll(RegExp(r'[\s-]'), '');

    // Si le numéro commence par +225, le supprimer
    if (cleanPhone.startsWith('+225')) {
      cleanPhone = cleanPhone.substring(4);
    }
    // Si le numéro commence par 225, le supprimer
    else if (cleanPhone.startsWith('225')) {
      cleanPhone = cleanPhone.substring(3);
    }

    return '$cleanPhone@gestion-apps.com';
  }

  /// Vérifie si le numéro de téléphone est valide
  bool _isValidPhoneNumber(String phone) {
    // Nettoyer le numéro
    String cleanPhone = phone.replaceAll(RegExp(r'[\s-]'), '');

    // Vérifier si le numéro (sans code pays) a 10 chiffres
    if (cleanPhone.startsWith('+225') || cleanPhone.startsWith('225')) {
      cleanPhone = cleanPhone.replaceAll(RegExp(r'^\+225|^225'), '');
    }

    // Vérifier que le numéro contient exactement 10 chiffres
    return RegExp(r'^\d{10}$').hasMatch(cleanPhone);
  }

  /// Vérifie dans quelle collection se trouve l'utilisateur
  /// et retourne son type (admingssa ou appsusers)
  Future<String?> _getUserType(String uid) async {
    try {
      // Vérifier si l'utilisateur est dans la collection admingssa
      final adminDoc =
          await _firestore.collection(COLLECTION_ADMIN_GSSA).doc(uid).get();
      if (adminDoc.exists) {
        return COLLECTION_ADMIN_GSSA;
      }

      // Vérifier si l'utilisateur est dans la collection appsusers
      final userDoc =
          await _firestore.collection(COLLECTION_apps_USERS).doc(uid).get();
      if (userDoc.exists) {
        return COLLECTION_apps_USERS;
      }

      // Utilisateur non trouvé dans les collections
      return null;
    } catch (e) {
      print('Erreur lors de la vérification du type d\'utilisateur: $e');
      return null;
    }
  }

  /// Connexion avec numéro de téléphone et mot de passe
  Future<Map<String, dynamic>> signInWithPhone({
    required String phone,
    required String password,
  }) async {
    if (!_isValidPhoneNumber(phone)) {
      throw 'Numéro de téléphone invalide. Veuillez entrer un numéro à 10 chiffres.';
    }

    try {
      final email = _convertPhoneToEmail(phone);
      final UserCredential userCredential =
          await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Vérifier le type d'utilisateur
      final String? userType = await _getUserType(userCredential.user!.uid);

      return {
        'credential': userCredential,
        'userType': userType,
      };
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Création de compte avec numéro de téléphone et mot de passe
  Future<UserCredential?> createAccountWithPhone({
    required String phone,
    required String password,
  }) async {
    if (!_isValidPhoneNumber(phone)) {
      throw 'Numéro de téléphone invalide. Veuillez entrer un numéro à 10 chiffres.';
    }

    try {
      final email = _convertPhoneToEmail(phone);
      final UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // /// Déconnexion
  // Future<void> signOut() async {
  //   await _auth.signOut();
  // }

  /// Déconnexion
  Future<void> signOut() async {
    final user = currentUser;

    // Déconnexion de Firebase Auth
    await _auth.signOut();

    // Si nous connaissons l'utilisateur qui se déconnecte, nous pouvons effacer spécifiquement ses préférences
    if (user != null) {
      try {
        final prefs = await SharedPreferences.getInstance();

        // Option 1: Effacer uniquement les préférences liées à cet utilisateur
        await prefs.remove('hasSeenRoles_${user.uid}');
        // Ajouter ici d'autres préférences spécifiques à l'utilisateur à effacer

        // Option 2: Effacer toutes les préférences (attention, cela efface tout pour tous les utilisateurs)
        // await prefs.clear();
      } catch (e) {
        print('Erreur lors du nettoyage des préférences: $e');
      }
    }
  }

  /// Obtenir l'utilisateur actuel
  User? get currentUser => _auth.currentUser;

  /// Vérifier si l'utilisateur est connecté
  bool isUserLoggedIn() {
    return currentUser != null;
  }

  /// Obtenir le type d'utilisateur actuellement connecté
  Future<String?> getCurrentUserType() async {
    final user = currentUser;
    if (user == null) return null;

    return await _getUserType(user.uid);
  }

  /// Gestion des erreurs Firebase Auth
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Aucun compte trouvé avec ce numéro de téléphone.';
      case 'wrong-password':
        return 'Mot de passe incorrect.';
      case 'invalid-email':
        return 'Numéro de téléphone invalide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'email-already-in-use':
        return 'Un compte existe déjà avec ce numéro de téléphone.';
      case 'operation-not-allowed':
        return 'Cette opération n\'est pas autorisée.';
      case 'weak-password':
        return 'Le mot de passe est trop faible.';
      default:
        return 'Une erreur s\'est produite: ${e.message}';
    }
  }

  // Vérifier si un utilisateur spécifique est en ligne (à utiliser avec Cloud Functions ou Firestore)
  Future<bool> isUserOnline(String userId) async {
    try {
      // Option 1: Vérifier un champ 'lastSeen' ou 'isOnline' dans Firestore
      final userDoc =
          await _firestore.collection('userStatus').doc(userId).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        // Vérifier si l'utilisateur a été actif dans les 5 dernières minutes
        if (data != null && data['lastSeen'] != null) {
          Timestamp lastSeen = data['lastSeen'];
          final fiveMinutesAgo = DateTime.now().subtract(Duration(minutes: 5));
          return lastSeen.toDate().isAfter(fiveMinutesAgo);
        }
        // Ou vérifier un indicateur direct
        return data?['isOnline'] == true;
      }
      return false;
    } catch (e) {
      print('Erreur lors de la vérification du statut en ligne: $e');
      return false;
    }
  }

  // Mettre à jour le statut en ligne de l'utilisateur courant
  Future<void> updateOnlineStatus(bool isOnline) async {
    final user = currentUser;
    if (user != null) {
      try {
        await _firestore.collection('userStatus').doc(user.uid).set({
          'isOnline': isOnline,
          'lastSeen': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        print('Erreur lors de la mise à jour du statut en ligne: $e');
      }
    }
  }

  Future<void> updateUserFirstLogin(String uid) async {
    try {
      await _firestore.collection(COLLECTION_apps_USERS).doc(uid).update({
        'hasLoggedInBefore': true,
        'lastLoginAt': FieldValue.serverTimestamp(),
      });

      // Également marquer dans SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('hasSeenRoles_${uid}', true);

      print('Statut de première connexion mis à jour pour utilisateur: $uid');
    } catch (e) {
      print('Erreur lors de la mise à jour du statut de connexion: $e');
    }
  }

  /// Obtenir l'ID de l'utilisateur actuel
  String? getCurrentUserId() {
    return currentUser?.uid;
  }

  /// Vérifier si c'est la première connexion d'un utilisateur
  Future<bool> isFirstLogin(String uid) async {
    try {
      // Vérifier d'abord dans les préférences locales
      final prefs = await SharedPreferences.getInstance();
      bool? hasSeenRoles = prefs.getBool('hasSeenRoles_${uid}');

      if (hasSeenRoles == true) {
        return false; // A déjà vu l'écran de rôles selon les préférences
      }

      // Sinon vérifier dans Firestore
      final userDoc =
          await _firestore.collection(COLLECTION_apps_USERS).doc(uid).get();

      if (userDoc.exists) {
        bool hasLoggedInBefore = userDoc.data()?['hasLoggedInBefore'] ?? false;
        return !hasLoggedInBefore; // true si c'est la première connexion
      }

      return true; // Par défaut, considérer comme première connexion
    } catch (e) {
      print('Erreur lors de la vérification de première connexion: $e');
      return false; // En cas d'erreur, ne pas bloquer l'accès
    }
  }
}
