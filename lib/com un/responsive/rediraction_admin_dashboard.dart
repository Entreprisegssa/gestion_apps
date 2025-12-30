import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/admin_dashboard_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/admin_dashboard_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/admin_dashboard_phone.dart';


class RediractionAdminDashboard extends StatelessWidget {
  const RediractionAdminDashboard({super.key});


 Widget build(BuildContext context) {
    return MaterialApp(
        home: Scaffold(
     
      body: Redirection(
          onPhone: AdminDashboardPhone(),
          onTablet: AdminDashboardTablet(),
          onDesktop: AdminDashboardOrdi()),
    ));
  }
}
