import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/gestion_utilisateurs_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20utilisateur%20tablet/gestion_utilisateurs_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20utlisateur/gestion_utilisateurs_phone.dart';


class RedirectionGestionUtilisateurs extends StatelessWidget {
  const RedirectionGestionUtilisateurs({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: GestionUtilisateursPhone(),
          onTablet: GestionUtilisateursTablet(),
          onDesktop: GestionUtilisateursOrdi()),
    ));
  }
}
