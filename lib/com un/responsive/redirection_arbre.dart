import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/arbre/arbre_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/arbre/arbre_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/arbre/arbre_phone.dart';
import 'package:gestion_apps/redirection.dart';


class RedirectionArbre extends StatelessWidget {
  const RedirectionArbre({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: ArbrePhone(),
          onTablet: ArbreOrdi(),
          onDesktop: ArbreOrdi()),
    ));
  }
}
