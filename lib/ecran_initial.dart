import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/login_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/login_tablette.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/login_phone.dart';
import 'package:gestion_apps/variable/couleur.dart';

class EcranInitial extends StatelessWidget {
  const EcranInitial({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
      backgroundColor: AppColors.blanc,
      body: Redirection(
          onPhone: LoginPhone(),
          onTablet: LoginTablette(),
          onDesktop: LoginOrdi()),
    ));
  }
}
