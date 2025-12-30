import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:gestion_apps/com%20un/functions/donnees_locales_user.dart';
import 'package:gestion_apps/com%20un/functions/provider.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/hors_connexion.dart';
import 'package:gestion_apps/roote.dart';
import 'package:provider/provider.dart';
import 'package:gestion_apps/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser Firebase en premier et attendre qu'il soit complètement initialisé
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialiser le service de stockage utilisateur
  final userStorage = UserStorageService();
  await userStorage.initialize();

  // Initialiser le service de notification APRÈS que Firebase soit pleinement initialisé
  final notificationService = NotificationService();
  try {
    await notificationService.initialize();
    print('Service de notification initialisé avec succès');
  } catch (e) {
    print('Erreur lors de l\'initialisation du service de notification: $e');
    // Continuer même en cas d'erreur pour ne pas bloquer l'application
  }

  // // Initialiser le service de reporting
  // final serviceReporting = ServiceReportingOptimiseNew();
  // await serviceReporting.initialize();

  // // Déclencher la mise à jour des rapports
  // await serviceReporting.triggerReportUpdate();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Ajouter le provider de rafraîchissement à l'application
        ChangeNotifierProvider(create: (_) => RefreshProvider()),
        // Vous pouvez ajouter d'autres providers ici si nécessaire
      ],
      child: MaterialApp.router(
        title: 'apps GESTION',
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('fr', 'FR'),
        ],
        locale: const Locale('fr', 'FR'),
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          // Intégration du widget de connectivité

          return ConnectivityScreen(
            child: child ?? const SizedBox(),
          );
        },
        routerConfig: router,
      ),
    );
  }
}
