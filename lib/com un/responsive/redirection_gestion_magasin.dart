import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/gestion_magasin_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20magasin%20tablet/gestion_magasin_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20magasin/gestion_magasin_phone.dart';

class RedirectionGestionMagasin extends StatelessWidget {
  const RedirectionGestionMagasin({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: GestionMagasinPhone(),
          onTablet: GestionMagasinTablet(),
          onDesktop: GestionMagasinOrdi()),
    ));
  }
}
