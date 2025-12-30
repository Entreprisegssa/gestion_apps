import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class UserStorageService {
  static const String _keyPhoneNumber = 'user_phone';
  static const String _keyPassword = 'user_password';
  static const String _keyIsLoggedIn = 'is_logged_in';

  static final UserStorageService _instance = UserStorageService._internal();

  String? _phoneNumber;
  String? _password;
  bool _isLoggedIn = false;

  factory UserStorageService() => _instance;
  UserStorageService._internal();

  Future<void> initialize() async => await _loadFromStorage();

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
      _phoneNumber = prefs.getString(_keyPhoneNumber);
      _password = prefs.getString(_keyPassword);
      debugPrint('Données utilisateur chargées depuis le stockage local');
      if (_isLoggedIn) {
        debugPrint('Utilisateur connecté: $_phoneNumber@gestion-apps.com');
      }
    } catch (e) {
      debugPrint('Erreur lors du chargement des données: $e');
      _isLoggedIn = false;
      _phoneNumber = null;
      _password = null;
    }
  }

  Future<void> saveUserLogin({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cleanPhoneNumber = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');

      _phoneNumber = cleanPhoneNumber;
      _password = password;
      _isLoggedIn = true;

      await prefs.setString(_keyPhoneNumber, cleanPhoneNumber);
      await prefs.setString(_keyPassword, password);
      await prefs.setBool(_keyIsLoggedIn, true);

      debugPrint('Identifiants utilisateur enregistrés:');
      debugPrint('Téléphone: $cleanPhoneNumber');
      debugPrint('Email format: $cleanPhoneNumber@gestion-apps.com');
    } catch (e) {
      debugPrint('Erreur lors de l\'enregistrement: $e');
      throw Exception('Échec de l\'enregistrement des identifiants');
    }
  }

  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, false);
      _isLoggedIn = false;
      debugPrint('Utilisateur déconnecté (identifiants conservés)');
    } catch (e) {
      debugPrint('Erreur lors de la déconnexion: $e');
      throw Exception('Échec de la déconnexion');
    }
  }

  Future<void> clearAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyPhoneNumber);
      await prefs.remove(_keyPassword);
      await prefs.remove(_keyIsLoggedIn);

      _isLoggedIn = false;
      _phoneNumber = null;
      _password = null;

      debugPrint('Toutes les données utilisateur effacées');
    } catch (e) {
      debugPrint('Erreur lors de l\'effacement: $e');
      throw Exception('Échec de l\'effacement des données');
    }
  }

  // Getters
  bool get isLoggedIn => _isLoggedIn;
  String? get phoneNumber => _phoneNumber;
  String? get password => _password;

  String? get emailForLogin =>
      _phoneNumber != null ? '$_phoneNumber@gestion-apps.com' : null;

  Map<String, String> getLoginCredentials() {
    return {
      'email': emailForLogin ?? '',
      'password': _password ?? '',
    };
  }

  // Ajoutez cette méthode à votre classe UserStorageService
  Future<void> verifyStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    final storedPhone = prefs.getString(_keyPhoneNumber);
    final storedPassword = prefs.getString(_keyPassword);
    final storedLoginStatus = prefs.getBool(_keyIsLoggedIn);

    print('======= VÉRIFICATION DES DONNÉES STOCKÉES =======');
    print('Numéro stocké: $storedPhone');
    print(
        'Mot de passe stocké: ${storedPassword != null ? "****" : "non défini"}');
    print('Statut de connexion: $storedLoginStatus');
    print(
        'Email formaté: ${storedPhone != null ? "$storedPhone@gestion-apps.com" : "non disponible"}');
    print('=================================================');
  }
}
