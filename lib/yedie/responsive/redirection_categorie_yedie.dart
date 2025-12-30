import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/categorie/gestion_categorie_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/categorie/gestion_categorie_yedie_phone.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20tablet/categorie/gestion_categorie_yedie_tablet.dart';


class RedirectionCategorieYedie extends StatelessWidget {
  const RedirectionCategorieYedie({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Redirection(
          onPhone: GestionCategorieYediePhone(),
          onTablet: GestionCategorieYedieTablet(),
          onDesktop: GestionCategorieYedieOrdi(),
        ),
      ),
    );
  }
}
