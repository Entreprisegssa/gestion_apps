import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/produits/gestion_produit_yedio_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/produits/gestion_produit_yedio_phone.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20tablet/produits/gestion_produit_yedio_tablet.dart';

class RedirectionProduitYedio extends StatelessWidget {
  const RedirectionProduitYedio({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: GestionProduitsYediePhone(),
          onTablet: GestionProduitYedieTablet(),
          onDesktop: GestionProduitYedieOrdi()),
    ));
  }
}
