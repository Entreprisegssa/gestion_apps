import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/profil_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/profil_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/profil_phone.dart';


class RedirectionGestionProfile extends StatelessWidget {
  const RedirectionGestionProfile({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: ProfilPhone(),
          onTablet: ProfilTable(),
          onDesktop: ProfilOrdi()),
    ));
  }
}
