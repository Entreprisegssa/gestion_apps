import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/model_notification.dart';

import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

/// Service de gestion des notifications
class NotificationService {
  // Singleton pattern
  static final NotificationService _instance = NotificationService._internal();

  // Services Firebase
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // URL de votre serveur pour stocker les tokens (à remplacer par votre URL)
  final String _serverUrl = 'https://votre-api.com/api';
  // Ajouter une propriété pour suivre les notifications récentes
  final Map<String, int> _recentNotifications = {};

  // Collections Firestore
  final String _notificationsStoreCollection = 'notifications_magasins';
  final String _notificationsUserCollection = 'notifications_utilisateurs';
  final String _notificationsGlobalCollection = 'notifications_globales';

  // Liste des notifications locales
  List<NotificationModel> _notifications = [];

  // Contrôleur pour notifier les widgets des nouveaux messages
  final _notificationStreamController =
      StreamController<NotificationModel>.broadcast();

  // Getter pour accéder au stream
  Stream<NotificationModel> get notificationStream =>
      _notificationStreamController.stream;

  // Getter pour accéder à la liste des notifications
  List<NotificationModel> get notifications => _notifications;

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  /// Initialisation du service
  Future<void> initialize() async {
    try {
      // 1. Initialiser les permissions
      await _requestPermissions();

      // 2. Configurer les notifications locales
      await _initializeLocalNotifications();

      // 3. Configurer Firebase Cloud Messaging avec une gestion d'erreur plus robuste
      try {
        await _initializeFirebaseMessaging();
      } catch (e) {
        print(
            'Erreur lors de l\'initialisation FCM, tentative de poursuivre: $e');
        // Continuer l'exécution même si FCM échoue
      }

      // 4. Charger les notifications sauvegardées
      await _loadSavedNotifications();

      print('Service de notification initialisé avec succès');
    } catch (e) {
      print('Erreur lors de l\'initialisation du service de notification: $e');
      // Relancer l'erreur pour la gestion en amont
      rethrow;
    }
  }

  /// Charger les notifications sauvegardées localement et depuis Firestore
  Future<void> _loadSavedNotifications() async {
    try {
      // 1. Charger depuis SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final notificationsString = prefs.getString('notifications');

      if (notificationsString != null) {
        try {
          final notificationsJson = jsonDecode(notificationsString) as List;
          _notifications = notificationsJson
              .map((json) => NotificationModel.fromJson(json))
              .toList();
        } catch (e) {
          print('Erreur lors du décodage des notifications locales: $e');
          // Réinitialiser les notifications en cas d'erreur de format
          _notifications = [];
          await prefs.remove('notifications');
        }
      }

      // 2. Charger les notifications récentes depuis Firestore
      await _loadNotificationsFromFirestore();

      // 3. Trier les notifications par date (du plus récent au plus ancien)
      _notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      // 4. Traiter les messages FCM en attente (reçus en arrière-plan)
      await _processPendingFcmMessages();

      print('Chargement de ${_notifications.length} notifications terminé');
    } catch (e) {
      print('Erreur lors du chargement des notifications: $e');
      // Assurer qu'on a au moins une liste vide en cas d'erreur
      _notifications = [];
    }
  }

  /// Traiter les messages FCM reçus en arrière-plan
  Future<void> _processPendingFcmMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingMessages = prefs.getStringList('pending_fcm_messages') ?? [];

      if (pendingMessages.isEmpty) {
        return;
      }

      print(
          'Traitement de ${pendingMessages.length} messages FCM en attente...');

      for (final messageString in pendingMessages) {
        try {
          final messageData = jsonDecode(messageString) as Map<String, dynamic>;

          // Créer un objet RemoteMessage simulé
          final Map<String, dynamic> notification = {
            'title': messageData['title'],
            'body': messageData['body'],
          };

          // Simuler le traitement d'un message FCM
          await _handleForegroundMessage(RemoteMessage(
            notification: RemoteNotification(
              title: messageData['title'],
              body: messageData['body'],
            ),
            data: (messageData['data'] is Map)
                ? Map<String, dynamic>.from(messageData['data'])
                : {},
            sentTime: DateTime.tryParse(messageData['receivedAt'] ?? ''),
          ));
        } catch (e) {
          print('Erreur lors du traitement d\'un message FCM en attente: $e');
          // Continuer avec le message suivant
        }
      }
      // Effacer les messages traités
      await prefs.remove('pending_fcm_messages');
    } catch (e) {
      print('Erreur lors du traitement des messages FCM en attente: $e');
    }
  }

  /// Demander les permissions de notification
// Dans votre méthode _requestPermissions
  Future<void> _requestPermissions() async {
    if (Platform.isIOS) {
      await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } else if (Platform.isAndroid) {
      // Utiliser permission_handler pour Android
      PermissionStatus status = await Permission.notification.request();
      print('Android notification permission status: $status');
    }
  }

  /// Initialisation des notifications locales
  /// Initialisation des notifications locales
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    // Ajouter la configuration pour Windows
    // Ajouter la configuration pour Windows
    final WindowsInitializationSettings windowsSettings =
        WindowsInitializationSettings(
      appName: 'gestion_apps', // Nom de votre application
      appUserModelId:
          'com.gssa.gestion_apps', // Un ID unique pour votre application
      guid:
          '12345678-1234-1234-1234-123456789012', // GUID unique pour l'application
      iconPath:
          'windows/runner/resources/app_icon.ico', // Optionnel: chemin vers l'icône
      // Son par défaut
    );

    final InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      // Ajouter ce paramètre
      windows: windowsSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _handleNotificationTap(response.payload);
      },
    );

    // Configurer le canal pour Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel',
      'Notifications importantes',
      description: 'Ce canal est utilisé pour les notifications importantes',
      importance: Importance.high,
    );

    try {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    } catch (e) {
      print('Erreur lors de la création du canal de notification: $e');
      // Continuer même en cas d'erreur, car cela pourrait simplement signifier
      // que le canal existe déjà ou que nous sommes sur une ancienne version d'Android
    }
  }

  /// Initialisation de Firebase Cloud Messaging
  Future<void> _initializeFirebaseMessaging() async {
    // Obtention du token FCM
    String? token = await _firebaseMessaging.getToken();
    if (token != null) {
      print('FCM Token: $token');
      await _saveTokenToServer(token);
    }

    // Écouteur pour le renouvellement du token
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      _saveTokenToServer(newToken);
    });

    // Gestionnaire de messages en arrière-plan
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Gestionnaire de messages en premier plan
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleForegroundMessage(message);
    });

    // Gestionnaire pour le clic sur la notification lorsque l'app est en arrière-plan
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationTap(jsonEncode(message.data));
    });

    // Vérifiez si l'application a été ouverte à partir d'une notification en arrière-plan
    RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(jsonEncode(initialMessage.data));
    }
  }

  /// Fonction pour enregistrer le token FCM sur votre serveur
  Future<void> _saveTokenToServer(String token) async {
    try {
      // Récupérer l'ID utilisateur et le magasin actuel
      final userData = await _getUserData();
      final String userId = userData['userId'] ?? 'anonymous';
      final String? magasinId = userData['magasinId'];
      final String? magasinNom = userData['magasinNom'];

      // Envoyer le token au serveur
      final response = await http.post(
        Uri.parse('$_serverUrl/register-device'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'magasin_id': magasinId,
          'magasin_nom': magasinNom,
          'device_token': token,
          'platform': Platform.isIOS ? 'ios' : 'android',
          'app_version': '1.0.0', // À remplacer par la version réelle de l'app
          'created_at': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        print('Token FCM enregistré avec succès');

        // Sauvegarder aussi dans Firestore pour la redondance
        await _firestore.collection('device_tokens').doc(userId).set({
          'token': token,
          'platform': Platform.isIOS ? 'ios' : 'android',
          'user_id': userId,
          'magasin_id': magasinId,
          'magasin_nom': magasinNom,
          'last_updated': FieldValue.serverTimestamp(),
          'is_active': true,
        }, SetOptions(merge: true));
      } else {
        print(
            'Échec de l\'enregistrement du token FCM: ${response.statusCode}');
      }
    } catch (e) {
      print('Erreur lors de l\'enregistrement du token: $e');
    }
  }

  /// Récupérer les données de l'utilisateur actuel
  Future<Map<String, dynamic>> _getUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      Map<String, dynamic> userData = {};

      // Essayer de récupérer depuis SharedPreferences
      String? userDataString = prefs.getString('userData');
      if (userDataString != null) {
        userData = json.decode(userDataString);
      }

      // Vérifier si l'utilisateur est dans un magasin
      final magasinStatus = Utils.checkUserMagasinStatus(userData);
      final String? magasinId = magasinStatus['magasinId'];

      // Si un magasinId existe, récupérer le nom du magasin
      String? magasinNom;
      if (magasinId != null && magasinId.isNotEmpty) {
        try {
          DocumentSnapshot magasinDoc =
              await _firestore.collection('magasins').doc(magasinId).get();
          if (magasinDoc.exists) {
            magasinNom = (magasinDoc.data() as Map<String, dynamic>)['nom'];
          }
        } catch (e) {
          print('Erreur lors de la récupération du nom du magasin: $e');
        }
      }

      return {
        'userId':
            userData['userId'] ?? prefs.getString('user_id') ?? 'anonymous',
        'userName':
            userData['nom'] ?? prefs.getString('user_name') ?? 'Utilisateur',
        'magasinId': magasinId,
        'magasinNom': magasinNom,
      };
    } catch (e) {
      print('Erreur lors de la récupération des données utilisateur: $e');
      return {'userId': 'anonymous', 'userName': 'Utilisateur'};
    }
  }

  /// Traiter les messages reçus en premier plan
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    print('Notification reçue en premier plan: ${message.notification?.title}');

    // Extraire les données du message
    final String? title = message.notification?.title;
    final String? body = message.notification?.body;
    Map<String, dynamic> messageData = message.data;

    // Déterminer le type de notification (s'il n'est pas spécifié, utiliser 'general')
    final String notificationType = messageData['type'] ?? 'general';

    // Extraire les données du magasin et de l'utilisateur si présentes
    String storeId = messageData['storeId'] ?? '';
    String storeName = messageData['storeName'] ?? '';
    String? userId = messageData['userId'];
    String? userName = messageData['userName'];

    // Si les informations du magasin ne sont pas dans le message, essayer de les obtenir
    if (storeId.isEmpty) {
      final userData = await _getUserData();
      storeId = userData['magasinId'] ?? '';
      storeName = userData['magasinNom'] ?? '';

      // Si l'ID utilisateur n'est pas dans le message, utiliser celui récupéré
      if (userId == null || userId.isEmpty) {
        userId = userData['userId'];
        userName = userData['userName'];
      }
    }

    // Créer un modèle de notification
    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title ?? 'Nouvelle notification',
      body: body ?? '',
      type: notificationType,
      data: messageData,
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    // Ajouter à la liste locale et sauvegarder dans Firestore
    _addNotification(notification);

    // Afficher une notification locale
    await _showLocalNotification(notification);
  }

  /// Afficher une notification locale
  Future<void> _showLocalNotification(NotificationModel notification) async {
    AndroidNotificationDetails androidDetails =
        const AndroidNotificationDetails(
      'high_importance_channel',
      'Notifications importantes',
      channelDescription:
          'Ce canal est utilisé pour les notifications importantes',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    DarwinNotificationDetails iosDetails = const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      notification.id,
      notification.title,
      notification.body,
      platformDetails,
      payload: jsonEncode(notification.toJson()),
    );
  }

  /// Gérer l'action lorsqu'une notification est tapée
  void _handleNotificationTap(String? payload) {
    if (payload != null) {
      try {
        final data = jsonDecode(payload);
        print('Notification tapée: $data');

        // Vous pouvez naviguer vers un écran spécifique en fonction du type de notification
        // À développer selon vos besoins :
        // - Ouvrir l'écran de gestion des produits pour "product"
        // - Ouvrir l'écran de gestion des stocks pour "stock"
        // - Ouvrir l'écran de gestion des ventes pour "sale"
        // - etc.
      } catch (e) {
        print('Erreur lors du décodage du payload de la notification: $e');
      }
    }
  }

  /// Ajouter une notification à la liste locale et à Firestore
  Future<void> _addNotification(NotificationModel notification) async {
    // 1. Ajouter à la liste locale
    _notifications.insert(0, notification);
    _notificationStreamController.add(notification);

    // 2. Sauvegarder dans le stockage local
    await _saveNotificationsLocally();

    // 3. Sauvegarder dans Firestore
    if (notification.storeId.isNotEmpty) {
      await _saveNotificationToFirestore(notification);
    }
  }

  /// Sauvegarder une notification dans Firestore
  Future<void> _saveNotificationToFirestore(
      NotificationModel notification) async {
    try {
      // 1. Si la notification concerne un magasin spécifique
      if (notification.storeId.isNotEmpty) {
        await _firestore
            .collection(_notificationsStoreCollection)
            .doc(notification.storeId)
            .collection('notifications')
            .doc(notification.id.toString())
            .set(notification.toFirestore());
      }

      // 2. Si la notification concerne un utilisateur spécifique
      if (notification.userId != null && notification.userId!.isNotEmpty) {
        await _firestore
            .collection(_notificationsUserCollection)
            .doc(notification.userId)
            .collection('notifications')
            .doc(notification.id.toString())
            .set(notification.toFirestore());
      }

      // 3. Stocker également dans la collection globale pour les statistiques et la référence
      await _firestore
          .collection(_notificationsGlobalCollection)
          .doc(notification.id.toString())
          .set(notification.toFirestore());
    } catch (e) {
      print(
          'Erreur lors de la sauvegarde de la notification dans Firestore: $e');
    }
  }

  /// Marquer une notification comme lue
  Future<void> markAsRead(int notificationId) async {
    // 1. Mettre à jour localement
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      await _saveNotificationsLocally();
    }

    try {
      // 2. Récupérer les données utilisateur
      final userData = await _getUserData();
      final String userId = userData['userId'] ?? 'anonymous';
      final String? storeId = userData['magasinId'];

      // 3. Mettre à jour dans la collection du magasin si applicable
      if (storeId != null && storeId.isNotEmpty) {
        final docRef = _firestore
            .collection(_notificationsStoreCollection)
            .doc(storeId)
            .collection('notifications')
            .doc(notificationId.toString());

        final docSnapshot = await docRef.get();
        if (docSnapshot.exists) {
          await docRef.update({'isRead': true});
        }
      }

      // 4. Mettre à jour dans la collection de l'utilisateur
      final userDocRef = _firestore
          .collection(_notificationsUserCollection)
          .doc(userId)
          .collection('notifications')
          .doc(notificationId.toString());

      final userDocSnapshot = await userDocRef.get();
      if (userDocSnapshot.exists) {
        await userDocRef.update({'isRead': true});
      }

      // 5. Mettre à jour dans la collection globale
      final globalDocRef = _firestore
          .collection(_notificationsGlobalCollection)
          .doc(notificationId.toString());

      final globalDocSnapshot = await globalDocRef.get();
      if (globalDocSnapshot.exists) {
        await globalDocRef.update({'isRead': true});
      }
    } catch (e) {
      print('Erreur lors du marquage de la notification comme lue: $e');
    }
  }

  /// Marquer toutes les notifications comme lues
  Future<void> markAllAsRead({String? storeId}) async {
    // 1. Mettre à jour localement
    if (storeId != null) {
      _notifications = _notifications.map((n) {
        if (n.storeId == storeId) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();
    } else {
      _notifications =
          _notifications.map((n) => n.copyWith(isRead: true)).toList();
    }

    await _saveNotificationsLocally();

    try {
      // 2. Récupérer les données utilisateur
      final userData = await _getUserData();
      final String userId = userData['userId'] ?? 'anonymous';

      // 3. Mettre à jour dans Firestore avec des lots (batches)
      WriteBatch batch = _firestore.batch();

      // Si un magasin spécifique est demandé
      if (storeId != null && storeId.isNotEmpty) {
        // Récupérer les notifications non lues pour ce magasin
        final QuerySnapshot storeNotifications = await _firestore
            .collection(_notificationsStoreCollection)
            .doc(storeId)
            .collection('notifications')
            .where('isRead', isEqualTo: false)
            .get();

        // Ajouter les mises à jour au batch
        for (final doc in storeNotifications.docs) {
          batch.update(doc.reference, {'isRead': true});
        }

        // Récupérer les notifications de l'utilisateur pour ce magasin
        final QuerySnapshot userStoreNotifications = await _firestore
            .collection(_notificationsUserCollection)
            .doc(userId)
            .collection('notifications')
            .where('isRead', isEqualTo: false)
            .where('storeId', isEqualTo: storeId)
            .get();

        // Ajouter les mises à jour au batch
        for (final doc in userStoreNotifications.docs) {
          batch.update(doc.reference, {'isRead': true});
        }

        // Récupérer les notifications globales pour ce magasin
        final QuerySnapshot globalStoreNotifications = await _firestore
            .collection(_notificationsGlobalCollection)
            .where('isRead', isEqualTo: false)
            .where('storeId', isEqualTo: storeId)
            .get();

        // Ajouter les mises à jour au batch
        for (final doc in globalStoreNotifications.docs) {
          batch.update(doc.reference, {'isRead': true});
        }
      } else {
        // Si aucun magasin spécifique, mettre à jour toutes les notifications de l'utilisateur
        final QuerySnapshot userNotifications = await _firestore
            .collection(_notificationsUserCollection)
            .doc(userId)
            .collection('notifications')
            .where('isRead', isEqualTo: false)
            .get();

        // Ajouter les mises à jour au batch
        for (final doc in userNotifications.docs) {
          batch.update(doc.reference, {'isRead': true});
        }
      }

      // Exécuter toutes les mises à jour
      await batch.commit();
    } catch (e) {
      print(
          'Erreur lors du marquage de toutes les notifications comme lues: $e');
    }
  }

  /// Supprimer une notification
  Future<void> deleteNotification(int notificationId) async {
    // 1. Supprimer localement
    _notifications.removeWhere((n) => n.id == notificationId);
    await _saveNotificationsLocally();

    try {
      // 2. Récupérer les données utilisateur
      final userData = await _getUserData();
      final String userId = userData['userId'] ?? 'anonymous';
      final String? storeId = userData['magasinId'];

      // 3. Supprimer de Firestore
      if (storeId != null && storeId.isNotEmpty) {
        await _firestore
            .collection(_notificationsStoreCollection)
            .doc(storeId)
            .collection('notifications')
            .doc(notificationId.toString())
            .delete();
      }

      await _firestore
          .collection(_notificationsUserCollection)
          .doc(userId)
          .collection('notifications')
          .doc(notificationId.toString())
          .delete();

      // Marquer comme supprimée dans la collection globale (pour garder l'historique)
      await _firestore
          .collection(_notificationsGlobalCollection)
          .doc(notificationId.toString())
          .update({'deleted': true, 'deletedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      print('Erreur lors de la suppression de la notification: $e');
    }
  }

  /// Supprimer toutes les notifications
  Future<void> clearAllNotifications({String? storeId}) async {
    try {
      // 1. Supprimer localement
      if (storeId != null) {
        _notifications.removeWhere((n) => n.storeId == storeId);
      } else {
        _notifications.clear();
      }

      await _saveNotificationsLocally();

      // 2. Récupérer les données utilisateur
      final userData = await _getUserData();
      final String userId = userData['userId'] ?? 'anonymous';

      // 3. Supprimer de Firestore avec des lots (batches)
      WriteBatch batch = _firestore.batch();

      if (storeId != null && storeId.isNotEmpty) {
        // Récupérer les notifications pour ce magasin
        final QuerySnapshot storeNotifications = await _firestore
            .collection(_notificationsStoreCollection)
            .doc(storeId)
            .collection('notifications')
            .get();

        // Ajouter les suppressions au batch
        for (final doc in storeNotifications.docs) {
          batch.delete(doc.reference);
        }

        // Récupérer les notifications de l'utilisateur pour ce magasin
        final QuerySnapshot userStoreNotifications = await _firestore
            .collection(_notificationsUserCollection)
            .doc(userId)
            .collection('notifications')
            .where('storeId', isEqualTo: storeId)
            .get();

        // Ajouter les suppressions au batch
        for (final doc in userStoreNotifications.docs) {
          batch.delete(doc.reference);
        }

        // Marquer comme supprimées dans la collection globale
        final QuerySnapshot globalStoreNotifications = await _firestore
            .collection(_notificationsGlobalCollection)
            .where('storeId', isEqualTo: storeId)
            .get();

        // Ajouter les mises à jour au batch
        for (final doc in globalStoreNotifications.docs) {
          batch.update(doc.reference,
              {'deleted': true, 'deletedAt': FieldValue.serverTimestamp()});
        }
      } else {
        // Si aucun magasin spécifique, supprimer toutes les notifications de l'utilisateur
        final QuerySnapshot userNotifications = await _firestore
            .collection(_notificationsUserCollection)
            .doc(userId)
            .collection('notifications')
            .get();

        // Ajouter les suppressions au batch
        for (final doc in userNotifications.docs) {
          batch.delete(doc.reference);
        }

        // Marquer comme supprimées dans la collection globale
        final QuerySnapshot userGlobalNotifications = await _firestore
            .collection(_notificationsGlobalCollection)
            .where('userId', isEqualTo: userId)
            .get();

        // Ajouter les mises à jour au batch
        for (final doc in userGlobalNotifications.docs) {
          batch.update(doc.reference,
              {'deleted': true, 'deletedAt': FieldValue.serverTimestamp()});
        }
      }

      // Exécuter toutes les opérations
      await batch.commit();
    } catch (e) {
      print('Erreur lors de la suppression des notifications: $e');
    }
  }

  /// Sauvegarder les notifications dans le stockage local
  Future<void> _saveNotificationsLocally() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final notificationsJson = _notifications.map((n) => n.toJson()).toList();
      await prefs.setString('notifications', jsonEncode(notificationsJson));
    } catch (e) {
      print('Erreur lors de la sauvegarde locale des notifications: $e');
    }
  }

  /// Charger les notifications récentes depuis Firestore
  // Dans NotificationService, optimisez _loadNotificationsFromFirestore
  Future<void> _loadNotificationsFromFirestore() async {
    try {
      // Récupérer les données utilisateur
      final userData = await _getUserData();
      final String userId = userData['userId'] ?? 'anonymous';
      final String? storeId = userData['magasinId'];

      // Liste pour éviter les doublons
      Set<int> existingNotificationIds =
          _notifications.map((n) => n.id).toSet();

      // Utilisez un batch pour réduire le nombre de requêtes
      final List<Future<QuerySnapshot>> batchFutures = [];

      // 1. Requête pour les notifications de l'utilisateur
      if (userId.isNotEmpty && userId != 'anonymous') {
        batchFutures.add(_firestore
            .collection(_notificationsUserCollection)
            .doc(userId)
            .collection('notifications')
            .orderBy('timestamp', descending: true)
            .limit(50)
            .get());
      }

      // 2. Requête pour les notifications du magasin si nécessaire
      if (storeId != null && storeId.isNotEmpty) {
        batchFutures.add(_firestore
            .collection(_notificationsStoreCollection)
            .doc(storeId)
            .collection('notifications')
            .orderBy('timestamp', descending: true)
            .limit(50)
            .get());
      }

      // Exécuter en parallèle
      final results = await Future.wait(batchFutures);

      // Traiter les résultats
      for (final QuerySnapshot snapshot in results) {
        for (var doc in snapshot.docs) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          int notificationId = int.tryParse(doc.id) ?? 0;

          if (!existingNotificationIds.contains(notificationId)) {
            NotificationModel notification = NotificationModel(
              id: notificationId,
              title: data['title'] ?? 'Notification',
              body: data['body'] ?? '',
              type: data['type'] ?? 'general',
              data: data['data'] ?? {},
              timestamp: data['timestamp'] is Timestamp
                  ? (data['timestamp'] as Timestamp).toDate()
                  : DateTime.now(),
              storeId: data['storeId'] ?? '',
              storeName: data['storeName'] ?? '',
              userId: data['userId'],
              userName: data['userName'],
              isRead: data['isRead'] ?? false,
            );

            _notifications.add(notification);
            existingNotificationIds.add(notificationId);
          }
        }
      }

      // Trier les notifications
      _notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      // Mettre à jour le compteur de notifications non lues
      final unreadCount = _notifications.where((n) => !n.isRead).length;
      print(
          'COMPTEUR NOTIFICATION MIS À JOUR: $unreadCount notifications non lues');
    } catch (e) {
      print('Erreur lors du chargement des notifications depuis Firestore: $e');
    }
  }

  /// Obtenir le nombre de notifications non lues
  Future<int> getUnreadCount({String? storeId}) async {
    try {
      // Compter les notifications non lues locales d'abord
      int localCount = 0;

      if (storeId != null) {
        localCount = _notifications
            .where((n) => !n.isRead && n.storeId == storeId)
            .length;
      } else {
        localCount = _notifications.where((n) => !n.isRead).length;
      }

      // Si nécessaire, faire une vérification dans Firestore pour être sûr
      final userData = await _getUserData();
      final String userId = userData['userId'] ?? 'anonymous';

      if (userId.isNotEmpty && userId != 'anonymous') {
        if (storeId != null && storeId.isNotEmpty) {
          // Compter les notifications de l'utilisateur pour ce magasin
          final AggregateQuerySnapshot userStoreCount = await _firestore
              .collection(_notificationsUserCollection)
              .doc(userId)
              .collection('notifications')
              .where('isRead', isEqualTo: false)
              .where('storeId', isEqualTo: storeId)
              .count()
              .get();

          return userStoreCount.count ?? 0;
        } else {
          // Compter toutes les notifications de l'utilisateur
          final AggregateQuerySnapshot userCount = await _firestore
              .collection(_notificationsUserCollection)
              .doc(userId)
              .collection('notifications')
              .where('isRead', isEqualTo: false)
              .count()
              .get();

          return userCount.count ?? 0;
        }
      }

      // Si aucune donnée Firestore n'est disponible, retourner le compte local
      return localCount;
    } catch (e) {
      print('Erreur lors du comptage des notifications non lues: $e');

      // En cas d'erreur, utiliser le compte local
      if (storeId != null) {
        return _notifications
            .where((n) => !n.isRead && n.storeId == storeId)
            .length;
      } else {
        return _notifications.where((n) => !n.isRead).length;
      }
    }
  }

  /// Fermer le contrôleur de stream lors de la destruction
  void dispose() {
    _notificationStreamController.close();
  }

  // ======== MÉTHODES POUR CRÉER DIFFÉRENTS TYPES DE NOTIFICATIONS ========

  /// Créer une notification pour les opérations de stock
  Future<void> createStockNotification({
    required String storeId,
    required String storeName,
    required String productName,
    required num quantity,
    required String operation, // 'entry', 'adjustment', 'transfer', etc.
    String? userId,
    String? userName,
    String? additionalInfo,
    Map<String, dynamic>? additionalData, // Ajout du nouveau paramètre
  }) async {
    String title;
    String body;

    switch (operation) {
      case 'entry':
        title = 'Entrée en stock';
        body = '$quantity ${productName}(s) ajouté(s) au stock de $storeName';
        break;
      case 'adjustment':
        title = 'Ajustement de stock';
        body = 'Stock de $productName ajusté à $quantity dans $storeName';
        break;
      case 'transfer':
        title = 'Transfert de stock';
        body = '$quantity ${productName}(s) transféré(s) depuis $storeName';
        break;
      case 'low_stock':
        title = 'Alerte stock faible';
        body =
            'Le produit $productName est en rupture de stock dans $storeName (reste: $quantity)';
        break;
      default:
        title = 'Opération de stock';
        body = 'Opération effectuée sur $productName dans $storeName';
    }

    // Ajouter les informations supplémentaires si fournies
    if (additionalInfo != null && additionalInfo.isNotEmpty) {
      body += ' - $additionalInfo';
    }

    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'stock',
      data: {
        'productName': productName,
        'quantity': quantity,
        'operation': operation,
        'storeId': storeId,
        'additionalInfo': additionalInfo,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Créer une notification pour les opérations de vente
  Future<void> createSaleNotification({
    required String storeId,
    required String storeName,
    required double amount,
    String? clientName,
    String? userId,
    String? userName,
    String? saleId,
    List<Map<String, dynamic>>? products,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    // Construire le corps de la notification
    String clientInfo =
        clientName != null && clientName.isNotEmpty ? ' à $clientName' : '';

    String body =
        'Vente de ${amount.toStringAsFixed(2)} FCFA$clientInfo dans $storeName';

    // Ajouter des détails sur les produits si disponibles
    String productsInfo = '';
    if (products != null && products.isNotEmpty) {
      int productCount = products.length;
      String firstProduct = products.first['nomProduit'] ?? 'Produit';

      if (productCount == 1) {
        productsInfo = ' ($firstProduct)';
      } else {
        productsInfo =
            ' ($firstProduct et ${productCount - 1} autre(s) produit(s))';
      }

      body += productsInfo;
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: 'Nouvelle vente',
      body: body,
      type: 'sale',
      data: {
        'amount': amount,
        'clientName': clientName,
        'storeId': storeId,
        'saleId': saleId,
        'products': products,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Créer une notification pour les changements de produit
  Future<void> createProductNotification({
    required String storeId,
    required String storeName,
    required String productName,
    required String action, // 'create', 'update', 'delete', 'price_change'
    String? userId,
    String? userName,
    Map<String, dynamic>? additionalData,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    String title;
    String body;

    switch (action) {
      case 'create':
        title = 'Nouveau produit';
        body = 'Produit $productName ajouté dans $storeName';
        break;
      case 'update':
        title = 'Produit mis à jour';
        body = 'Produit $productName modifié dans $storeName';
        break;
      case 'delete':
        title = 'Produit supprimé';
        body = 'Produit $productName supprimé de $storeName';
        break;
      case 'price_change':
        double? newPrice = additionalData?['newPrice'];
        title = 'Prix mis à jour';
        body = 'Prix de $productName modifié dans $storeName';
        if (newPrice != null) {
          body =
              'Prix de $productName modifié à ${newPrice.toStringAsFixed(2)} FCFA dans $storeName';
        }
        break;
      case 'stock_threshold':
        title = 'Seuil de stock modifié';
        body = 'Seuil de stock pour $productName modifié dans $storeName';
        break;
      default:
        title = 'Modification de produit';
        body = 'Changement effectué sur $productName dans $storeName';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'product',
      data: {
        'productName': productName,
        'action': action,
        'storeId': storeId,
        ...?additionalData,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Créer une notification pour les opérations de transfert
  Future<void> createTransferNotification({
    required String sourceStoreId,
    required String sourceStoreName,
    required String destStoreId,
    required String destStoreName,
    required List<Map<String, dynamic>> products,
    String? userId,
    String? userName,
    String? transferId,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    // Construire le message de notification
    int productCount = products.length;
    String firstProductName = products.first['produitNom'] ?? 'produit';
    double firstProductQty = products.first['quantite'] ?? 0;

    String productInfo;
    if (productCount == 1) {
      productInfo = '$firstProductQty ${firstProductName}(s)';
    } else {
      productInfo =
          '$firstProductQty ${firstProductName}(s) et ${productCount - 1} autre(s) produit(s)';
    }

    // Créer deux notifications - une pour chaque magasin impliqué

    // 1. Notification pour le magasin source
    final sourceNotification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: 'Transfert sortant',
      body: 'Transfert de $productInfo vers $destStoreName',
      type: 'transfer_out',
      data: {
        'sourceStoreId': sourceStoreId,
        'sourceStoreName': sourceStoreName,
        'destStoreId': destStoreId,
        'destStoreName': destStoreName,
        'products': products,
        'transferId': transferId,
      },
      timestamp: DateTime.now(),
      storeId: sourceStoreId,
      storeName: sourceStoreName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(sourceNotification);

    // 2. Notification pour le magasin destination (avec un ID légèrement différent)
    final destNotification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch +
          1, // +1 pour éviter les conflits d'ID
      title: 'Transfert entrant',
      body: 'Réception de $productInfo depuis $sourceStoreName',
      type: 'transfer_in',
      data: {
        'sourceStoreId': sourceStoreId,
        'sourceStoreName': sourceStoreName,
        'destStoreId': destStoreId,
        'destStoreName': destStoreName,
        'products': products,
        'transferId': transferId,
      },
      timestamp: DateTime.now(),
      storeId: destStoreId,
      storeName: destStoreName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(destNotification);

    // Afficher la notification locale uniquement pour le magasin actuel de l'utilisateur
    final userData = await _getUserData();
    final String? currentStoreId = userData['magasinId'];

    if (currentStoreId == sourceStoreId) {
      await _showLocalNotification(sourceNotification);
    } else if (currentStoreId == destStoreId) {
      await _showLocalNotification(destNotification);
    }
  }

  /// Créer une notification pour les activités utilisateur (connexion, changement de magasin, etc.)
  Future<void> createUserActivityNotification({
    required String userId,
    required String userName,
    required String action, // 'login', 'logout', 'store_change', etc.
    String? storeId,
    String? storeName,
    Map<String, dynamic>? additionalData,
  }) async {
    String title;
    String body;

    switch (action) {
      case 'login':
        title = 'Connexion utilisateur';
        body = '$userName s\'est connecté';
        if (storeId != null && storeName != null) {
          body += ' dans $storeName';
        }
        break;
      case 'logout':
        title = 'Déconnexion utilisateur';
        body = '$userName s\'est déconnecté';
        break;
      case 'store_change':
        String? previousStoreName = additionalData?['previousStoreName'];
        title = 'Changement de magasin';
        if (previousStoreName != null && storeName != null) {
          body = '$userName est passé de $previousStoreName à $storeName';
        } else if (storeName != null) {
          body = '$userName a rejoint $storeName';
        } else {
          body = '$userName a changé de magasin';
        }
        break;
      case 'role_change':
        title = 'Rôle modifié';
        body = 'Le rôle de $userName a été modifié';
        if (additionalData?['newRole'] != null) {
          body += ' en ${additionalData!['newRole']}';
        }
        break;
      default:
        title = 'Activité utilisateur';
        body = 'Activité de $userName';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'user_activity',
      data: {
        'userId': userId,
        'userName': userName,
        'action': action,
        'storeId': storeId,
        'storeName': storeName,
        ...?additionalData,
      },
      timestamp: DateTime.now(),
      storeId: storeId ?? '',
      storeName: storeName ?? '',
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);

    // Afficher la notification locale uniquement si c'est une action pertinente
    if (action != 'logout') {
      await _showLocalNotification(notification);
    }
  }
  // Fonctions à ajouter à votre NotificationService pour couvrir toutes les actions importantes

  /// Pour les opérations liées aux utilisateurs
  Future<void> createUserNotification({
    required String userId,
    required String userName,
    required String
        action, // 'create', 'update', 'delete', 'role_change', 'login', 'logout'
    String? storeId,
    String? storeName,
    Map<String, dynamic>? additionalData,
  }) async {
    String title;
    String body;

    switch (action) {
      case 'create':
        title = 'Nouvel utilisateur';
        body = 'L\'utilisateur $userName a été créé';
        break;
      case 'update':
        title = 'Profil mis à jour';
        body = 'Le profil de $userName a été mis à jour';
        break;
      case 'delete':
        title = 'Utilisateur supprimé';
        body = 'L\'utilisateur $userName a été supprimé';
        break;
      case 'role_change':
        String newRole = additionalData?['newRole'] ?? 'inconnu';
        title = 'Rôle modifié';
        body = 'Le rôle de $userName a été changé en $newRole';
        break;
      case 'password_reset':
        title = 'Mot de passe réinitialisé';
        body = 'Le mot de passe de $userName a été réinitialisé';
        break;
      case 'login':
        title = 'Connexion';
        body = '$userName s\'est connecté';
        if (storeName != null && storeName.isNotEmpty) {
          body += ' dans $storeName';
        }
        break;
      case 'logout':
        title = 'Déconnexion';
        body = '$userName s\'est déconnecté';
        break;
      default:
        title = 'Activité utilisateur';
        body = 'Action sur le compte de $userName';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'user_activity',
      data: {
        'userId': userId,
        'userName': userName,
        'action': action,
        'storeId': storeId,
        'storeName': storeName,
        ...?additionalData,
      },
      timestamp: DateTime.now(),
      storeId: storeId ?? '',
      storeName: storeName ?? '',
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Pour les ajustements de prix des produits
  Future<void> createPriceAdjustmentNotification({
    required String storeId,
    required String storeName,
    required String productName,
    required double oldPrice,
    required double newPrice,
    String? userId,
    String? userName,
    String? productId,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: 'Prix modifié',
      body:
          'Le prix de $productName est passé de ${oldPrice.toStringAsFixed(2)} FCFA à ${newPrice.toStringAsFixed(2)} FCFA',
      type: 'product',
      data: {
        'productName': productName,
        'productId': productId,
        'action': 'price_change',
        'oldPrice': oldPrice,
        'newPrice': newPrice,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Créer une notification pour les opérations de fournisseurs
  Future<void> createSupplierNotification({
    required String storeId,
    required String storeName,
    required String supplierName,
    required String
        action, // 'create', 'update', 'delete', 'status_change', 'order_placed', 'payment_made', 'delivery_received'
    String? userId,
    String? userName,
    String? supplierId,
    String? contact,
    String? pays,
    bool? isActive,
    String? orderNumber,
    double? orderAmount,
    Map<String, dynamic>? additionalData,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    String title;
    String body;

    switch (action) {
      case 'create':
        title = 'Nouveau fournisseur';
        body = 'Le fournisseur $supplierName a été ajouté.';
        if (pays != null && pays.isNotEmpty) {
          body += ' (Pays: $pays)';
        }
        if (contact != null && contact.isNotEmpty) {
          body += '\nContact: $contact';
        }
        break;

      case 'update':
        title = 'Fournisseur mis à jour';
        body =
            'Les informations du fournisseur $supplierName ont été modifiées.';
        if (contact != null && contact.isNotEmpty) {
          body += '\nNouveau contact: $contact';
        }
        if (pays != null && pays.isNotEmpty) {
          body += '\nNouveau pays: $pays';
        }
        break;

      case 'delete':
        title = 'Fournisseur supprimé';
        body = 'Le fournisseur $supplierName a été supprimé.';
        break;

      case 'status_change':
        title = 'Statut du fournisseur modifié';
        if (isActive != null) {
          body =
              'Le fournisseur $supplierName est maintenant ${isActive ? "actif" : "inactif"}';
        } else {
          body = 'Le statut du fournisseur $supplierName a été modifié ';
        }
        break;

      case 'order_placed':
        title = 'Commande passée';
        String orderInfo = orderNumber != null ? ' (N° $orderNumber)' : '';
        String amountInfo = orderAmount != null
            ? ' d\'un montant de ${orderAmount.toStringAsFixed(2)} FCFA'
            : '';
        body = 'Commande$orderInfo passée auprès de $supplierName$amountInfo';
        break;

      case 'payment_made':
        title = 'Paiement effectué';
        String amountInfo = orderAmount != null
            ? ' de ${orderAmount.toStringAsFixed(2)} FCFA'
            : '';
        body = 'Paiement$amountInfo effectué à $supplierName';
        if (orderNumber != null) {
          body += ' pour la commande $orderNumber';
        }
        break;

      case 'delivery_received':
        title = 'Livraison reçue';
        body = 'Livraison reçue de $supplierName dans ';
        if (orderNumber != null) {
          body += ' pour la commande $orderNumber';
        }
        break;

      case 'return_initiated':
        title = 'Retour produits';
        body = 'Retour de produits initié vers $supplierName';
        if (orderNumber != null) {
          body += ' concernant la commande $orderNumber';
        }
        break;

      default:
        title = 'Opération fournisseur';
        body =
            'Action effectuée sur le fournisseur $supplierName dans $storeName';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'supplier',
      data: {
        'supplierName': supplierName,
        'supplierId': supplierId,
        'contact': contact,
        'pays': pays,
        'isActive': isActive,
        'action': action,
        'storeId': storeId,
        'orderNumber': orderNumber,
        'orderAmount': orderAmount,
        ...?additionalData,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Pour les opérations d'inventaire et de seuil d'alerte
  Future<void> createInventoryNotification({
    required String storeId,
    required String storeName,
    required String productName,
    required String action, // 'inventory_count', 'threshold_change'
    required num oldValue,
    required num newValue,
    String? userId,
    String? userName,
    String? productId,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    String title;
    String body;

    switch (action) {
      case 'inventory_count':
        title = 'Inventaire effectué';
        body = 'Stock de $productName ajusté de $oldValue à $newValue';
        break;
      case 'threshold_change':
        title = 'Seuil d\'alerte modifié';
        body =
            'Seuil d\'alerte pour $productName modifié de $oldValue à $newValue';
        break;
      default:
        title = 'Ajustement de stock';
        body = 'Stock de $productName modifié';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'stock',
      data: {
        'productName': productName,
        'productId': productId,
        'operation': action,
        'oldValue': oldValue,
        'newValue': newValue,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Pour les opérations sur le magasin
  Future<void> createStoreNotification({
    required String storeId,
    required String storeName,
    required String action, // 'create', 'update', 'delete', 'settings_change'
    String? userId,
    String? userName,
    Map<String, dynamic>? additionalData,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    String title;
    String body;

    switch (action) {
      case 'create':
        title = 'Nouveau magasin';
        body = 'Le magasin $storeName a été créé';
        break;
      case 'update':
        title = 'Magasin mis à jour';
        body = 'Les informations du magasin $storeName ont été mises à jour';
        break;
      case 'delete':
        title = 'Magasin supprimé';
        body = 'Le magasin $storeName a été supprimé';
        break;

      default:
        title = 'Action sur le magasin';
        body = 'Action effectuée sur le magasin $storeName';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'store',
      data: {
        'storeId': storeId,
        'storeName': storeName,
        'action': action,
        ...?additionalData,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Pour les opérations liées à la trésorerie
  Future<void> createFinanceNotification({
    required String storeId,
    required String storeName,
    required String action, // 'expense', 'income', 'report'
    required double amount,
    String? category,
    String? description,
    String? userId,
    String? userName,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    String title;
    String body;

    switch (action) {
      case 'expense':
        title = 'Nouvelle dépense';
        String categoryInfo = category != null ? ' ($category)' : '';
        body =
            'Dépense de ${amount.toStringAsFixed(2)} FCFA$categoryInfo dans $storeName';
        break;
      case 'income':
        title = 'Nouvelle recette';
        String categoryInfo = category != null ? ' ($category)' : '';
        body =
            'Recette de ${amount.toStringAsFixed(2)} FCFA$categoryInfo dans $storeName';
        break;
      case 'report':
        title = 'Rapport financier';
        body = 'Rapport financier généré pour $storeName';
        break;
      default:
        title = 'Opération financière';
        body = 'Opération de ${amount.toStringAsFixed(2)} FCFA dans $storeName';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'finance',
      data: {
        'storeId': storeId,
        'action': action,
        'amount': amount,
        'category': category,
        'description': description,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Pour les rapports et statistiques
  Future<void> createReportNotification({
    required String storeId,
    required String storeName,
    required String reportType, // 'sales', 'stock', 'finance', 'performance'
    String? period,
    String? userId,
    String? userName,
    Map<String, dynamic>? reportData,
  }) async {
    // Si userId/userName ne sont pas fournis, les récupérer
    if (userId == null || userName == null) {
      final userData = await _getUserData();
      userId = userData['userId'];
      userName = userData['userName'];
    }

    String title;
    String body;
    String periodInfo = period != null ? ' pour la période $period' : '';

    switch (reportType) {
      case 'sales':
        title = 'Rapport de ventes';
        body = 'Rapport de ventes généré pour $storeName$periodInfo';
        break;
      case 'stock':
        title = 'Rapport de stock';
        body = 'Rapport de stock généré pour $storeName$periodInfo';
        break;
      case 'finance':
        title = 'Rapport financier';
        body = 'Rapport financier généré pour $storeName$periodInfo';
        break;
      case 'performance':
        title = 'Analyse de performance';
        body = 'Analyse de performance générée pour $storeName$periodInfo';
        break;
      default:
        title = 'Nouveau rapport';
        body = 'Rapport généré pour $storeName$periodInfo';
    }

    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      type: 'report',
      data: {
        'storeId': storeId,
        'reportType': reportType,
        'period': period,
        'reportData': reportData,
      },
      timestamp: DateTime.now(),
      storeId: storeId,
      storeName: storeName,
      userId: userId,
      userName: userName,
    );

    await _addNotification(notification);
    await _showLocalNotification(notification);
  }

  /// Créer une notification système générale
  // Modifier la classe NotificationService

// Remplacer ou adapter votre méthode createSystemNotification
  Future<void> createSystemNotification({
    required String title,
    required String body,
    String? storeId,
    String? storeName,
    String? userId,
    String? userName,
    required String type,
    Map<String, dynamic> additionalData = const {},
  }) async {
    try {
      // Créer une clé unique basée sur les paramètres essentiels pour les ventes
      if (type == 'sale' || type == 'sale_modified') {
        String venteId = additionalData['venteId'] ?? '';
        String action = additionalData['action'] ?? '';
        String uniqueKey = "$type:$venteId:$action";

        // Vérifier si une notification similaire a été créée récemment
        int? lastTimestamp = _recentNotifications[uniqueKey];
        int currentTime = DateTime.now().millisecondsSinceEpoch;

        if (lastTimestamp != null && (currentTime - lastTimestamp) < 10000) {
          // Si moins de 10 secondes se sont écoulées depuis la dernière notification
          print('DOUBLONS: Notification ignorée - $uniqueKey');
          return; // Ne pas créer de notification dupliquée
        }

        // Enregistrer cette notification
        _recentNotifications[uniqueKey] = currentTime;

        // Nettoyer les anciennes entrées (optionnel)
        _cleanupOldEntries();
      }

      // Continuer avec votre implémentation existante pour créer la notification
      // [VOTRE CODE DE CRÉATION DE NOTIFICATION EXISTANT]

      // Exemple simplifié qui doit être adapté à votre code:
      int notificationId = DateTime.now().millisecondsSinceEpoch.toInt();

      final notification = NotificationModel(
        id: notificationId,
        title: title,
        body: body,
        type: type,
        timestamp: DateTime.now(),
        storeId: storeId ?? '',
        storeName: storeName ?? '',
        userId: userId,
        userName: userName,
        isRead: false,
        data: additionalData,
      );

      // Ajouter aux notifications (utilisez votre méthode existante)
      notifications.add(notification);

      // Si vous avez un contrôleur de stream, utilisez-le
      // Sinon, adaptez ou supprimez cette ligne
      if (notificationStream != null) {
        // Utilisez la façon dont vous émettez les notifications dans votre code
      }

      return;
    } catch (e) {
      print('Erreur lors de la création de notification: $e');
    }
  }

// Ajouter cette méthode à votre classe NotificationService
  void _cleanupOldEntries() {
    int currentTime = DateTime.now().millisecondsSinceEpoch;
    _recentNotifications.removeWhere((key, timestamp) =>
        (currentTime - timestamp) >
        60000); // Supprimer les entrées de plus d'une minute
  }
}

/// Gestionnaire de messages Firebase en arrière-plan
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // S'assurer que Firebase est initialisé
  await Firebase.initializeApp();

  print('Notification reçue en arrière-plan: ${message.notification?.title}');

  // Enregistrer les données du message pour les traiter au prochain démarrage de l'application
  try {
    // Récupérer les données actuelles
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String> pendingMessages =
        prefs.getStringList('pending_fcm_messages') ?? [];

    // Ajouter le nouveau message
    pendingMessages.add(jsonEncode({
      'title': message.notification?.title,
      'body': message.notification?.body,
      'data': message.data,
      'receivedAt': DateTime.now().toIso8601String(),
    }));

    // Limiter le nombre de messages en attente (garder les 20 plus récents)
    if (pendingMessages.length > 20) {
      pendingMessages = pendingMessages.sublist(pendingMessages.length - 20);
    }

    // Sauvegarder la liste mise à jour
    await prefs.setStringList('pending_fcm_messages', pendingMessages);
  } catch (e) {
    print('Erreur lors du traitement du message en arrière-plan: $e');
  }
}
