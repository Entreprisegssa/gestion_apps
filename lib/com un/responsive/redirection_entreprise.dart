import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/infoentreprise.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/infoentreprisetablette.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/infoentreprisephone.dart';

class RedirectionEntreprise extends StatelessWidget {
  const RedirectionEntreprise({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: CompanyInfoScreenphone(),
          onTablet: CompanyInfoScreentablette(),
          onDesktop: CompanyInfoScreenordi()),
    ));
  }
}
