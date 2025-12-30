import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion_categorie_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion_categorie_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion_categorie_phone.dart';

class RedirectionCategorie extends StatelessWidget {
  const RedirectionCategorie({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: GestionCategoriePhone(),
          onTablet: GestionCategorieTablet(),
          onDesktop: GestionCategorieOrdi()),
    ));
  }
}
