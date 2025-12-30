import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/produits/gestion_produit_com2_ordi.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20phone/produits/gestion_produit_com2_phone.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20tablet/produits/gestion_produit_com2_tablet.dart';
import 'package:gestion_apps/redirection.dart';


class RedirectionProduitCom2 extends StatefulWidget {
  const RedirectionProduitCom2({super.key});

  @override
  State<RedirectionProduitCom2> createState() => _RedirectionProduitCom2State();
}

class _RedirectionProduitCom2State extends State<RedirectionProduitCom2> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      body: Redirection(
          onPhone: GestionProduitscom2Phone(),
          onTablet: GestionProduitcom2Tablet(),
          onDesktop: GestionProduitCom2Ordi()),
    ));
  }
}
