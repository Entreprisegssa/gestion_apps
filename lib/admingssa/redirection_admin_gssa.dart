import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/accueil_admin_gssa_ordi.dart';
import 'package:gestion_apps/admingssa/accueil_admin_gssa_phone.dart';
import 'package:gestion_apps/admingssa/accueil_admin_gssa_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/variable/couleur.dart';

class RedirectionAdminGssa extends StatelessWidget {
  const RedirectionAdminGssa({super.key});

    @override
  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      backgroundColor: AppColors.blanc,
      body: Redirection(
          onPhone: AccueilAdminGssaPhone(),
          onTablet: AccueilAdminGssaTablet(),
          onDesktop: AccueilAdminGssaOrdi()
        ),
    ));
  }
}