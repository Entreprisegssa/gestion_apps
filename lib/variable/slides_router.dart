import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Types de transitions disponibles dans l'application RESIDO
enum appsTransitionType {
  /// Fondu simple
  fade,

  /// Glissement de droite à gauche
  slideRight,

  /// Glissement de gauche à droite
  slideLeft,

  /// Glissement du bas vers le haut
  slideUp,

  /// Glissement du haut vers le bas
  slideDown,

  /// Zoom entrant avec fondu
  zoomIn,

  /// Zoom sortant avec fondu
  zoomOut,

  /// Rotation avec fondu
  rotate,

  /// Effet de carte qui se retourne
  flip,

  /// Transition inspirée de Material Design 3
  material3,

  /// Transition élégante avec courbe et rebond
  elegant,
}

/// Classe utilitaire pour créer des transitions personnalisées pour RESIDO
class appsPageTransitions {
  /// Crée une transition de page personnalisée avec le type spécifié
  ///
  /// [key] - Clé unique pour la page
  /// [child] - Widget enfant à afficher
  /// [type] - Type de transition à appliquer
  /// [duration] - Durée de la transition (par défaut: 400ms)
  /// [reverseDuration] - Durée de la transition inverse (par défaut: égale à [duration])
  /// [alignment] - Alignement pour certaines transitions comme le zoom (par défaut: center)
  static CustomTransitionPage buildTransition({
    required LocalKey key,
    required Widget child,
    required appsTransitionType type,
    Duration? duration,
    Duration? reverseDuration,
    Alignment? alignment,
  }) {
    return CustomTransitionPage(
      key: key,
      child: child,
      transitionDuration: duration ?? const Duration(milliseconds: 400),
      reverseTransitionDuration:
          reverseDuration ?? duration ?? const Duration(milliseconds: 400),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return _buildTransition(
          context: context,
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          child: child,
          type: type,
          alignment: alignment ?? Alignment.center,
        );
      },
    );
  }

  /// Construit l'animation de transition selon le type spécifié
  static Widget _buildTransition({
    required BuildContext context,
    required Animation<double> animation,
    required Animation<double> secondaryAnimation,
    required Widget child,
    required appsTransitionType type,
    required Alignment alignment,
  }) {
    // Courbe d'animation standard pour RESIDO
    final Curve curve = Curves.easeOutCubic;
    final Animation<double> curvedAnimation = CurvedAnimation(
      parent: animation,
      curve: curve,
    );

    switch (type) {
      case appsTransitionType.fade:
        return FadeTransition(
          opacity: animation,
          child: child,
        );

      case appsTransitionType.slideRight:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );

      case appsTransitionType.slideLeft:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-1.0, 0.0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );

      case appsTransitionType.slideUp:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );

      case appsTransitionType.slideDown:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, -1.0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );

      case appsTransitionType.zoomIn:
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            alignment: alignment,
            scale: Tween<double>(
              begin: 0.8,
              end: 1.0,
            ).animate(curvedAnimation),
            child: child,
          ),
        );

      case appsTransitionType.zoomOut:
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            alignment: alignment,
            scale: Tween<double>(
              begin: 1.2,
              end: 1.0,
            ).animate(curvedAnimation),
            child: child,
          ),
        );

      case appsTransitionType.rotate:
        return FadeTransition(
          opacity: animation,
          child: RotationTransition(
            alignment: alignment,
            turns: Tween<double>(
              begin: 0.1,
              end: 0.0,
            ).animate(curvedAnimation),
            child: child,
          ),
        );

      case appsTransitionType.flip:
        // Flip transition using Transform
        final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
        return AnimatedBuilder(
          animation: curvedAnimation,
          builder: (context, child) {
            final double value = curvedAnimation.value;
            return Transform(
              alignment: alignment,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(3.1415926535897932 * (1 - value)),
              child: child,
            );
          },
          child: FadeTransition(
            opacity: animation,
            child: Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: child,
            ),
          ),
        );

      case appsTransitionType.material3:
        // Inspired by Material Design 3
        return FadeThroughTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          child: child,
        );

      case appsTransitionType.elegant:
        // Elegant custom transition with bounce effect
        final Animation<double> bounceAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.elasticOut,
          reverseCurve: Curves.easeOutQuint,
        );

        return FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
            ),
          ),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.0, 0.1),
              end: Offset.zero,
            ).animate(bounceAnimation),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.95, end: 1.0).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
                ),
              ),
              child: child,
            ),
          ),
        );
    }
  }
}

/// Widget de transition personnalisé inspiré par Material Design 3
class FadeThroughTransition extends StatelessWidget {
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  const FadeThroughTransition({
    Key? key,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Fade out the previous page
        FadeTransition(
          opacity: Tween<double>(begin: 1.0, end: 0.0).animate(
            CurvedAnimation(
              parent: secondaryAnimation,
              curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
            ),
          ),
          child: Container(color: Theme.of(context).scaffoldBackgroundColor),
        ),
        // Fade in the new page with a slight scale effect
        FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: animation,
              curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
            ),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
              ),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

/// Extension pour GoRouter pour faciliter l'utilisation des transitions RESIDO
extension ResidoGoRouterExtension on GoRouter {
  /// Crée une route GoRoute avec une transition RESIDO personnalisée
  static GoRoute residoRoute({
    required String path,
    required Widget Function(BuildContext, GoRouterState) builder,
    List<GoRoute> routes = const <GoRoute>[],
    appsTransitionType transitionType = appsTransitionType.fade,
    Duration? transitionDuration,
    Alignment? alignment,
    String? name,
  }) {
    return GoRoute(
      path: path,
      name: name,
      routes: routes,
      pageBuilder: (BuildContext context, GoRouterState state) {
        return appsPageTransitions.buildTransition(
          key: state.pageKey,
          child: builder(context, state),
          type: transitionType,
          duration: transitionDuration,
          alignment: alignment,
        );
      },
    );
  }
}
