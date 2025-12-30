import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/redirection_rappel_roles_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/redirection_rappel_roles_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/redirection_rappel_roles_phone.dart';
import 'package:gestion_apps/redirection.dart';

class RedirectionRappelRoles extends StatelessWidget {
  const RedirectionRappelRoles({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: RedirectionRappelRolesPhone(),
          onTablet: RedirectionRappelRolesTablet(),
          onDesktop: RedirectionRappelRolesOrdi()),
    ));
  }
}
