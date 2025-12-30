import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/permission_ordi.dart';
import 'package:gestion_apps/admingssa/permission_phone.dart';
import 'package:gestion_apps/admingssa/permission_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';

class RedirectionPermission extends StatelessWidget {
  const RedirectionPermission({super.key});

  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Redirection(
            onPhone: PermissionPhone(),
            onTablet: PermissionTablet(),
            onDesktop: PermissionOrdi()),
      ),
    );
  }
}
