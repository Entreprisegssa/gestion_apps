import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/vendre_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/vendre_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/vendre_phone.dart';

class RedirectionVendre extends StatelessWidget {
  const RedirectionVendre({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
     
      body: Redirection(
          onPhone: VendrePhone(),
          onTablet: VendreTablet(),
          onDesktop: VendreOrdi()),
    ));
  }
}
