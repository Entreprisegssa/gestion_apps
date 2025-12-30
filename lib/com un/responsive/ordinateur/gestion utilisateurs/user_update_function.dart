import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/ilhami_user_service.dart';

import 'package:gestion_apps/com%20un/firebasedata/magasin_service.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';

// ===== ÉNUMÉRATION DES TYPES D'UTILISATEURS =====
enum UserType {
  classique('CLASSIQUE'),
  yedie('YEDIE'),
  premium('PREMIUM'); // Com ou autre type premium

  const UserType(this.value);
  final String value;
}

// ===== CONFIGURATION SPÉCIFIQUE PAR TYPE D'UTILISATEUR =====
class UserTypeModificationConfig {
  final String displayName;
  final String storageFolder;
  final String progressMessagePrefix;
  final bool canChangeMagasin;
  final bool accessEntrepots;

  const UserTypeModificationConfig({
    required this.displayName,
    required this.storageFolder,
    required this.progressMessagePrefix,
    this.canChangeMagasin = true,
    this.accessEntrepots = false,
  });

  static const Map<UserType, UserTypeModificationConfig> configs = {
    UserType.classique: UserTypeModificationConfig(
      displayName: 'CLASSIQUE',
      storageFolder: 'users',
      progressMessagePrefix: 'Modification utilisateur classique',
      canChangeMagasin: true,
      accessEntrepots: false,
    ),
    UserType.yedie: UserTypeModificationConfig(
      displayName: 'YEDIE',
      storageFolder: 'users/yedie',
      progressMessagePrefix: 'Modification utilisateur Yédié',
      canChangeMagasin: true,
      accessEntrepots: true,
    ),
    UserType.premium: UserTypeModificationConfig(
      displayName: 'PREMIUM',
      storageFolder: 'users/premium',
      progressMessagePrefix: 'Modification utilisateur Premium',
      canChangeMagasin: true,
      accessEntrepots: false,
    ),
  };
}

// ===== SERVICE UNIFIÉ POUR MODIFICATION D'UTILISATEURS =====
class UnifiedUserModificationService {
  final AppsUserService _userService = AppsUserService();
  final MagasinService _magasinService = MagasinService();

  /// Méthode principale pour modifier un utilisateur avec type spécifique
  Future<Map<String, dynamic>> modifyUserOneClick({
      required User originalUser,
    required String name,
    required String phone,
    required String ville,
    required List<String> roles,
    required UserType userType, // 🎯 PARAMÈTRE CLÉ
    String? magasinId,
    String? selectedImage,
    String? newPassword,
    bool imageModified = false,
    String? ancienMagasinId,
    Map<String, dynamic>? additionalData,
    required BuildContext context,
    Function(String, double)? onProgress,
  }) async {
    try {
      // Récupération de la configuration du type d'utilisateur
      final config = UserTypeModificationConfig.configs[userType]!;

      onProgress?.call("Initialisation de la modification...", 0.1);

      // ✅ ÉTAPE 1: Traitement de l'image si modifiée (30%)
      String imageUrl = originalUser.photoUrl ?? '';
      if (imageModified && selectedImage != null) {
        onProgress?.call("Traitement de l'image...", 0.3);
        try {
          imageUrl = await _processImageModificationOptimized(
            selectedImage,
            originalUser.photoUrl,
            name,
            config.storageFolder,
            imageModified,
          );
          print("📝 URL de l'image après modification: $imageUrl");
        } catch (e) {
          print("⚠️ Erreur modification image (gardant l'ancienne): $e");
          imageUrl = originalUser.photoUrl ?? '';
        }
      }

      // ✅ ÉTAPE 2: Préparation des données utilisateur (50%)
      onProgress?.call("${config.progressMessagePrefix}...", 0.5);

      // Détection des changements
      bool rolesChanged = !_areListsEqual(
        _getAllUserRoles(originalUser),
        roles,
      );
      bool magasinChanged = ancienMagasinId != magasinId;
      bool photoChanged = imageModified && imageUrl != originalUser.photoUrl;

      // Préparation des données
      Map<String, dynamic> otherData = {
        'userType': config.displayName,
        'modifiedAt': DateTime.now().toIso8601String(),
        'changesInfo': {
          'photoChanged': photoChanged,
          'rolesChanged': rolesChanged,
          'magasinChanged': magasinChanged,
        },
      };

      // Ajout des données additionnelles si fournies
      if (additionalData != null) {
        otherData.addAll(additionalData);
      }

      // ✅ ÉTAPE 3: Mise à jour du compte utilisateur (70%)
      onProgress?.call("Mise à jour du compte utilisateur...", 0.7);
      final userResult = await _userService.updateUserInfo(
        userId: originalUser.idUtilisateur,
        name: name,
        phone: phone,
        ville: ville,
        roles: roles,
        magasinId: magasinId,
        photoUrl: imageUrl,
        newPassword: newPassword,
        isEmployee: _isEmployee(roles),
        otherData: otherData,
      );

      if (!userResult['success']) {
        return userResult;
      }

      // ✅ ÉTAPE 4: Gestion du changement de magasin si nécessaire (85%)
      if (magasinChanged && config.canChangeMagasin) {
        onProgress?.call("Mise à jour de l'affectation magasin...", 0.85);
        try {
          // Retirer de l'ancien magasin
          if (ancienMagasinId != null && ancienMagasinId.isNotEmpty) {
            await _magasinService.updateMagasin(
              ancienMagasinId,
              {},
              userIdsToRemove: [originalUser.idUtilisateur],
            );
            print('Utilisateur retiré de l\'ancien magasin: $ancienMagasinId');
          }

          // Ajouter au nouveau magasin
          if (magasinId != null && magasinId.isNotEmpty) {
            await _magasinService.updateMagasin(
              magasinId,
              {},
              userIdsToAdd: [originalUser.idUtilisateur],
            );
            print('Utilisateur ajouté au nouveau magasin: $magasinId');
          }
        } catch (e) {
          print("⚠️ Erreur modification magasin: $e");
        }
      }

      // ✅ ÉTAPE 5: Finalisation (100%)
      onProgress?.call("Finalisation...", 1.0);

      return {
        'success': true,
        'userId': originalUser.idUtilisateur,
        'message': 'Utilisateur ${config.displayName} modifié avec succès',
        'userData': {
          'idUtilisateur': originalUser.idUtilisateur,
          'nomUtilisateur': name,
          'telephone': phone,
          'ville': ville,
          'estEnLigne': originalUser.estEnLigne,
          'estInterne': _isEmployee(roles),
          'affecterMagasin': magasinId != null && magasinId.isNotEmpty,
          'selectedMagasin': magasinId,
          'roles': roles,
          'photoUrl': imageUrl,
          'userType': config.displayName,
          ...otherData,
        }
      };
    } catch (e) {
      print("❌ Erreur modification utilisateur: $e");
      return {
        'success': false,
        'message': 'Erreur lors de la modification: $e'
      };
    }
  }

  // ===== MÉTHODES HELPER SPÉCIFIQUES PAR TYPE =====

  /// Modifier un utilisateur Classique
  Future<Map<String, dynamic>> modifyClassiqueUser({
    required User originalUser,
    required String name,
    required String phone,
    required String ville,
    required List<String> roles,
    String? magasinId,
    String? selectedImage,
    String? newPassword,
    bool imageModified = false,
    String? ancienMagasinId,
    required BuildContext context,
    Function(String, double)? onProgress,
  }) {
    return modifyUserOneClick(
      originalUser: originalUser,
      name: name,
      phone: phone,
      ville: ville,
      roles: roles,
      userType: UserType.classique,
      magasinId: magasinId,
      selectedImage: selectedImage,
      newPassword: newPassword,
      imageModified: imageModified,
      ancienMagasinId: ancienMagasinId,
      context: context,
      onProgress: onProgress,
    );
  }

  /// Modifier un utilisateur Yédié
  Future<Map<String, dynamic>> modifyYedieUser({
    required User originalUser,
    required String name,
    required String phone,
    required String ville,
    required List<String> roles,
    String? magasinId,
    String? selectedImage,
    String? newPassword,
    bool imageModified = false,
    String? ancienMagasinId,
    required BuildContext context,
    Function(String, double)? onProgress,
  }) {
    return modifyUserOneClick(
      originalUser: originalUser,
      name: name,
      phone: phone,
      ville: ville,
      roles: roles,
      userType: UserType.yedie,
      magasinId: magasinId,
      selectedImage: selectedImage,
      newPassword: newPassword,
      imageModified: imageModified,
      ancienMagasinId: ancienMagasinId,
      context: context,
      onProgress: onProgress,
      additionalData: {
        'entrepotAccess': true,
        'modifiedEntrepot': magasinId,
      },
    );
  }

  /// Modifier un utilisateur Premium/Com
  Future<Map<String, dynamic>> modifyPremiumUser({
    required User originalUser,
    required String name,
    required String phone,
    required String ville,
    required List<String> roles,
    String? magasinId,
    String? selectedImage,
    String? newPassword,
    bool imageModified = false,
    String? ancienMagasinId,
    required BuildContext context,
    Function(String, double)? onProgress,
  }) {
    return modifyUserOneClick(
      originalUser: originalUser,
      name: name,
      phone: phone,
      ville: ville,
      roles: roles,
      userType: UserType.premium,
      magasinId: magasinId,
      selectedImage: selectedImage,
      newPassword: newPassword,
      imageModified: imageModified,
      ancienMagasinId: ancienMagasinId,
      context: context,
      onProgress: onProgress,
      additionalData: {
        'premiumFeatures': true,
        'specialization': _detectSpecialization(roles),
      },
    );
  }

  // ===== MÉTHODES PRIVÉES =====

  Future<String> _processImageModificationOptimized(
    String? selectedImage,
    String? originalImageUrl,
    String userName,
    String storageFolder,
    bool imageModified,
  ) async {
    // Si l'image n'a pas été modifiée, retourner l'URL originale
    if (!imageModified && originalImageUrl != null) {
      return originalImageUrl;
    }

    // Si pas d'image sélectionnée
    if (selectedImage == null || selectedImage.isEmpty) {
      return originalImageUrl ?? '';
    }

    // Si l'image est déjà une URL et n'a pas été modifiée
    if (selectedImage.startsWith('http') && !imageModified) {
      return selectedImage;
    }

    try {
      // Traitement pour Base64 ou chemin de fichier local
      if (selectedImage.startsWith('data:image/') ||
          selectedImage.startsWith('/9j/')) {
        final File tempFile = await ImageCompressor.compressAndGetFile(
          selectedImage,
          'user_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        return await uploadUserImage(tempFile.path, userName, storageFolder);
      } else if (!selectedImage.startsWith('http')) {
        return await uploadUserImage(selectedImage, userName, storageFolder);
      } else {
        return selectedImage;
      }
    } catch (e) {
      print("❌ Erreur lors du traitement de l'image: $e");
      rethrow;
    }
  }

  Future<String> uploadUserImage(
    String imagePath,
    String userName,
    String storageFolder,
  ) async {
    try {
      String sanitizedUserName = userName
          .replaceAll(RegExp(r'[^\w\s]+'), '')
          .replaceAll(' ', '_')
          .toLowerCase();

      String fileName =
          'user_${sanitizedUserName}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference storageReference =
          FirebaseStorage.instance.ref().child(storageFolder).child(fileName);

      File imageFile = File(imagePath);

      SettableMetadata metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': 'user_modification_form',
          'userName': userName,
          'userType': storageFolder.split('/').last,
          'modifiedAt': DateTime.now().toIso8601String(),
        },
      );

      TaskSnapshot uploadTask =
          await storageReference.putFile(imageFile, metadata);
      String downloadUrl = await uploadTask.ref.getDownloadURL();
      print("✅ Image modifiée uploadée avec succès: $downloadUrl");

      return downloadUrl;
    } catch (e) {
      print("❌ Erreur lors de l'upload sur Firebase Storage: $e");
      throw Exception('Erreur lors de l\'upload de l\'image: $e');
    }
  }

  // Méthodes utilitaires
  List<String> _getAllUserRoles(User user) {
    return [
      ...user.rolesInternes,
      ...user.rolesExternes,
      ...user.rolesSuperUsers,
    ];
  }

  bool _areListsEqual(List<String> list1, List<String> list2) {
    if (list1.length != list2.length) return false;

    List<String> sorted1 = List.from(list1)..sort();
    List<String> sorted2 = List.from(list2)..sort();

    for (int i = 0; i < sorted1.length; i++) {
      if (sorted1[i] != sorted2[i]) return false;
    }
    return true;
  }

  bool _isEmployee(List<String> roles) {
    // Logique pour déterminer si l'utilisateur est employé basé sur ses rôles
    return roles.any((role) =>
        role.toLowerCase().contains('interne') ||
        role.toLowerCase().contains('admin') ||
        role.toLowerCase().contains('manager'));
  }

  String _detectSpecialization(List<String> roles) {
    if (roles.any((role) => role.toLowerCase().contains('com'))) {
      return 'communication';
    } else if (roles.any((role) => role.toLowerCase().contains('marketing'))) {
      return 'marketing';
    }
    return 'general';
  }
}
