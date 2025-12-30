import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AccueilAdminPhone extends StatefulWidget {
  
  const AccueilAdminPhone({super.key});

  @override
  State<AccueilAdminPhone> createState() => _AccueilAdminPhoneState();
}

class _AccueilAdminPhoneState extends State<AccueilAdminPhone> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Center(
        child: Text("Accueil Admin Phone"),
      ),
    );
  }
}