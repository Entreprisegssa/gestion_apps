import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/authentification/crypt.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_setting.dart';


class UserRegistrationService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final EncryptionService _encryptionService;
  final SettingsService _settingsService;
  final String collectionPath;

  UserRegistrationService({
    required this.collectionPath,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    EncryptionService? encryptionService,
    SettingsService? settingsService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _encryptionService = encryptionService ?? EncryptionService(),
        _settingsService = settingsService ?? SettingsService() {
    // Configure le chemin de collection dans EncryptionService
    _encryptionService.setCollectionPath(collectionPath);
  }

  String convertPhoneToEmail(String phone) {
    String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return '$cleanPhone@gestion-apps.com';
  }

  Future<String?> registerUser({
    required String phone,
    required String password,
    required String name,
    required List<String> role,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      String email = convertPhoneToEmail(phone);
      print('1. Début inscription - Email généré: $email');

      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      String userId = userCredential.user!.uid;
      print('2. Utilisateur créé dans Auth avec UID: $userId');

      // Utilisation du service de cryptage pour générer un mot de passe crypté
      // Cela va également créer la sous-collection encryption_keys si nécessaire
      String encryptedPassword =
          await _encryptionService.encrypt(password, userId);
      print(
          '3. Mot de passe crypté et sous-collection encryption_keys créée si nécessaire');

      Map<String, dynamic> userData = {
        'createdAt': FieldValue.serverTimestamp(),
        'nom': name,
        'telephone': phone,
        'role': role,
        'active': true,
        'currentMagasinId': null,
        'isAffectedToMagasin': false,
        'userId': userId,
        'magasinId': null,
        'Password': encryptedPassword,
      };

      if (additionalData != null) {
        userData.addAll(additionalData);
      }

      try {
        print(
            '4. Tentative d\'écriture du document utilisateur dans: $collectionPath');

        // Création du document utilisateur principal
        await _firestore.collection(collectionPath).doc(userId).set(userData);

        print('5. Document utilisateur créé avec succès');

        // Initialisation des paramètres utilisateur
        await _settingsService.initializeUserSettings(userId);
        print('6. Paramètres utilisateur initialisés avec succès');

        return null;
      } catch (firestoreError) {
        print('ERREUR Firestore détaillée: $firestoreError');
        // En cas d'échec, suppression de l'utilisateur Auth
        await userCredential.user?.delete();
        return 'Erreur lors de la création du document: $firestoreError';
      }
    } on FirebaseAuthException catch (e) {
      print('ERREUR FirebaseAuth: ${e.code} - ${e.message}');
      switch (e.code) {
        case 'email-already-in-use':
          return 'Ce numéro de téléphone est déjà utilisé';
        case 'invalid-email':
          return 'Format de numéro invalide';
        case 'operation-not-allowed':
          return 'La création de compte est désactivée';
        case 'weak-password':
          return 'Le mot de passe est trop faible';
        default:
          return 'Erreur Firebase: ${e.message}';
      }
    } catch (e) {
      print('ERREUR inattendue: $e');
      return 'Erreur inattendue: $e';
    }
  }

  // Méthode pour s'assurer que la collection principale existe
  Future<bool> ensureCollectionExists() async {
    try {
      // Tente de créer un document temporaire
      final tempDoc =
          await _firestore.collection(collectionPath).add({'temp': true});
      // Supprime le document temporaire
      await tempDoc.delete();
      print('Collection initialisée: $collectionPath');
      return true;
    } catch (e) {
      print('Erreur lors de l\'initialisation de la collection: $e');
      return false;
    }
  }

  // Méthode pour mettre à jour le mot de passe uniquement
  Future<String?> updateUserPassword({
    required String userId,
    required String newPassword,
  }) async {
    // Sauvegarde de l'utilisateur actuellement connecté
    User? currentUser = _auth.currentUser;

    try {
      // 1. Récupération des données utilisateur
      final userData =
          await _firestore.collection(collectionPath).doc(userId).get();
      if (!userData.exists || userData.data() == null) {
        return 'Utilisateur non trouvé';
      }

      final data = userData.data() as Map<String, dynamic>;
      final userEmail = data['email'];
      final userPhone = data['telephone'];
      final encryptedPassword = data['Password'];

      try {
        // 2. Décryptage de l'ancien mot de passe
        final oldPassword =
            await _encryptionService.decrypt(encryptedPassword, userId);
        print('Ancien mot de passe décrypté avec succès');

        // 3. Connexion temporaire avec les identifiants de l'utilisateur
        await _auth.signInWithEmailAndPassword(
          email: userEmail,
          password: oldPassword,
        );
        print('Connexion réussie avec le compte utilisateur');

        // 4. Mise à jour du mot de passe dans Firebase Auth
        await _auth.currentUser?.updatePassword(newPassword);
        print('Mot de passe mis à jour dans Firebase Auth');

        // 5. Cryptage du nouveau mot de passe
        final newEncryptedPassword =
            await _encryptionService.encrypt(newPassword, userId);

        // 6. Mise à jour du mot de passe crypté dans Firestore
        await _firestore.collection(collectionPath).doc(userId).update({
          'Password': newEncryptedPassword,
          'passwordUpdatedAt': FieldValue.serverTimestamp(),
        });
        print('Mot de passe crypté mis à jour dans Firestore');

        // 7. Reconnexion avec l'utilisateur d'origine si nécessaire
        if (currentUser != null) {
          // Code pour se reconnecter avec l'utilisateur d'origine
          // Si vous avez sauvegardé les identifiants administrateur ailleurs
        }

        return null;
      } catch (authError) {
        print('ERREUR lors de la mise à jour du mot de passe: $authError');
        return 'Erreur lors de la mise à jour du mot de passe: $authError';
      }
    } catch (e) {
      print('ERREUR générale: $e');
      return 'Erreur inattendue: $e';
    }
  }
}
