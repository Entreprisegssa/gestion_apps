import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
import 'package:gestion_apps/com%20un/firebasedata/ilhami_user_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/magasin_service.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';



// ===== ÉNUMÉRATION DES TYPES D'UTILISATEURS =====
enum UserType {
  classique('CLASSIQUE'),
  yedie('YEDIE'),
  premium('PREMIUM'); // Exemple pour un 3ème type

  const UserType(this.value);
  final String value;
}

// ===== CONFIGURATION SPÉCIFIQUE PAR TYPE D'UTILISATEUR =====
class UserTypeConfig {
  final String displayName;
  final String storageFolder;
  final String progressMessagePrefix;

  const UserTypeConfig({
    required this.displayName,
    required this.storageFolder,
    required this.progressMessagePrefix,
  });

  static const Map<UserType, UserTypeConfig> configs = {
    UserType.classique: UserTypeConfig(
      displayName: 'CLASSIQUE',
      storageFolder: 'users',
      progressMessagePrefix: 'Création utilisateur classique',
    ),
    UserType.yedie: UserTypeConfig(
      displayName: 'YEDIE',
      storageFolder: 'users/yedie',
      progressMessagePrefix: 'Création utilisateur Yédié',
    ),
    UserType.premium: UserTypeConfig(
      displayName: 'PREMIUM',
      storageFolder: 'users/premium',
      progressMessagePrefix: 'Création utilisateur Premium',
    ),
  };
}

// ===== SERVICE UNIFIÉ POUR CRÉATION D'UTILISATEURS =====
class UnifiedUserCreationService {
  final AppsUserService _userService = AppsUserService();
    final MagasinService _magasinService = MagasinService();
  final LimitsService _limitsService = LimitsService();

  /// Méthode principale pour créer un utilisateur avec type spécifique
  Future<Map<String, dynamic>> createUserOneClick({
    required String name,
    required String phone,
    required String password,
    required String ville,
    required List<String> roles,
    required UserType userType, // 🎯 PARAMÈTRE CLÉ
    String? magasinId,
    String? selectedImage,
    Map<String, dynamic>?
        additionalData, // Données supplémentaires optionnelles
    required BuildContext context,
    Function(String, double)? onProgress,
  }) async {
    try {
      // Récupération de la configuration du type d'utilisateur
      final config = UserTypeConfig.configs[userType]!;

      // ✅ ÉTAPE 1: Vérification des limites (10%)
      onProgress?.call("Vérification des autorisations...", 0.1);
      bool canCreate = await _limitsService.canCreateUser(context);
      if (!canCreate) {
        return {'success': false, 'message': 'Limite d\'utilisateurs atteinte'};
      }

      // ✅ ÉTAPE 2: Traitement de l'image d'abord si présente (40%)
      String imageUrl = '';
      if (selectedImage != null && selectedImage.isNotEmpty) {
        onProgress?.call("Traitement de l'image...", 0.4);
        try {
          imageUrl = await _processImageUploadOptimized(
              selectedImage, name, config.storageFolder);
          print("📝 URL de l'image après traitement: $imageUrl");
        } catch (e) {
          print("⚠️ Erreur upload image (continuant sans image): $e");
          imageUrl = '';
        }
      }

      // ✅ ÉTAPE 3: Préparation des données utilisateur (60%)
      onProgress?.call("${config.progressMessagePrefix}...", 0.6);

      // Seul le userType est nécessaire dans otherData
      Map<String, dynamic> otherData = {
        'userType': config.displayName,
      };

      // Ajout des données additionnelles si fournies
      if (additionalData != null) {
        otherData.addAll(additionalData);
      }

      // ✅ ÉTAPE 4: Création du compte utilisateur (70%)
      onProgress?.call("Création du compte utilisateur...", 0.7);
      final userResult = await _userService.createEmployeeAccount(
        name: name,
        phone: phone,
        password: password,
        ville: ville,
        roles: roles,
        magasinId: magasinId,
        photoUrl: imageUrl,
        isEmployee: true,
        otherData: otherData,
      );

      if (!userResult['success']) {
        return userResult;
      }

      String userId = userResult['userId'];

      // ✅ ÉTAPE 5: Affectation au magasin si nécessaire (90%)
      if (magasinId != null && magasinId.isNotEmpty) {
        onProgress?.call("Affectation au magasin...", 0.9);
        try {
          await _magasinService.updateMagasin(
            magasinId,
            {},
            userIdsToAdd: [userId],
          );
        } catch (e) {
          print("⚠️ Erreur affectation magasin: $e");
        }
      }

      // ✅ ÉTAPE 6: Finalisation (100%)
      onProgress?.call("Finalisation...", 1.0);

      return {
        'success': true,
        'userId': userId,
        'message': 'Utilisateur ${config.displayName} créé avec succès',
        'userData': userResult['userData'] ??
            {
              'id': userId,
              'nomUtilisateur': name,
              'phone': phone,
              'ville': ville,
              'isAffectedToMagasin': magasinId != null,
              'selectedMagasin': magasinId,
              'roles': roles,
              'isEmployee': true,
              'photoUrl': imageUrl,
              'userType': config.displayName,
              ...otherData,
            }
      };
    } catch (e) {
      print("❌ Erreur création utilisateur: $e");
      return {'success': false, 'message': 'Erreur lors de la création: $e'};
    }
  }

  // ===== MÉTHODES HELPER SPÉCIFIQUES PAR TYPE =====

  /// Créer un utilisateur Classique
  Future<Map<String, dynamic>> createClassiqueUser({
    required String name,
    required String phone,
    required String password,
    required String ville,
    required List<String> roles,
    String? magasinId,
    String? selectedImage,
    required BuildContext context,
    Function(String, double)? onProgress,
  }) {
    return createUserOneClick(
      name: name,
      phone: phone,
      password: password,
      ville: ville,
      roles: roles,
      userType: UserType.classique,
      magasinId: magasinId,
      selectedImage: selectedImage,
      context: context,
      onProgress: onProgress,
    );
  }

  /// Créer un utilisateur Yédié
  Future<Map<String, dynamic>> createYedieUser({
    required String name,
    required String phone,
    required String password,
    required String ville,
    required List<String> roles,
    String? entrepotId,
    String? selectedImage,
    required BuildContext context,
    Function(String, double)? onProgress,
  }) {
    return createUserOneClick(
      name: name,
      phone: phone,
      password: password,
      ville: ville,
      roles: roles,
      userType: UserType.yedie,
      magasinId: entrepotId,
      selectedImage: selectedImage,
      context: context,
      onProgress: onProgress,
      additionalData: {
        'entrepotAccess': true,
      },
    );
  }

  /// Créer un utilisateur Premium (exemple)
  Future<Map<String, dynamic>> createPremiumUser({
    required String name,
    required String phone,
    required String password,
    required String ville,
    required List<String> roles,
    String? magasinId,
    String? selectedImage,
    required BuildContext context,
    Function(String, double)? onProgress,
  }) {
    return createUserOneClick(
      name: name,
      phone: phone,
      password: password,
      ville: ville,
      roles: roles,
      userType: UserType.premium,
      magasinId: magasinId,
      selectedImage: selectedImage,
      context: context,
      onProgress: onProgress,
      additionalData: {
        'premiumFeatures': true,
      },
    );
  }

  // ===== MÉTHODES PRIVÉES =====

  Future<String> _processImageUploadOptimized(
    String selectedImage,
    String userName,
    String storageFolder,
  ) async {
    if (selectedImage.startsWith('http')) return selectedImage;

    try {
      File? imageFile;
      if (selectedImage.startsWith('data:image/') ||
          selectedImage.startsWith('/9j/')) {
        imageFile = await ImageCompressor.compressAndGetFile(
          selectedImage,
          'user_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        return await uploadUserImage(imageFile.path, userName, storageFolder);
      } else if (!selectedImage.startsWith('http')) {
        return await uploadUserImage(selectedImage, userName, storageFolder);
      }
    } catch (e) {
      print("❌ Erreur traitement image: $e");
      rethrow;
    }
    return '';
  }

  Future<String> uploadUserImage(
    String imagePath,
    String userName,
    String storageFolder,
  ) async {
    try {
      File imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        throw Exception('Le fichier image n\'existe pas: $imagePath');
      }

      int fileSize = await imageFile.length();
      if (fileSize == 0) {
        throw Exception('Le fichier image est vide');
      }

      String sanitizedUserName = userName
          .replaceAll(RegExp(r'[^\w\s]+'), '')
          .replaceAll(' ', '_')
          .toLowerCase();

      String fileName =
          'user_${sanitizedUserName}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      Reference storageReference =
          FirebaseStorage.instance.ref().child(storageFolder).child(fileName);

      SettableMetadata metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': 'user_creation_form',
          'userName': userName,
          'userType': storageFolder.split('/').last,
        },
      );

      TaskSnapshot uploadTask =
          await storageReference.putFile(imageFile, metadata);
      String downloadUrl = await uploadTask.ref.getDownloadURL();
      print("✅ Image uploadée avec succès: $downloadUrl");

      return downloadUrl;
    } catch (e) {
      print("❌ Erreur lors de l'upload sur Firebase Storage: $e");
      throw Exception('Erreur lors de l\'upload de l\'image: $e');
    }
  }
}
