import 'package:cloud_firestore/cloud_firestore.dart';

class SettingsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _usersCollection = 'appsusers';

  // Singleton pattern
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  /// Crée ou met à jour la sous-collection settings avec le document reviez pour un utilisateur
  Future<bool> createUserSettings(String userId) async {
    try {
      // Vérifier si l'utilisateur existe
      final userDoc =
          await _firestore.collection(_usersCollection).doc(userId).get();
      if (!userDoc.exists) {
        print('Utilisateur introuvable pour la création des paramètres');
        return false;
      }

      // Créer ou mettre à jour le document reviez dans la sous-collection settings
      await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .collection('settings')
          .doc('review')
          .set({
        'notificationsEnabled': true,
        'stockAlertsEnabled': true,
        'stockThreshold': 5,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return true;
    } catch (e) {
      print('Erreur lors de la création des paramètres utilisateur: $e');
      return false;
    }
  }

  /// Récupère les paramètres d'un utilisateur
  Future<Map<String, dynamic>> getUserSettings(String userId) async {
    try {
      final settingsDoc = await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .collection('settings')
          .doc('review')
          .get();

      if (!settingsDoc.exists) {
        // Si les paramètres n'existent pas, les créer avec des valeurs par défaut
        await createUserSettings(userId);
        return {
          'notificationsEnabled': true,
          'stockAlertsEnabled': true,
          'stockThreshold': 5,
        };
      }

      return settingsDoc.data() ?? {};
    } catch (e) {
      print('Erreur lors de la récupération des paramètres utilisateur: $e');
      return {
        'notificationsEnabled': true,
        'stockAlertsEnabled': true,
        'stockThreshold': 5,
      };
    }
  }

  /// Met à jour un paramètre spécifique
  Future<bool> updateSetting(
      String userId, String settingName, dynamic settingValue) async {
    try {
      await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .collection('settings')
          .doc('review')
          .set({
        settingName: settingValue,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour du paramètre $settingName: $e');
      return false;
    }
  }

  /// Met à jour plusieurs paramètres à la fois
  Future<bool> updateSettings(
      String userId, Map<String, dynamic> settings) async {
    try {
      await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .collection('settings')
          .doc('review')
          .set({
        ...settings,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour des paramètres: $e');
      return false;
    }
  }

  /// Appel de cette méthode lors de la création d'un compte utilisateur
  Future<bool> initializeUserSettings(String userId) async {
    return await createUserSettings(userId);
  }
}
