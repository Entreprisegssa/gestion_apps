import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/enterprise/gestion_entreprise_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/entreprise/gestion_entreprise_yedie_phone.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20tablet/entreprise/gestion_entreprise_yedie_tablet.dart';


class RedirectionEntrepriseYedie extends StatelessWidget {
  const RedirectionEntrepriseYedie({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: GestionEntrepriseYediePhone(),
          onTablet: GestionEntrepriseYedieTablet(),
          onDesktop: GestionEntrepriseYedieOrdi()),
    ));
  }
}
