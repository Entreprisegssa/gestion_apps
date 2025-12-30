import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/redirection_inscription_ilhami.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/admingssa/redirection_inscription_gssa.dart';

import 'package:gestion_apps/admingssa/redirection_permission.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AccueilAdminGssaPhone extends StatelessWidget {
  const AccueilAdminGssaPhone({super.key});

    // Fonction de déconnexion
  Future<void> _deconnecter(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      // Navigation vers l'écran de connexion et suppression de l'historique de navigation
     
        final navigator = GoRouter.of(context);
        navigator.push('/login');

    } catch (e) {
      // Gestion des erreurs
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la déconnexion: $e')),
      );
    }
  }

  // Afficher la boîte de dialogue de confirmation
  Future<void> _afficherDialogueDeconnexion(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Déconnexion'),
          content: const Text('Êtes-vous sûr de vouloir vous déconnecter?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Annuler'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              child: const Text('Déconnexion', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _deconnecter(context);
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.vert,
        title: const Text(
          'Accueil Admin GSSA',
          style: TextStyle(color: AppColors.blanc, fontSize: 16),
        ),
         actions: [
          // Icône de déconnexion
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.blanc),
            tooltip: 'Déconnexion',
            onPressed: () => _afficherDialogueDeconnexion(context),
          ),
        ],
        
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: EdgeInsets.all(20),
            padding: EdgeInsets.all(30),
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 800),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppColors.vert.withOpacity(0.5),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // En-tête
                Text(
                  'Panneau d\'Administration apps',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gris,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // Description
                Text(
                  'Bienvenue sur votre plateforme de gestion centralisée. En tant qu\'administrateur principal, vous avez accès à toutes les fonctionnalités de gestion des comptes utilisateurs et des privilèges système.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                // Image
                Container(
                  height: 130,
                  width: 250,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Padding(
                          padding: EdgeInsets.all(10),
                          child: Image.asset("assets/images/admin.jpg")),
                    ],
                  ),
                ),
                const SizedBox(height: 50),

                // Boutons
                Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildButton(
                      context,
                      'Gérer les SuperAdmin',
                      AppColors.orange,
                      Icons.admin_panel_settings,
                      () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (context) => RedirectionInscriptionGssa(),
                        ));
                      },
                    ),
                     const SizedBox(height: 3),
                    _buildButton(
                      context,
                      'Gérer les Admin apps',
                      AppColors.vert,
                      Icons.people_alt,
                      () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (context) => RedirectionInscriptionapps(),
                        ));
                      },
                    ),
                       const SizedBox(height: 3),
                      _buildButton(
                        context,
                        'PERMISSIONS DE CREATIONS',
                        AppColors.vert,
                        Icons.people_alt,
                        () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) =>
                                RedirectionPermission(),
                          ));
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButton(
    BuildContext context,
    String text,
    Color color,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        elevation: 2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Icon(
            icon,
            color: AppColors.blanc,
            size: 15,
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.blanc),
          ),
        ],
      ),
    );
  }
}
