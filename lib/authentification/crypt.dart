import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:encrypt/encrypt.dart';

class EncryptionService {
  static final EncryptionService _instance = EncryptionService._internal();
  factory EncryptionService() => _instance;
  EncryptionService._internal();

  Key? _key;
  IV? _iv;
  String _collectionPath = 'users'; // Valeur par défaut

  // Méthode pour définir le chemin de collection
  void setCollectionPath(String collectionPath) {
    _collectionPath = collectionPath;
  }

  Future<Map<String, String>> _getKeys(String userId) async {
    if (_key != null && _iv != null) {
      return {'key': base64Encode(_key!.bytes), 'iv': base64Encode(_iv!.bytes)};
    }

    final doc = await FirebaseFirestore.instance
        .collection(
            _collectionPath) // Utilise le chemin de collection dynamique
        .doc(userId)
        .collection('encryption_keys')
        .doc('keys')
        .get();

    if (doc.exists && doc.data()?['key'] != null && doc.data()?['iv'] != null) {
      _key = Key.fromBase64(doc.data()!['key']);
      _iv = IV.fromBase64(doc.data()!['iv']);
    } else {
      _key = Key.fromSecureRandom(32);
      _iv = IV.fromSecureRandom(16);

      await FirebaseFirestore.instance
          .collection(
              _collectionPath) // Utilise le chemin de collection dynamique
          .doc(userId)
          .collection('encryption_keys')
          .doc('keys')
          .set({
        'key': base64Encode(_key!.bytes),
        'iv': base64Encode(_iv!.bytes),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return {'key': base64Encode(_key!.bytes), 'iv': base64Encode(_iv!.bytes)};
  }

  Future<String> encrypt(String data, String userId) async {
    final keys = await _getKeys(userId);
    final encrypter = Encrypter(AES(Key.fromBase64(keys['key']!)));
    return encrypter.encrypt(data, iv: IV.fromBase64(keys['iv']!)).base64;
  }

  Future<String> decrypt(String encryptedData, String userId) async {
    final keys = await _getKeys(userId);
    final encrypter = Encrypter(AES(Key.fromBase64(keys['key']!)));
    return encrypter.decrypt64(encryptedData, iv: IV.fromBase64(keys['iv']!));
  }

  /// Vérifie si un mot de passe en clair correspond à un mot de passe crypté
  /// pour un utilisateur donné
  Future<bool> verifyPassword(
      String plainPassword, String encryptedPassword, String userId) async {
    try {
      // Crypter le mot de passe en clair avec les mêmes clés
      String newEncryptedPassword = await encrypt(plainPassword, userId);

      // Comparer avec le mot de passe crypté stocké
      return newEncryptedPassword == encryptedPassword;
    } catch (e) {
      print('Erreur lors de la vérification du mot de passe: $e');
      return false;
    }
  }
}
