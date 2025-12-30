import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/menu%20com1/class_notification.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';

class NotificationIconWithBadge extends StatefulWidget {
  final Color iconColor;
  final double iconSize;
  final Color badgeColor;

  const NotificationIconWithBadge({
    Key? key,
    this.iconColor = Colors.grey,
    this.iconSize = 30.0,
    this.badgeColor = Colors.red,
  }) : super(key: key);

  @override
  State<NotificationIconWithBadge> createState() =>
      _NotificationIconWithBadgeState();
}

class _NotificationIconWithBadgeState extends State<NotificationIconWithBadge> {
  final NotificationService _notificationService = NotificationService();
  // Nous utiliserons un manager singleton pour gérer l'état global des notifications
  final NotificationPanelManager _panelManager = NotificationPanelManager();

  int _unreadCount = 0;
  bool _isNotificationPanelOpen = false;
  late StreamSubscription _notificationSubscription;
  late StreamSubscription _panelStateSubscription;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    // Rafraîchir immédiatement le compteur au démarrage
    _updateUnreadCount();

    // Écouter les nouvelles notifications
    _notificationSubscription =
        _notificationService.notificationStream.listen((notification) {
      // Log pour le débogage
     
      // Forcer une mise à jour du compteur
      Future.delayed(Duration(milliseconds: 200), () {
        _updateUnreadCount();
      });
    });

    // Écouter l'état du panneau
    _panelStateSubscription = _panelManager.panelStateStream.listen((isOpen) {
      if (mounted) {
        setState(() {
          _isNotificationPanelOpen = isOpen;
        });

        // Si le panneau vient de se fermer, mettre à jour le compteur
        if (!isOpen) {
          Future.delayed(Duration(milliseconds: 300), () {
            _updateUnreadCount();
          });
        }
      }
    });

    // Ajouter un minuteur pour actualiser périodiquement le compteur
    _refreshTimer = Timer.periodic(Duration(seconds: 10), (_) {
      if (mounted) {
        _updateUnreadCount();
      }
    });
  }

  @override
  void dispose() {
    // Nettoyer les ressources
    _notificationSubscription.cancel();
    _panelStateSubscription.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _updateUnreadCount() async {
    try {
      final count = await _notificationService.getUnreadCount();

      // Log pour le débogage
      print("COMPTEUR NOTIFICATION MIS À JOUR: $count notifications non lues");

      if (mounted) {
        setState(() {
          _unreadCount = count;
        });
      }
    } catch (e) {
      print("ERREUR LORS DE LA MISE À JOUR DU COMPTEUR: $e");
    }
  }

  void _openNotificationsPanel() {
    // Vérifier si un panneau est déjà ouvert, dans ce cas le fermer d'abord
    if (_panelManager.isPanelVisible()) {
      _panelManager.hideNotificationsPanel();
      return; // Sortir pour éviter d'ouvrir immédiatement un nouveau panneau
    }
    
    // Utiliser le gestionnaire pour ouvrir le panneau en plein écran
    _panelManager.showFullScreenNotificationsPanel(context);
  }

  // Force un rafraîchissement du compteur
  void forceRefresh() {
    _updateUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          icon: Icon(
            _isNotificationPanelOpen
                ? Icons.notifications_active
                : Icons.notifications_outlined,
            color: widget.iconColor,
            size: widget.iconSize,
          ),
          onPressed: _openNotificationsPanel,
          tooltip: 'Notifications ($_unreadCount)',
        ),
        if (_unreadCount > 0)
          Positioned(
            top: 5,
            right: 5,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: widget.badgeColor,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Center(
                child: Text(
                  _unreadCount > 99 ? '99+' : _unreadCount.toString(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: _unreadCount > 99 ? 8 : 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}