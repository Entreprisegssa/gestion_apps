import 'dart:async';
import 'dart:math' as Math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';
import 'package:gestion_apps/variable/couleur.dart';

// Définir le type de callback pour la fonction ensureVisible
typedef EnsureVisibleCallback = void Function(GlobalKey key);

class appsTutorialService {
  // Singleton pattern
  static final appsTutorialService _instance =
      appsTutorialService._internal();
  factory appsTutorialService() => _instance;
  appsTutorialService._internal();

  // Clés pour SharedPreferences
  static const String _keyTutorialComplete = 'tutorial_completed';
  static const String _keyTutorialAppBarComplete = 'tutorial_appbar_completed';
  static const String _keyFirstLogin = 'first_login_completed';

  // Variable pour suivre si un tutoriel est en cours
  bool _isTutorialRunning = false;

  // Instances de TutorialCoachMark
  TutorialCoachMark? _appBarTutorial;

  // ScrollController actif pour le Drawer
  ScrollController? _activeScrollController;

  // Callback pour assurer la visibilité des éléments
  EnsureVisibleCallback? _ensureVisibleCallback;
  bool _hasFinalMessageBeenShown = false;

  // Méthodes pour gérer l'état du tutoriel
  Future<bool> isFirstLoginCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyFirstLogin) ?? false;
  }

  Future<void> completeFirstLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyFirstLogin, true);
  }

  Future<bool> isTutorialCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyTutorialComplete) ?? false;
  }

  Future<bool> isAppBarTutorialCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyTutorialAppBarComplete) ?? false;
  }

  Future<void> completeAppBarTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialAppBarComplete, true);
  }

  Future<void> completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTutorialComplete, true);
    await prefs.setBool(_keyTutorialAppBarComplete, true);
    await prefs.setBool(_keyFirstLogin,
        true); // Marquer aussi comme première connexion complétée
  }

  Future<void> resetTutorial({bool resetFirstLogin = false}) async {
    final prefs = await SharedPreferences.getInstance();

    // Réinitialiser les indicateurs de tutoriel
    await prefs.setBool(_keyTutorialComplete, false);
    await prefs.setBool(_keyTutorialAppBarComplete, false);

    // Réinitialiser l'indicateur de première connexion uniquement si demandé
    if (resetFirstLogin) {
      await prefs.setBool(_keyFirstLogin, false);
      print("Première connexion réinitialisée: false");
    }

    print("Tutoriel réinitialisé - complet: false, appbar: false");
  }

  // Tutoriel simple si les conditions ne permettent pas le tutoriel complet
  Future<void> startSimpleTutorial(
    BuildContext context,
    Map<String, GlobalKey> keys,
    Map<String, bool> userPermissions,
  ) async {
    print("=== DÉMARRAGE D'UN TUTORIEL SIMPLE DIRECT ===");

    // Vérifier que les clés essentielles sont valides
    if (keys['welcome']?.currentContext == null) {
      print("ERREUR: Clé 'welcome' invalide");
      return;
    }

    // Créer une cible simple pour montrer que le tutoriel fonctionne
    final List<TargetFocus> targets = [
      TargetFocus(
        identify: 'simpleTutorial',
        keyTarget: keys['welcome']!,
        enableOverlayTab: true,
        shape: ShapeLightFocus.RRect,
        radius: 10,
        contents: [
          TargetContent(
            align: ContentAlign.bottom,
            builder: (context, controller) {
              return Container(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Tutoriel Relancé!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Vous pouvez explorer à nouveau les fonctionnalités de l\'application.',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () {
                        controller.skip();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Fermer',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    ];

    // Créer un tutoriel simple
    final simpleTutorial = TutorialCoachMark(
      targets: targets,
      colorShadow: Colors.black.withOpacity(0.8),
      textSkip: "Passer",
      paddingFocus: 10,
      opacityShadow: 0.8,
      onFinish: () {
        print("Tutoriel simple terminé");
      },
      onSkip: () {
        print("Tutoriel simple sauté");
        return true;
      },
    );

    // Afficher le tutoriel
    await Future.delayed(Duration(milliseconds: 300));
    try {
      simpleTutorial.show(context: context);
      print("Tutoriel simple affiché avec succès");
    } catch (e) {
      print("ERREUR lors de l'affichage du tutoriel simple: $e");
    }
  }

  // Vérifie si c'est la première connexion et démarre le tutoriel le cas échéant
  Future<void> checkAndStartTutorialIfFirstLogin(
      BuildContext context,
      Map<String, GlobalKey> keys,
      Map<String, bool> userPermissions,
      VoidCallback openDrawer,
      {ScrollController? scrollController,
      EnsureVisibleCallback? ensureVisibleCallback}) async {
    // Vérifier si c'est la première connexion
    final bool isFirstLogin = !(await isFirstLoginCompleted());

    // Vérifier aussi si le tutoriel est déjà complété
    final bool tutorialCompleted = await isTutorialCompleted();

    // Si c'est la première connexion et que le tutoriel n'est pas complété, le démarrer
    if (isFirstLogin && !tutorialCompleted && !_isTutorialRunning) {
      print("Première connexion détectée, démarrage du tutoriel");

      // Stocker le ScrollController pour l'utiliser plus tard
      _activeScrollController = scrollController;

      // Stocker le callback ensureVisible si fourni
      _ensureVisibleCallback = ensureVisibleCallback;

      // Démarrer le tutoriel
      await startAppBarTutorial(context, keys, userPermissions, openDrawer);

      // Marquer la première connexion comme complétée
      await completeFirstLogin();
    } else {
      print(
          "Ce n'est pas la première connexion ou le tutoriel est déjà complété");
    }
  } // Redémarrage complet du tutoriel

  Future<void> restartFullTutorial(
      BuildContext context,
      Map<String, GlobalKey> keys,
      Map<String, bool> userPermissions,
      VoidCallback openDrawer,
      {ScrollController? scrollController,
      EnsureVisibleCallback? ensureVisibleCallback}) async {
    print("=== REDÉMARRAGE COMPLET DU TUTORIEL ===");

    try {
      // 1. Réinitialiser les préférences du tutoriel mais garder la première connexion
      await resetTutorial(resetFirstLogin: false);

      // 2. Stocker le ScrollController et le callback si fournis
      _activeScrollController = scrollController;
      _ensureVisibleCallback = ensureVisibleCallback;

      if (_activeScrollController != null &&
          _activeScrollController!.hasClients) {
        // Remonter tout en haut du drawer
        await _activeScrollController!.animateTo(
          0,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        await Future.delayed(Duration(milliseconds: 300));
      }

      // 3. S'assurer qu'aucun tutoriel n'est en cours
      _isTutorialRunning = false;

      // 4. Créer les cibles du tutoriel AppBar avec ouverture du menu à la fin
      final targets = _createAppBarTargets(
        keys: keys,
        userPermissions: userPermissions,
        onCompleted: () async {
          await completeAppBarTutorial();
          await completeTutorial();

          openDrawer();

          await Future.delayed(Duration(milliseconds: 1000));
          await _showMenuOverviewStep(
              context, userPermissions); // Passer userPermissions
        },
      );

      // Si aucune cible n'a été trouvée, afficher juste le tutoriel simple
      if (targets.isEmpty) {
        print("Aucune cible AppBar valide, utilisation du tutoriel simple");
        await startSimpleTutorial(context, keys, userPermissions);
        return;
      }

      // Créer et afficher le tutoriel AppBar
      _appBarTutorial = TutorialCoachMark(
        targets: targets,
        colorShadow: Colors.black.withOpacity(0.8),
        textSkip: "Passer",
        paddingFocus: 10,
        opacityShadow: 0.8,
        onFinish: () {
          print("Tutoriel AppBar redémarré terminé normalement");
        },
        onSkip: () {
          print("Tutoriel AppBar sauté");
          completeAppBarTutorial();
          completeTutorial();

          openDrawer();
          Future.delayed(Duration(milliseconds: 1000), () async {
            await _showMenuOverviewStep(
                context, userPermissions); // Passer userPermissions
          });

          return true;
        },
      );

      // Afficher le tutoriel après un court délai
      await Future.delayed(Duration(milliseconds: 300));
      _appBarTutorial?.show(context: context);
    } catch (e) {
      print("ERREUR lors du redémarrage complet du tutoriel: $e");

      // En cas d'erreur, afficher au moins le tutoriel simple
      await startSimpleTutorial(context, keys, userPermissions);
    }
  }

  // Créer les cibles du tutoriel pour l'AppBar
  List<TargetFocus> _createAppBarTargets({
    required Map<String, GlobalKey> keys,
    required Map<String, bool> userPermissions,
    required VoidCallback onCompleted,
  }) {
    print("Création des cibles AppBar");
    final List<TargetFocus> targets = [];

    // Vérifier quelles clés existent et ont un contexte valide
    keys.forEach((key, value) {
      if (value.currentContext != null) {
        print("Clé $key a un contexte valide");
      } else {
        print("Clé $key n'a PAS de contexte valide");
      }
    });

    // 1. Étape de bienvenue
    if (keys['welcome']?.currentContext != null) {
      targets.add(
        TargetFocus(
          identify: 'welcome',
          keyTarget: keys['welcome']!,
          enableOverlayTab: true,
          shape: ShapeLightFocus.RRect,
          radius: 10,
          contents: [
            TargetContent(
              align: ContentAlign.bottom,
              builder: (context, controller) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.waving_hand, color: Colors.white, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Bienvenue sur apps Gestion',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Nous allons vous guider à travers les fonctionnalités principales de l\'application.',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: () {
                          controller.next();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.orange,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Commencer',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    // 2. Menu Button
    if (keys['menuButton']?.currentContext != null) {
      targets.add(
        TargetFocus(
          identify: 'menuButton',
          keyTarget: keys['menuButton']!,
          enableOverlayTab: true,
          contents: [
            TargetContent(
              align: ContentAlign.right,
              builder: (context, controller) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Menu Principal',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cliquez ici pour accéder à toutes les fonctionnalités de l\'application.',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () {
                        controller.next();
                      },
                      child: Text(
                        'Suivant',
                        style: TextStyle(
                            color: AppColors.orange,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    } // 3. Sélecteur de magasin (si applicable)
    final bool isAdmin = userPermissions['isAdmin'] == true;
    final bool isControleur = userPermissions['isControleur'] == true;

    if ((isAdmin || isControleur) &&
        keys['magasinSwitcher']?.currentContext != null) {
      print("Ajout de l'étape magasinSwitcher");
      targets.add(
        TargetFocus(
          identify: 'magasinSwitcher',
          keyTarget: keys['magasinSwitcher']!,
          enableOverlayTab: true,
          shape: ShapeLightFocus.RRect,
          contents: [
            TargetContent(
              align: ContentAlign.bottom,
              builder: (context, controller) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sélection de Magasin',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Vous pouvez changer de magasin à tout moment depuis ce bouton.',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () {
                        controller.next();
                      },
                      child: Text(
                        'Suivant',
                        style: TextStyle(
                            color: AppColors.orange,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    }

    // 4. Notifications
    if (keys['notification']?.currentContext != null) {
      print("Ajout de l'étape notification");
      targets.add(
        TargetFocus(
          identify: 'notification',
          keyTarget: keys['notification']!,
          enableOverlayTab: true,
          contents: [
            TargetContent(
              align: ContentAlign.left,
              builder: (context, controller) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Centre de Notifications',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Consultez vos notifications importantes ici.',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () {
                        controller.next();
                      },
                      child: Text(
                        'Suivant',
                        style: TextStyle(
                            color: AppColors.orange,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    }

    // 5. Profil avec bouton spécial pour terminer le tutoriel
    if (keys['profile']?.currentContext != null) {
      targets.add(
        TargetFocus(
          identify: 'profile',
          keyTarget: keys['profile']!,
          enableOverlayTab: true,
          contents: [
            TargetContent(
              align: ContentAlign.left,
              builder: (context, controller) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Votre Profil',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Accédez à votre profil et paramètres personnels ici.',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    // Bouton personnalisé pour la transition au menu
                    GestureDetector(
                      onTap: () {
                        controller.skip();
                        onCompleted();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Découvrir le menu',
                          style: TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    }

    print("Nombre total de cibles AppBar: ${targets.length}");
    return targets;
  }

  // Méthode pour démarrer le tutoriel de l'AppBar
  Future<void> startAppBarTutorial(
    BuildContext context,
    Map<String, GlobalKey> keys,
    Map<String, bool> userPermissions,
    VoidCallback openDrawer,
  ) async {
    print("Démarrage du tutoriel AppBar");

    // Vérifier si un tutoriel est déjà en cours
    if (_isTutorialRunning) {
      print("Un tutoriel est déjà en cours, attente...");
      await Future.delayed(Duration(milliseconds: 500));
      if (_isTutorialRunning) {
        print("Tutoriel toujours en cours, abandon");
        return;
      }
    }

    _isTutorialRunning = true;

    // Créer un Completer pour attendre la fin du tutoriel
    final completer = Completer<void>();

    try {
      // Vérifier si le tutoriel AppBar a déjà été complété
      // Dans la méthode startAppBarTutorial
      if (await isAppBarTutorialCompleted()) {
        print("AppBar déjà complétée, passage à la suite");
        _hasFinalMessageBeenShown = false; // Réinitialiser pour être sûr
        openDrawer();
        await Future.delayed(Duration(milliseconds: 1000));
        await _showMenuOverviewStep(context, userPermissions);
        completer.complete();
        _isTutorialRunning = false;
        return completer.future;
      }
      // Créer les cibles du tutoriel
      final targets = _createAppBarTargets(
        keys: keys,
        userPermissions: userPermissions,
        onCompleted: () async {
          // Marquer le tutoriel comme complété
          await completeAppBarTutorial();
          await completeTutorial();

          // Ouvrir le drawer et afficher la présentation du menu
          openDrawer();
          await Future.delayed(Duration(milliseconds: 1000));
          await _showMenuOverviewStep(context, userPermissions);

          // Le message final sera appelé par _showMenuOverviewStep

          // Compléter pour indiquer que le tutoriel est terminé
          if (!completer.isCompleted) {
            completer.complete();
          }
        },
      );

      // Si aucune cible valide n'a été trouvée, terminer immédiatement
      if (targets.isEmpty) {
        print("ERREUR: Aucune cible valide pour le tutoriel AppBar");
        completer.complete();
        _isTutorialRunning = false;
        return completer.future;
      }

      // Créer et configurer le tutoriel
      _appBarTutorial = TutorialCoachMark(
        targets: targets,
        colorShadow: Colors.black.withOpacity(0.8),
        textSkip: "Passer",
        paddingFocus: 10,
        opacityShadow: 0.8,
        onFinish: () async {
          print("Tutoriel AppBar terminé normalement");
        },
        onSkip: () {
          print("Tutoriel AppBar sauté");
          // Exécuter les opérations asynchrones sans attendre
          completeAppBarTutorial();
          completeTutorial();

          // Ouvrir le drawer
          openDrawer();

          // Afficher un message final après ouverture du drawer
          Future.delayed(Duration(milliseconds: 1000), () {
            _showFinalTutorialStep(context);
          });

          // Compléter pour indiquer que le tutoriel est terminé
          if (!completer.isCompleted) {
            completer.complete();
          }
          return true; // Retourne directement un bool, pas un Future<bool>
        },
      );

      // Afficher le tutoriel avec un délai
      await Future.delayed(Duration(milliseconds: 300));
      if (context.mounted) {
        _appBarTutorial?.show(context: context);
      } else {
        completer.complete();
      }
    } catch (e) {
      print("Erreur lors du démarrage du tutoriel AppBar: $e");
      _isTutorialRunning = false;
      completer.complete();
    }

    // Attendre la fin du processus
    await completer.future;
    _isTutorialRunning = false;
  }

  // Afficher l'étape finale du tutoriel (après l'ouverture du menu)
  Future<void> _showFinalTutorialStep(BuildContext context) async {
    if (_hasFinalMessageBeenShown) {
      print("Message final déjà affiché, ignoré");
      return;
    }

    // Marquer que le message a été affiché
    _hasFinalMessageBeenShown = true;
    print("Affichage de l'étape finale");

    final completer = Completer<void>();

    // Créer une clé globale pour l'étape finale centrée sur l'écran
    final finalKey = GlobalKey();

    // Après le rendu, ajouter un widget transparent au centre de l'écran
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) {
        completer.complete();
        return;
      }

      // Ajouter un widget Overlay pour servir de cible
      final OverlayState? overlayState = Overlay.of(context);
      if (overlayState == null) {
        completer.complete();
        return;
      }

      final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
      if (renderBox == null) {
        completer.complete();
        return;
      }

      final size = renderBox.size;

      final overlayEntry = OverlayEntry(
        builder: (context) {
          return Positioned(
            left: size.width / 2 - 50,
            top: size.height / 2 - 50,
            child: SizedBox(
              key: finalKey,
              width: 100,
              height: 100,
            ),
          );
        },
      );

      try {
        overlayState.insert(overlayEntry);

        // Créer les cibles pour l'étape finale
        final finalTargets = [
          TargetFocus(
            identify: "final",
            keyTarget: finalKey,
            shape: ShapeLightFocus.Circle,
            contents: [
              TargetContent(
                align: ContentAlign.bottom,
                builder: (context, controller) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, color: Colors.white, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          'Tutoriel Terminé !',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Vous êtes maintenant prêt à utiliser apps Gestion. Vous pouvez retrouver ce tutoriel dans les paramètres si besoin.',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: () {
                            controller.skip();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.orange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Terminer',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ];

        // Afficher le tutoriel final
        final finalTutorial = TutorialCoachMark(
          targets: finalTargets,
          colorShadow: Colors.black.withOpacity(0.8),
          hideSkip: true,
          paddingFocus: 10,
          opacityShadow: 0.8,
          onFinish: () {
            print("Étape finale terminée");
            try {
              overlayEntry.remove();
            } catch (e) {
              print("Error removing overlay: $e");
            }
            if (!completer.isCompleted) {
              completer.complete();
            }
          },
          onSkip: () {
            print("Étape finale sautée");
            try {
              overlayEntry.remove();
            } catch (e) {
              print("Error removing overlay: $e");
            }
            if (!completer.isCompleted) {
              completer.complete();
            }
            return true;
          },
        );

        // Afficher le tutoriel après un court délai
        Future.delayed(Duration(milliseconds: 300), () {
          if (context.mounted) {
            try {
              finalTutorial.show(context: context);
            } catch (e) {
              print("Erreur lors de l'affichage du tutoriel final: $e");
              overlayEntry.remove();
              if (!completer.isCompleted) {
                completer.complete();
              }
            }
          } else {
            overlayEntry.remove();
            if (!completer.isCompleted) {
              completer.complete();
            }
          }
        });
      } catch (e) {
        print("Erreur lors de l'affichage de l'étape finale: $e");
        try {
          overlayEntry.remove();
        } catch (_) {}
        if (!completer.isCompleted) {
          completer.complete();
        }
      }
    });

    return completer.future;
  }

  Future<void> _showMenuOverviewStep(
      BuildContext context, Map<String, bool> userPermissions) async {
    print("Affichage de la présentation du menu avec instructions");

    if (_hasFinalMessageBeenShown) {
      print("Message déjà affiché, on ne montre pas la présentation du menu");
      return;
    }

    final completer = Completer<void>();

    // Créer une clé globale pour l'étape centrée dans le menu
    final menuKey = GlobalKey();

    // Déterminer le rôle principal de l'utilisateur pour afficher les instructions appropriées
    bool isAdmin = userPermissions['isAdmin'] == true;
    bool isControleur = userPermissions['isControleur'] == true;
    bool isGerant = userPermissions['isGerant'] == true;
    bool isVendeur = userPermissions['isVendeur'] == true;

    // Préparer les instructions basées sur le rôle
    List<String> instructions = [];

    if (isAdmin) {
      instructions = [
        '1. Configuration initiale: Créez des magasins dans "Gestion Magasins"',
        '2. Gestion des utilisateurs: Configurez les utilisateurs et leurs droits d\'accès',
        '3. Catalogue produits: Créez des catégories, des produits et fixez les prix',
        '4. Fournisseurs: Gérez vos fournisseurs pour les approvisionnements',
        '5. Gestion des stocks: Enregistrez les entrées, ajustements et transferts',
        '6. Ventes et clients: Effectuez des ventes et gérez votre clientèle',
        '7. Rapports et tableaux de bord: Consultez l\'ensemble des statistiques',
        '8. Le sélecteur de magasin vous permet de basculer entre les magasins'
      ];
    } else if (isControleur) {
      instructions = [
        '1. Sélectionnez un magasin dans le sélecteur de magasin',
        '2. Vérifiez les statistiques et rapports dans "Statistiques"',
        '3. Contrôlez les produits et stocks dans "Centre de contrôle de produits"',
        '4. Gérez les entrées et ajustements de stock',
        '5. Surveillez les transferts entre magasins',
        '6. Vérifiez les rapports détaillés par produit'
      ];
    } else if (isGerant) {
      instructions = [
        '1. Consultez les statistiques de votre magasin',
        '2. Gérez vos stocks via "Entrée en Stock" et "Ajustement de Stock"',
        '3. Initiez des transferts vers d\'autres magasins si nécessaire',
        '4. Gérez vos clients dans "Clients"',
        '5. Réalisez des ventes via le module "Vendre"',
        '6. Consultez les rapports détaillés pour suivre la performance'
      ];
    } else if (isVendeur) {
      instructions = [
        '1. Gérez vos clients dans la section "Clients"',
        '2. Réalisez des ventes via le module "Vendre"',
        '3. Consultez la "Gestion des Ventes" pour suivre vos transactions',
        '4. Accédez à votre profil pour vos informations personnelles'
      ];
    } else {
      // Instructions génériques si aucun rôle spécifique n'est détecté
      instructions = [
        '1. Familiarisez-vous avec les fonctionnalités accessibles dans le menu',
        '2. Consultez votre profil pour vos informations personnelles',
        '3. Accédez aux paramètres généraux pour configurer l\'application'
      ];
    }

    // Titre et sous-titre spécifiques au rôle
    String roleTitle = '';
    String roleSubtitle = '';

    if (isAdmin) {
      roleTitle = 'En tant qu\'Administrateur';
      roleSubtitle =
          'Vous avez accès à toutes les fonctionnalités de l\'application. Voici un flux de travail recommandé:';
    } else if (isControleur) {
      roleTitle = 'En tant que Contrôleur';
      roleSubtitle =
          'Vous pouvez surveiller et contrôler les stocks et les rapports:';
    } else if (isGerant) {
      roleTitle = 'En tant que Gérant';
      roleSubtitle = 'Vous gérez les opérations quotidiennes de votre magasin:';
    } else if (isVendeur) {
      roleTitle = 'En tant que Vendeur';
      roleSubtitle = 'Vous pouvez réaliser des ventes et gérer vos clients:';
    } else {
      roleTitle = 'Votre guide';
      roleSubtitle = 'Voici les fonctionnalités accessibles:';
    }

    // Après le rendu, ajouter un widget overlay pour présenter le menu
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) {
        completer.complete();
        return;
      }

      // Ajouter un widget Overlay pour servir de cible
      final OverlayState? overlayState = Overlay.of(context);
      if (overlayState == null) {
        completer.complete();
        return;
      }

      final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
      if (renderBox == null) {
        completer.complete();
        return;
      }

      final size = renderBox.size;

      final overlayEntry = OverlayEntry(
        builder: (context) {
          return Positioned(
            left: 150, // Position à ajuster pour être sur le drawer
            top: size.height / 3,
            child: SizedBox(
              key: menuKey,
              width: 100,
              height: 100,
            ),
          );
        },
      );

      try {
        overlayState.insert(overlayEntry);

        // Créer les cibles pour la présentation du menu
        final menuTargets = [
          TargetFocus(
            identify: "menuOverview",
            keyTarget: menuKey,
            shape: ShapeLightFocus.RRect,
            radius: 10,
            contents: [
              TargetContent(
                align: ContentAlign.right,
                builder: (context, controller) {
                  return Container(
                    width: 320, // Largeur légèrement augmentée pour le contenu
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bienvenue dans apps Gestion',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          roleTitle,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          roleSubtitle,
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                        const SizedBox(height: 12),
                        ...instructions
                            .map((instruction) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    instruction,
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 14),
                                  ),
                                ))
                            .toList(),
                        const SizedBox(height: 20),
                        // In the _showFinalTutorialStep method, modify the onTap handler for the "Terminer" button:

                        GestureDetector(
                          onTap: () {
                            try {
                              // First call skip() which will handle the proper closing of the tutorial
                              controller.skip();

                              // Only try to remove the overlay if necessary (using a flag or try-catch)
                              // DO NOT call overlayEntry.remove() directly here as controller.skip()
                              // might already be removing it
                            } catch (e) {
                              print("Error in tutorial termination: $e");
                            } finally {
                              // Complete the completer to signal the tutorial is done
                              if (!completer.isCompleted) {
                                completer.complete();
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.orange,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Terminer',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        )
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ];

        // Afficher la présentation du menu
        final menuOverviewTutorial = TutorialCoachMark(
          targets: menuTargets,
          colorShadow: Colors.black.withOpacity(0.8),
          hideSkip: true,
          paddingFocus: 10,
          opacityShadow: 0.8,
          onFinish: () {
            print("Présentation du menu terminée");
            overlayEntry.remove();

            // Ajouter le message final après la présentation du menu
            Future.delayed(Duration(milliseconds: 500), () {
              _showFinalTutorialStep(context);
            });

            if (!completer.isCompleted) {
              completer.complete();
            }
          },
          onSkip: () {
            print("Présentation du menu sautée");
            overlayEntry.remove();

            // Ajouter quand même le message final
            Future.delayed(Duration(milliseconds: 500), () {
              _showFinalTutorialStep(context);
            });

            if (!completer.isCompleted) {
              completer.complete();
            }
            return true;
          },
        );

        // Afficher le tutoriel après un court délai
        Future.delayed(Duration(milliseconds: 500), () {
          if (context.mounted) {
            try {
              menuOverviewTutorial.show(context: context);
            } catch (e) {
              print(
                  "Erreur lors de l'affichage de la présentation du menu: $e");
              overlayEntry.remove();

              // En cas d'erreur, afficher quand même le message final
              Future.delayed(Duration(milliseconds: 500), () {
                _showFinalTutorialStep(context);
              });

              if (!completer.isCompleted) {
                completer.complete();
              }
            }
          } else {
            overlayEntry.remove();
            if (!completer.isCompleted) {
              completer.complete();
            }
          }
        });
      } catch (e) {
        print(
            "Erreur lors de la création de l'overlay de présentation du menu: $e");
        try {
          overlayEntry.remove();
        } catch (_) {}

        // En cas d'erreur, afficher quand même le message final
        Future.delayed(Duration(milliseconds: 500), () {
          _showFinalTutorialStep(context);
        });

        if (!completer.isCompleted) {
          completer.complete();
        }
      }
    });

    return completer.future;
  }
}

// Extension utilitaire pour les GlobalKey
extension GlobalKeyExtension on GlobalKey {
  bool get isAttached {
    return currentContext != null && currentContext!.findRenderObject() != null;
  }

  bool get isVisible {
    if (!isAttached) return false;

    final BuildContext context = currentContext!;
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    // Récupérer la taille de l'écran
    final screenSize = MediaQuery.of(context).size;

    // Vérifier si le widget est visible dans la fenêtre
    return position.dy + size.height > 0 &&
        position.dy < screenSize.height &&
        position.dx + size.width > 0 &&
        position.dx < screenSize.width;
  }
}
