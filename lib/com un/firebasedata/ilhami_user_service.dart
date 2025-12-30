import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/authentification/crypt.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/class_rapport_by_fonction_cloud.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_setting.dart';
import 'package:gestion_apps/com%20un/functions/donnees_locales_user.dart';

import 'dart:async';

import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart'; // Pour isolate et completer


class AppsUserService {
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final EncryptionService _encryptionService = EncryptionService();
  final String _collectionPath = 'appsusers';
  final SettingsService _settingsService = SettingsService();
  final UserStorageService _userStorageService = UserStorageService();
  final ServiceReportingOptimise _reportingService = ServiceReportingOptimise();

  // Liste de tâches en arrière-plan
  final List<Future<void>> _backgroundTasks = [];

  // Singleton pattern
  static final AppsUserService _instance = AppsUserService._internal();
  factory AppsUserService() => _instance;
  AppsUserService._internal() {
    _encryptionService.setCollectionPath(_collectionPath);
    _initUserStorageService();
  }

  // Initialisation du service de stockage local
  Future<void> _initUserStorageService() async {
    await _userStorageService.initialize();
    print('UserStorageService initialisé dans appsUserService');
  }

  // Méthode pour reconnecter l'utilisateur après création d'un sous-compte
  Future<bool> _reconnectCurrentUser() async {
    try {
      if (_userStorageService.isLoggedIn &&
          _userStorageService.emailForLogin != null &&
          _userStorageService.password != null) {
        print(
            'Tentative de reconnexion automatique avec: ${_userStorageService.emailForLogin}');

        UserCredential userCredential =
            await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _userStorageService.emailForLogin!,
          password: _userStorageService.password!,
        );

        print(
            'Reconnexion automatique réussie pour: ${userCredential.user?.uid}');
        return true;
      } else {
        print(
            'Aucune information de connexion stockée pour la reconnexion automatique');
        return false;
      }
    } catch (e) {
      print('Erreur lors de la reconnexion automatique: $e');
      return false;
    }
  }

  // Méthode pour lancer des tâches en arrière-plan sans attendre leur résultat
  void _runInBackground(Function() task) {
    // Executer la tâche sans bloquer le thread principal, mais capturer les erreurs
    Future<void> backgroundTask = Future(() async {
      try {
        await task();
      } catch (e) {
        print('Erreur dans une tâche en arrière-plan: $e');
      }
    });

    // Ajouter la tâche à la liste (pour référence)
    _backgroundTasks.add(backgroundTask);
  }

  String convertPhoneToEmail(String phone) {
    String cleanPhone = phone.replaceAll(RegExp(r'[\s-]'), '');
    if (cleanPhone.startsWith('+225')) {
      cleanPhone = cleanPhone.substring(4);
    } else if (cleanPhone.startsWith('225')) {
      cleanPhone = cleanPhone.substring(3);
    }
    return '$cleanPhone@gestion-apps.com';
  }

  bool isValidPhoneNumber(String phone) {
    String cleanPhone = phone.replaceAll(RegExp(r'[\s-]'), '');
    if (cleanPhone.startsWith('+225') || cleanPhone.startsWith('225')) {
      cleanPhone = cleanPhone.replaceAll(RegExp(r'^\+225|^225'), '');
    }
    return RegExp(r'^\d{10}$').hasMatch(cleanPhone);
  }

  // Méthode pour vérifier si un utilisateur est affecté à un magasin
  Future<bool> isUserAffectedToMagasin(String userId) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!doc.exists) {
        return false;
      }

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      return data.containsKey('magasinId') && data['magasinId'] != null;
    } catch (e) {
      print('Erreur lors de la vérification du magasin: $e');
      return false;
    }
  }

  // Méthode pour vérifier que la sous-collection encryption_keys existe
  Future<void> _verifyEncryptionKeysCreated(String userId) async {
    try {
      print(
          '🔍 Vérification de la sous-collection encryption_keys pour userId: $userId');

      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .collection('encryption_keys')
          .doc('keys')
          .get();

      if (doc.exists) {
        print(
            '✅ Sous-collection encryption_keys confirmée pour userId: $userId');
        print('📊 Données: ${doc.data()}');
      } else {
        print(
            '❌ ATTENTION: Sous-collection encryption_keys non trouvée pour userId: $userId');
      }
    } catch (e) {
      print('🚨 Erreur lors de la vérification des clés de cryptage: $e');
    }
  }

  /// ✅ MÉTHODE PRINCIPALE MISE À JOUR AVEC OTHERDATA
  Future<Map<String, dynamic>> createEmployeeAccount({
    required String name,
    required String phone,
    required String password,
    required String ville,
    required List<String> roles,
    String? magasinId,
    String? photoUrl,
    bool isEmployee = true,
    String? createdBy,
    String? createdByName,
    Map<String, dynamic>? otherData, // ✅ NOUVEAU PARAMÈTRE FLEXIBLE
  }) async {
    try {
      // Sauvegarde de l'utilisateur actuel
      String? currentUserEmail;
      String? currentUserPassword;
      User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser != null) {
        print('Sauvegarde des informations de l\'utilisateur actuel');
        currentUserEmail = _userStorageService.emailForLogin;
        currentUserPassword = _userStorageService.password;
      }

      // Validation du numéro de téléphone
      if (!isValidPhoneNumber(phone)) {
        return {
          'success': false,
          'message':
              'Numéro de téléphone invalide. Veuillez entrer un numéro à 10 chiffres.'
        };
      }

      // Conversion du téléphone en email pour Firebase Auth
      String email = convertPhoneToEmail(phone);
      print('1. Début inscription - Email généré: $email');

      // Création du compte dans Firebase Auth
      UserCredential userCredential;
      try {
        userCredential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        String errorMessage;
        switch (e.code) {
          case 'email-already-in-use':
            errorMessage = 'Ce numéro de téléphone est déjà utilisé';
            break;
          case 'invalid-email':
            errorMessage = 'Format de numéro invalide';
            break;
          case 'operation-not-allowed':
            errorMessage = 'La création de compte est désactivée';
            break;
          case 'weak-password':
            errorMessage = 'Le mot de passe est trop faible';
            break;
          default:
            errorMessage = 'Erreur lors de la création du compte: ${e.message}';
        }
        return {'success': false, 'message': errorMessage};
      }

      // Obtention de l'ID utilisateur
      String userId = userCredential.user!.uid;
      print('2. Utilisateur créé dans Auth avec UID: $userId');

      // Cryptage du mot de passe - FORCER la création de la sous-collection
      print('3. Début du cryptage du mot de passe...');
      String encryptedPassword =
          await _encryptionService.encrypt(password, userId);
      print('4. Mot de passe crypté et sous-collection encryption_keys créée');

      // Vérification immédiate que la sous-collection a été créée
      await _verifyEncryptionKeysCreated(userId);

      // ✅ PRÉPARATION DES DONNÉES UTILISATEUR AVEC OTHERDATA
      Map<String, dynamic> userData = {
        'createdAt': FieldValue.serverTimestamp(),
        'nom': name,
        'telephone': phone,
        'ville': ville,
        'role': roles,
        'active': true,
        'Password': encryptedPassword,
        'isEmployee': isEmployee,
        'isAffectedToMagasin': magasinId != null,
        'userId': userId,
      };

      // ✅ AJOUT DES DONNÉES SUPPLÉMENTAIRES SI FOURNIES
      if (otherData != null && otherData.isNotEmpty) {
        print('📋 Ajout des données supplémentaires: $otherData');
        userData.addAll(otherData);
      }

      // Ajout du magasin si spécifié avec structure cohérente
      if (magasinId != null && magasinId.isNotEmpty) {
        userData['magasinId'] = magasinId;
        userData['currentMagasinId'] = magasinId;
        userData['magasins'] = [magasinId]; // Tableau pour cohérence
      }

      // Ajout de l'URL de la photo si spécifiée
      if (photoUrl != null && photoUrl.isNotEmpty) {
        userData['photoUrl'] = photoUrl;
      }

      // Ajout des informations de création
      if (createdBy != null && createdBy.isNotEmpty) {
        userData['createdBy'] = createdBy;
      }
      if (createdByName != null && createdByName.isNotEmpty) {
        userData['createdByName'] = createdByName;
      }

      // Enregistrement des données dans Firestore
      try {
        print(
            '5. Tentative d\'écriture du document utilisateur dans: $_collectionPath');
        print('📊 Données finales à sauvegarder: $userData');

        await _firebaseHelper.addDocument(
          collectionPath: _collectionPath,
          documentId: userId,
          data: userData,
        );

        print('6. Document utilisateur créé avec succès');

        // Initialiser les paramètres utilisateur IMMÉDIATEMENT au lieu d'en arrière-plan
        try {
          await _settingsService.initializeUserSettings(userId);
          print('7. Paramètres utilisateur initialisés avec succès');
        } catch (settingsError) {
          print(
              'ERREUR lors de l\'initialisation des paramètres: $settingsError');
          // Ne pas faire échouer la création du compte pour cette erreur
        }

        // Reconnexion à l'utilisateur original en arrière-plan, mais seulement
        // si nous avons sauvegardé des informations de connexion valides
        if (currentUser != null &&
            currentUserEmail != null &&
            currentUserPassword != null) {
          _runInBackground(() async {
            print(
                '8. Tentative de reconnexion automatique après création de compte');
            bool reconnected = await _reconnectCurrentUser();
            if (reconnected) {
              print('Utilisateur original reconnecté avec succès');
            } else {
              print('Échec de la reconnexion. Session peut être perdue.');
            }
          });
        }

        return {
          'success': true,
          'message': 'Compte employé créé avec succès',
          'userId': userId,
          'isAffectedToMagasin': magasinId != null,
          'userData': userData, // ✅ Retourner les données complètes
        };
      } catch (firestoreError) {
        print('ERREUR Firestore détaillée: $firestoreError');
        // En cas d'échec, suppression de l'utilisateur Auth
        await userCredential.user?.delete();

        // Reconnexion à l'utilisateur original même en cas d'erreur
        if (currentUser != null &&
            currentUserEmail != null &&
            currentUserPassword != null) {
          await _reconnectCurrentUser();
        }

        return {
          'success': false,
          'message': 'Erreur lors de la sauvegarde des données: $firestoreError'
        };
      }
    } catch (e) {
      print('ERREUR inattendue: $e');
      return {'success': false, 'message': 'Erreur inattendue: $e'};
    }
  }

  // ✅ MÉTHODE DE MISE À JOUR D'AFFECTATION AVEC OTHERDATA
  Future<bool> updateUserMagasinAffectation(
    String userId,
    String? magasinId, {
    String? updatedBy,
    String? updatedByName,
    Map<String, dynamic>? otherData, // ✅ NOUVEAU PARAMÈTRE
  }) async {
    try {
      // Sauvegarde de l'utilisateur actuel pour reconnexion future
      User? currentUser = FirebaseAuth.instance.currentUser;

      // Récupérer les informations actuelles de l'utilisateur
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return false;
      }

      Map<String, dynamic> oldUserData = userDoc.data() as Map<String, dynamic>;
      String? oldMagasinId = oldUserData['magasinId'];
      String userName = oldUserData['nom'] ?? 'Utilisateur';

      Map<String, dynamic> updateData = {
        'updatedAt': FieldValue.serverTimestamp(),
        'isAffectedToMagasin': magasinId != null,
      };

      if (magasinId != null && magasinId.isNotEmpty) {
        updateData['magasinId'] = magasinId;
        updateData['currentMagasinId'] = magasinId;
        updateData['magasins'] = [magasinId];
      } else {
        // Si on retire l'affectation, supprimer les champs
        updateData['magasinId'] = FieldValue.delete();
        updateData['currentMagasinId'] = FieldValue.delete();
        updateData['magasins'] = FieldValue.delete();
      }

      // ✅ AJOUT DES DONNÉES SUPPLÉMENTAIRES
      if (otherData != null && otherData.isNotEmpty) {
        updateData.addAll(otherData);
      }

      // Mettre à jour l'utilisateur dans Firestore
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: userId,
        data: updateData,
        merge: true,
      );

      // Reconnexion si nécessaire en arrière-plan
      _runInBackground(() async {
        // Si l'utilisateur actuel a changé, reconnecter l'utilisateur original
        if (currentUser != null &&
            currentUser.uid != FirebaseAuth.instance.currentUser?.uid) {
          print('Utilisateur actuel a changé, tentative de reconnexion');
          await _reconnectCurrentUser();
        }
      });

      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour de l\'affectation: $e');
      return false;
    }
  }

  // ✅ MÉTHODE DE MISE À JOUR DE MOT DE PASSE AVEC OTHERDATA
  Future<Map<String, dynamic>> updateUserPassword({
    required String userId,
    required String newPassword,
    String? updatedBy,
    String? updatedByName,
    Map<String, dynamic>? otherData, // ✅ NOUVEAU PARAMÈTRE
  }) async {
    try {
      // Sauvegarde de l'utilisateur actuel pour reconnexion future
      User? currentUser = FirebaseAuth.instance.currentUser;
      bool needsReconnection = false;
      bool isCurrentUser = currentUser != null && currentUser.uid == userId;

      // Vérifier si l'utilisateur existe dans Firestore
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return {
          'success': false,
          'message': 'Utilisateur non trouvé dans la base de données.'
        };
      }

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      String userName = userData['nom'] ?? 'Utilisateur';
      String? magasinId = userData['magasinId'];

      // Crypter le nouveau mot de passe - avec vérification
      print('🔐 Cryptage du nouveau mot de passe pour userId: $userId');
      String encryptedPassword =
          await _encryptionService.encrypt(newPassword, userId);
      print('✅ Nouveau mot de passe crypté avec succès');

      // Vérifier que la sous-collection existe toujours
      await _verifyEncryptionKeysCreated(userId);

      // Préparer les données de mise à jour
      Map<String, dynamic> updateData = {
        'Password': encryptedPassword,
        'updatedAt': FieldValue.serverTimestamp(),
        'passwordUpdatedBy': updatedBy,
        'passwordUpdatedAt': FieldValue.serverTimestamp(),
      };

      // ✅ AJOUT DES DONNÉES SUPPLÉMENTAIRES
      if (otherData != null && otherData.isNotEmpty) {
        updateData.addAll(otherData);
      }

      // Mettre à jour le mot de passe crypté dans Firestore
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: userId,
        data: updateData,
        merge: true,
      );

      // Si l'utilisateur actuel est celui qui est modifié,
      // mettre à jour également le mot de passe dans Firebase Auth
      if (isCurrentUser) {
        await currentUser.updatePassword(newPassword);

        // Mettre à jour les informations stockées localement
        await _userStorageService.saveUserLogin(
          phoneNumber: userData['telephone'] ?? '',
          password: newPassword,
        );
        print(
            'Mot de passe de l\'utilisateur actuel mis à jour et stocké localement');
      } else {
        // Si ce n'est pas l'utilisateur actuel, nous ne pouvons pas mettre à jour Firebase Auth directement
        needsReconnection = true;
        // Marquer pour mettre à jour à la prochaine connexion
        await _firebaseHelper.updateDocument(
          collectionPath: _collectionPath,
          documentId: userId,
          data: {
            'passwordResetRequired': true,
          },
          merge: true,
        );
      }

      // Reconnexion si nécessaire en arrière-plan
      _runInBackground(() async {
        if (needsReconnection) {
          await _reconnectCurrentUser();
        }
      });

      return {
        'success': true,
        'message': 'Mot de passe mis à jour avec succès.'
      };
    } catch (e) {
      if (e is FirebaseAuthException) {
        String errorMessage;
        switch (e.code) {
          case 'weak-password':
            errorMessage = 'Le mot de passe est trop faible.';
            break;
          case 'requires-recent-login':
            errorMessage =
                'Cette opération est sensible et nécessite une authentification récente. Veuillez vous reconnecter avant de réessayer.';
            break;
          default:
            errorMessage =
                'Erreur lors de la mise à jour du mot de passe: ${e.message}';
        }
        return {'success': false, 'message': errorMessage};
      }

      // En cas d'erreur, tenter de reconnecter l'utilisateur original
      _runInBackground(() async {
        await _reconnectCurrentUser();
      });

      return {
        'success': false,
        'message': 'Erreur lors de la mise à jour du mot de passe: $e'
      };
    }
  }

  /// ✅ MÉTHODE DE MISE À JOUR COMPLÈTE AVEC OTHERDATA
  Future<Map<String, dynamic>> updateUserInfo({
    required String userId,
    required String name,
    required String phone,
    required String ville,
    required List<String> roles,
    String? magasinId,
    String? photoUrl,
    String? newPassword,
    bool isEmployee = true,
    String? updatedBy,
    String? updatedByName,
    Map<String, dynamic>? otherData, // ✅ NOUVEAU PARAMÈTRE
  }) async {
    try {
      // Sauvegarde de l'utilisateur actuel pour reconnexion future
      User? currentUser = FirebaseAuth.instance.currentUser;
      bool isSelfUpdate = currentUser != null && currentUser.uid == userId;
      bool passwordChanged = false;

      // Validation du numéro de téléphone
      if (!isValidPhoneNumber(phone)) {
        return {
          'success': false,
          'message':
              'Numéro de téléphone invalide. Veuillez entrer un numéro à 10 chiffres.'
        };
      }

      // Récupérer les anciennes informations pour détecter les changements
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return {
          'success': false,
          'message': 'Utilisateur non trouvé dans la base de données.'
        };
      }

      Map<String, dynamic> oldUserData = userDoc.data() as Map<String, dynamic>;
      String oldName = oldUserData['nom'] ?? 'Utilisateur';
      String oldPhone = oldUserData['telephone'] ?? '';
      String oldVille = oldUserData['ville'] ?? '';
      List<String> oldRoles = List<String>.from(oldUserData['role'] ?? []);
      String? oldMagasinId = oldUserData['magasinId'];

      // Préparation des données utilisateur à mettre à jour
      Map<String, dynamic> userData = {
        'updatedAt': FieldValue.serverTimestamp(),
        'nom': name,
        'telephone': phone,
        'ville': ville,
        'role': roles,
        'isEmployee': isEmployee,
        'isAffectedToMagasin': magasinId != null,
        'lastModifiedBy': updatedBy,
      };

      // ✅ AJOUT DES DONNÉES SUPPLÉMENTAIRES
      if (otherData != null && otherData.isNotEmpty) {
        userData.addAll(otherData);
      }

      // Mise à jour du mot de passe si fourni
      if (newPassword != null && newPassword.isNotEmpty) {
        // Appeler la méthode dédiée à la mise à jour du mot de passe
        Map<String, dynamic> passwordUpdateResult = await updateUserPassword(
          userId: userId,
          newPassword: newPassword,
          updatedBy: updatedBy,
          updatedByName: updatedByName,
          otherData: otherData, // ✅ Transmettre otherData
        );

        if (!passwordUpdateResult['success']) {
          return passwordUpdateResult; // Retourner l'erreur si la mise à jour du mot de passe a échoué
        }

        passwordChanged = true;

        // Si c'est l'utilisateur actuel qui se met à jour, stocker les nouvelles informations
        if (isSelfUpdate) {
          await _userStorageService.saveUserLogin(
            phoneNumber: phone,
            password: newPassword,
          );
          print(
              'Informations de connexion mises à jour et stockées localement');
        }
      } else if (isSelfUpdate && phone != oldPhone) {
        // Si le téléphone a changé mais pas le mot de passe, mettre à jour uniquement le téléphone
        await _userStorageService.saveUserLogin(
          phoneNumber: phone,
          password: _userStorageService.password ?? '',
        );
        print('Numéro de téléphone mis à jour et stocké localement');
      }

      // Ajout ou mise à jour du magasin si spécifié avec structure cohérente
      if (magasinId != null && magasinId.isNotEmpty) {
        userData['magasinId'] = magasinId;
        userData['currentMagasinId'] = magasinId;
        userData['magasins'] = [magasinId];
      } else {
        // Si l'affectation au magasin est désactivée, supprimer les champs
        userData['magasinId'] = FieldValue.delete();
        userData['currentMagasinId'] = FieldValue.delete();
        userData['magasins'] = FieldValue.delete();
      }

      // Ajout de l'URL de la photo si spécifiée
      if (photoUrl != null && photoUrl.isNotEmpty) {
        userData['photoUrl'] = photoUrl;
      }

      // Enregistrement des données dans Firestore
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: userId,
        data: userData,
        merge: true,
      );

      // Reconnexion si nécessaire en arrière-plan
      _runInBackground(() async {
        // Si nécessaire, reconnecter l'utilisateur original
        if (!isSelfUpdate ||
            (isSelfUpdate && phone != oldPhone && !passwordChanged)) {
          print('Vérification de l\'état de connexion après mise à jour');
          User? newCurrentUser = FirebaseAuth.instance.currentUser;

          if (newCurrentUser == null ||
              newCurrentUser.uid != currentUser?.uid) {
            print('Session modifiée, tentative de reconnexion');
            await _reconnectCurrentUser();
          }
        }
      });

      return {
        'success': true,
        'message': 'Informations utilisateur mises à jour avec succès',
        'userData': userData, // ✅ Retourner les données mises à jour
      };
    } catch (e) {
      // En cas d'erreur, tenter de reconnecter l'utilisateur original en arrière-plan
      _runInBackground(() async {
        await _reconnectCurrentUser();
      });

      return {
        'success': false,
        'message': 'Erreur lors de la mise à jour des informations: $e'
      };
    }
  }

  // ✅ MÉTHODE DE DÉSACTIVATION AVEC OTHERDATA
  Future<Map<String, dynamic>> deactivateUserAccount({
    required String userId,
    String? deactivatedBy,
    String? deactivatedByName,
    String? reason,
    Map<String, dynamic>? otherData, // ✅ NOUVEAU PARAMÈTRE
  }) async {
    try {
      // Sauvegarde de l'utilisateur actuel pour reconnexion future
      User? currentUser = FirebaseAuth.instance.currentUser;
      bool isSelfDeactivation =
          currentUser != null && currentUser.uid == userId;

      // Vérifier si l'utilisateur existe dans Firestore
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return {
          'success': false,
          'message': 'Utilisateur non trouvé dans la base de données.'
        };
      }

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      String userName = userData['nom'] ?? 'Utilisateur';
      String? magasinId = userData['magasinId'];

      // Préparer les données de désactivation
      Map<String, dynamic> updateData = {
        'active': false,
        'updatedAt': FieldValue.serverTimestamp(),
        'deactivatedBy': deactivatedBy,
        'deactivatedAt': FieldValue.serverTimestamp(),
        'deactivationReason': reason,
      };

      // ✅ AJOUT DES DONNÉES SUPPLÉMENTAIRES
      if (otherData != null && otherData.isNotEmpty) {
        updateData.addAll(otherData);
      }

      // Mettre à jour le statut de l'utilisateur
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: userId,
        data: updateData,
        merge: true,
      );

      // Gestion des sessions en arrière-plan
      _runInBackground(() async {
        // Si c'est l'utilisateur qui se désactive lui-même, déconnecter la session locale
        if (isSelfDeactivation) {
          await _userStorageService.logout();
          print(
              'Utilisateur déconnecté localement suite à l\'auto-désactivation');
        } else if (currentUser != null &&
            currentUser.uid != FirebaseAuth.instance.currentUser?.uid) {
          // Sinon, si la session a changé, reconnecter l'utilisateur original
          await _reconnectCurrentUser();
        }
      });

      return {
        'success': true,
        'message': 'Compte utilisateur désactivé avec succès.'
      };
    } catch (e) {
      // En cas d'erreur, tenter de reconnecter l'utilisateur original en arrière-plan
      _runInBackground(() async {
        await _reconnectCurrentUser();
      });

      return {
        'success': false,
        'message': 'Erreur lors de la désactivation du compte: $e'
      };
    }
  }

  // Fonction utilitaire pour comparer deux listes de roles
  bool _compareRoles(List<String> roles1, List<String> roles2) {
    if (roles1.length != roles2.length) return false;

    List<String> sorted1 = List<String>.from(roles1)..sort();
    List<String> sorted2 = List<String>.from(roles2)..sort();

    for (int i = 0; i < sorted1.length; i++) {
      if (sorted1[i] != sorted2[i]) return false;
    }

    return true;
  }

  // ✅ NOUVELLE MÉTHODE POUR AJOUTER/METTRE À JOUR DES DONNÉES UTILISATEUR
  Future<Map<String, dynamic>> updateUserData({
    required String userId,
    required Map<String, dynamic> data,
    bool merge = true,
    String? updatedBy,
  }) async {
    try {
      // Vérifier si l'utilisateur existe
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return {
          'success': false,
          'message': 'Utilisateur non trouvé dans la base de données.'
        };
      }

      // Ajouter les métadonnées de mise à jour
      Map<String, dynamic> updateData = Map<String, dynamic>.from(data);
      updateData['updatedAt'] = FieldValue.serverTimestamp();
      if (updatedBy != null && updatedBy.isNotEmpty) {
        updateData['lastModifiedBy'] = updatedBy;
      }

      // Effectuer la mise à jour
      await _firebaseHelper.updateDocument(
        collectionPath: _collectionPath,
        documentId: userId,
        data: updateData,
        merge: merge,
      );

      print('✅ Données utilisateur mises à jour: $updateData');

      return {
        'success': true,
        'message': 'Données utilisateur mises à jour avec succès',
        'updatedData': updateData,
      };
    } catch (e) {
      print('❌ Erreur lors de la mise à jour des données: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la mise à jour des données: $e'
      };
    }
  }

  // ✅ MÉTHODE POUR RÉCUPÉRER UN UTILISATEUR AVEC SES DONNÉES COMPLÈTES
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        print('❌ Utilisateur non trouvé: $userId');
        return null;
      }

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      print('✅ Données utilisateur récupérées: ${userData.keys.toList()}');

      return userData;
    } catch (e) {
      print('❌ Erreur lors de la récupération des données utilisateur: $e');
      return null;
    }
  }

  // ✅ MÉTHODE POUR VÉRIFIER SI UN CHAMP EXISTE POUR UN UTILISATEUR
  Future<bool> hasUserField(String userId, String fieldName) async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        return false;
      }

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      return userData.containsKey(fieldName);
    } catch (e) {
      print('❌ Erreur lors de la vérification du champ: $e');
      return false;
    }
  }

  // ✅ MÉTHODE POUR AJOUTER UN CHAMP MANQUANT À UN UTILISATEUR
  Future<bool> addMissingField(
    String userId,
    String fieldName,
    dynamic defaultValue, {
    String? updatedBy,
  }) async {
    try {
      // Vérifier si le champ existe déjà
      bool fieldExists = await hasUserField(userId, fieldName);

      if (fieldExists) {
        print('ℹ️ Champ $fieldName existe déjà pour l\'utilisateur $userId');
        return true;
      }

      // Ajouter le champ manquant
      Map<String, dynamic> updateData = {
        fieldName: defaultValue,
      };

      Map<String, dynamic> result = await updateUserData(
        userId: userId,
        data: updateData,
        updatedBy: updatedBy,
      );

      if (result['success']) {
        print('✅ Champ $fieldName ajouté avec la valeur: $defaultValue');
        return true;
      } else {
        print('❌ Échec de l\'ajout du champ $fieldName: ${result['message']}');
        return false;
      }
    } catch (e) {
      print('❌ Erreur lors de l\'ajout du champ manquant: $e');
      return false;
    }
  }

  // ✅ MÉTHODE POUR CORRIGER LES DONNÉES MANQUANTES D'UN UTILISATEUR
  Future<Map<String, dynamic>> fixMissingUserData(
    String userId, {
    String? updatedBy,
  }) async {
    try {
      print(
          '🔧 Correction des données manquantes pour l\'utilisateur: $userId');

      // Récupérer les données actuelles
      Map<String, dynamic>? currentData = await getUserData(userId);
      if (currentData == null) {
        return {'success': false, 'message': 'Utilisateur non trouvé'};
      }

      // Liste des champs essentiels avec leurs valeurs par défaut
      Map<String, dynamic> essentialFields = {
        'userType': 'Classique',
        'status': 'active',
        'isActive': true,
        'lastUpdate': FieldValue.serverTimestamp(),
        'employeeType': 'standard',
      };

      Map<String, dynamic> fieldsToAdd = {};
      List<String> addedFields = [];

      // Vérifier et ajouter les champs manquants
      for (String fieldName in essentialFields.keys) {
        if (!currentData.containsKey(fieldName)) {
          fieldsToAdd[fieldName] = essentialFields[fieldName];
          addedFields.add(fieldName);
        }
      }

      // Ajouter les champs manquants en une seule opération
      if (fieldsToAdd.isNotEmpty) {
        Map<String, dynamic> result = await updateUserData(
          userId: userId,
          data: fieldsToAdd,
          updatedBy: updatedBy,
        );

        if (result['success']) {
          print('✅ Champs ajoutés avec succès: $addedFields');
          return {
            'success': true,
            'message': 'Données manquantes corrigées avec succès',
            'addedFields': addedFields,
            'addedData': fieldsToAdd,
          };
        } else {
          return result;
        }
      } else {
        print('ℹ️ Aucun champ manquant détecté');
        return {
          'success': true,
          'message': 'Aucune donnée manquante détectée',
          'addedFields': [],
        };
      }
    } catch (e) {
      print('❌ Erreur lors de la correction des données: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la correction des données: $e'
      };
    }
  }

  // ✅ MÉTHODE POUR CORRIGER TOUS LES UTILISATEURS AVEC DES DONNÉES MANQUANTES
  Future<Map<String, dynamic>> fixAllUsersMissingData({
    String? updatedBy,
    int? limit,
  }) async {
    try {
      print(
          '🔧 Correction des données manquantes pour tous les utilisateurs...');

      // Récupérer tous les utilisateurs (ou limité)
      Query query = FirebaseFirestore.instance.collection(_collectionPath);

      if (limit != null) {
        query = query.limit(limit);
      }

      QuerySnapshot snapshot = await query.get();

      List<String> processedUsers = [];
      List<String> fixedUsers = [];
      List<Map<String, dynamic>> errors = [];

      for (DocumentSnapshot doc in snapshot.docs) {
        String userId = doc.id;
        processedUsers.add(userId);

        try {
          Map<String, dynamic> result = await fixMissingUserData(
            userId,
            updatedBy: updatedBy,
          );

          if (result['success'] && result['addedFields'].isNotEmpty) {
            fixedUsers.add(userId);
          }
        } catch (e) {
          errors.add({
            'userId': userId,
            'error': e.toString(),
          });
        }
      }

      print('✅ Traitement terminé:');
      print('  - Utilisateurs traités: ${processedUsers.length}');
      print('  - Utilisateurs corrigés: ${fixedUsers.length}');
      print('  - Erreurs: ${errors.length}');

      return {
        'success': true,
        'message': 'Correction globale terminée',
        'processedCount': processedUsers.length,
        'fixedCount': fixedUsers.length,
        'errorCount': errors.length,
        'processedUsers': processedUsers,
        'fixedUsers': fixedUsers,
        'errors': errors,
      };
    } catch (e) {
      print('❌ Erreur lors de la correction globale: $e');
      return {
        'success': false,
        'message': 'Erreur lors de la correction globale: $e'
      };
    }
  }

  // Méthode pour s'assurer que la collection principale existe
  Future<bool> ensureCollectionExists() async {
    try {
      // Tente de créer un document temporaire
      final tempDoc = await FirebaseFirestore.instance
          .collection(_collectionPath)
          .add({'temp': true});
      // Supprime le document temporaire
      await tempDoc.delete();
      print('Collection initialisée: $_collectionPath');
      return true;
    } catch (e) {
      print('Erreur lors de l\'initialisation de la collection: $e');
      return false;
    }
  }

  // Méthode utilitaire pour forcer la création des clés de cryptage
  Future<bool> forceCreateEncryptionKeys(String userId) async {
    try {
      print('🔧 Forçage de la création des clés pour userId: $userId');

      // Faire un cryptage factice pour forcer la création
      await _encryptionService.encrypt('test', userId);

      // Vérifier la création
      await _verifyEncryptionKeysCreated(userId);

      return true;
    } catch (e) {
      print('❌ Erreur lors du forçage de création des clés: $e');
      return false;
    }
  }
}
