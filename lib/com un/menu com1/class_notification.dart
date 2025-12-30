import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notification_panel.dart';

class NotificationPanelManager {
  // Instance singleton
  static final NotificationPanelManager _instance =
      NotificationPanelManager._internal();
  factory NotificationPanelManager() => _instance;
  NotificationPanelManager._internal();

  // État actuel
  bool _isPanelShown = false;
  BuildContext? _currentContext;

  // Pour notifier les changements d'état
  final _stateController = StreamController<bool>.broadcast();
  Stream<bool> get panelStateStream => _stateController.stream;

  // Méthode pour ouvrir le panneau de notifications en plein écran
  void showFullScreenNotificationsPanel(BuildContext context) {
    // Si un panneau est déjà ouvert, le fermer d'abord
    if (_isPanelShown) {
      hideNotificationsPanel();
      return;
    }

    // Sauvegarder le contexte
    _currentContext = context;

    // Ouvrir le panneau en affichant une nouvelle page
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder(
        opaque: false, // Rendre la page transparente
        pageBuilder: (context, animation, secondaryAnimation) {
          return _FullScreenNotificationPanel(
            onClose: () {
              hideNotificationsPanel();
            },
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Animation de transition
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          var tween =
              Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);

          return SlideTransition(
            position: offsetAnimation,
            child: child,
          );
        },
      ),
    );

    _isPanelShown = true;
    _stateController.add(true);
  }

  // Méthode pour fermer le panneau de notifications
  void hideNotificationsPanel() {
    if (_isPanelShown && _currentContext != null) {
      // Fermer la page actuelle
      Navigator.of(_currentContext!, rootNavigator: true).pop();

      _currentContext = null;
      _isPanelShown = false;
      _stateController.add(false);
    }
  }

  // Vérifier si un panneau est actuellement affiché
  bool isPanelVisible() {
    return _isPanelShown;
  }

  // Nettoyage des ressources
  void dispose() {
    _stateController.close();
  }
}

// Widget pour afficher les notifications en plein écran
class _FullScreenNotificationPanel extends StatelessWidget {
  final VoidCallback onClose;

  const _FullScreenNotificationPanel({
    Key? key,
    required this.onClose,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final panelWidth = screenSize.width * 0.9; // 80% de la largeur de l'écran

    return WillPopScope(
      onWillPop: () async {
        onClose();
        return false; // Ne pas fermer automatiquement, laisser onClose gérer
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            // Arrière-plan semi-transparent pour tout l'écran
            Positioned.fill(
              child: GestureDetector(
                onTap: onClose, // Fermer en tapant en dehors du panneau
                child: Container(
                  color: Colors.black.withOpacity(0.5),
                ),
              ),
            ),

            // Panneau de notifications
            Positioned(
              top: 0,
              right: 0,
              bottom: 0,
              width: panelWidth,
              child: GestureDetector(
                // Empêcher les clics de passer à travers le panneau
                onTap: () {},
                child: NotificationsPanel(
                  onClose: onClose,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
