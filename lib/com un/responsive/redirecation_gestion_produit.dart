import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion_produits_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion_produits_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion_produits_phone.dart';


class RedirecationGestionProduit extends StatelessWidget {
  const RedirecationGestionProduit({super.key});

 Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
     
      body: Redirection(
          onPhone: GestionProduitsPhone(),
          onTablet: GestionProduitsTablet(),
          onDesktop: GestionProduitsOrdi()),
    ));
  }
}
