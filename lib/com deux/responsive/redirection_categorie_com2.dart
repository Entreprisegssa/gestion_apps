import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/categorie/gestion_categorie_com2_ordi.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20phone/categorie/gestion_categorie_yedie_phone.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20tablet/categorie/gestion_categorie_com2_tablet.dart';
import 'package:gestion_apps/redirection.dart';


class RedirectionCategorieCom2 extends StatelessWidget {
  const RedirectionCategorieCom2({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Redirection(
          onPhone: GestionCategoriecom2Phone(),
          onTablet: GestionCategoriecom2Tablet(),
          onDesktop: GestionCategorieCom2Ordi(),
        ),
      ),
    );
  }
}
