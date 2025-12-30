import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/parametre_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/parametre_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/parametre_phone.dart';


class RedirectionParametre extends StatelessWidget {
  const RedirectionParametre({super.key});

 Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
     
      body: Redirection(
          onPhone: ParametrePhone(),
          onTablet: ParametreTablet(),
          onDesktop: ParametreOrdi()),
    ));
  }
}
