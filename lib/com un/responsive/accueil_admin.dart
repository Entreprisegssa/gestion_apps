import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/accueil_admin_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/accueil_admin_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/accueil_admin_phone.dart';


class AccueilAdmin extends StatelessWidget {
  const AccueilAdmin({super.key});

 Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
     
      body: Redirection(
          onPhone: AccueilAdminPhone(),
          onTablet: AccueilAdminTablet(),
          onDesktop: AccueilAdminOrdi()),
    ));
  }
}
