import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/inscription_gssa_ordi.dart';
import 'package:gestion_apps/admingssa/inscription_gssa_phone.dart';
import 'package:gestion_apps/admingssa/inscription_gssa_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';

import 'package:gestion_apps/variable/couleur.dart';

class RedirectionInscriptionGssa extends StatelessWidget {
  const RedirectionInscriptionGssa({super.key});

   Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: AppColors.blanc,
        body: Redirection(
          onPhone: InscriptionGssaPhone(),
          onTablet: InscriptionGssaTablet(),
          onDesktop: InscriptionGssaOrdi()
        ),
      ),
    );
  }
}
