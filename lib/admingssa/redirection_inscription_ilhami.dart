import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/inscription_ilhami_ordi.dart';
import 'package:gestion_apps/admingssa/inscription_ilhami_phone.dart';
import 'package:gestion_apps/admingssa/inscription_ilhami_tablet.dart';


import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/variable/couleur.dart';

class RedirectionInscriptionapps extends StatefulWidget {
  const RedirectionInscriptionapps({super.key});

  @override
  _RedirectionInscriptionappsState createState() =>
      _RedirectionInscriptionappsState();
}

class _RedirectionInscriptionappsState
    extends State<RedirectionInscriptionapps> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.blanc,
        body: Redirection(
          onPhone: InscriptionappsPhone(
            superAdminUid: '',
            superAdminName: '',
          ),
          onTablet: InscriptionappsTablet(
            superAdminUid: '',
            superAdminName: '',
          ),
          onDesktop: InscriptionappsOrdi(
            superAdminUid: '',
            superAdminName: '',
          ),
        ),
      ),
    );
  }
}
