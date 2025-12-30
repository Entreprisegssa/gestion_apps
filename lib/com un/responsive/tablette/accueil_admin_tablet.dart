import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AccueilAdminTablet extends StatefulWidget {
  
  const AccueilAdminTablet({super.key});

  @override
  State<AccueilAdminTablet> createState() => _AccueilAdminTabletState();
}

class _AccueilAdminTabletState extends State<AccueilAdminTablet> {
 @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Center(
        child: Text("Accueil Admin Tablette"),
      ),
    );
  }
}