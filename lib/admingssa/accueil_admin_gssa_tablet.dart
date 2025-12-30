import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/redirection_inscription_ilhami.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/admingssa/redirection_inscription_gssa.dart';
import 'package:gestion_apps/admingssa/redirection_permission.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AccueilAdminGssaTablet extends StatelessWidget {
  const AccueilAdminGssaTablet({super.key});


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
          style: TextStyle(color: AppColors.blanc, fontSize: 20),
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
      body: Container(
        margin: EdgeInsets.all(20),
        padding: EdgeInsets.all(30),
        width: 1000,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppColors.gris.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SafeArea(
            child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                  flex: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Column(children: [
                      Text(
                        'PANNEAU D\'ADMINISTRATION apps',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gris,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: Container(
                          height: 200,
                          width: 450,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Padding(
                                  padding: EdgeInsets.all(5),
                                  child:
                                      Image.asset("assets/images/admin.jpg")),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 50),
                    ]),
                  )),
              Container(
                height: 800,
                width: 1,
                decoration: BoxDecoration(
                  color: AppColors.blanc,
                  border: Border(
                    left: BorderSide(
                      color: AppColors.gris,
                      width: 1,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Bienvenue sur votre plateforme de gestion centralisée. En tant qu\'administrateur principal, vous avez accès à toutes les fonctionnalités de gestion des comptes utilisateurs et des privilèges système.',
                      style: TextStyle(
                        fontSize: 20,
                        color: Colors.grey[600],
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 40),
                  // Boutons
                  Column(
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
                      const SizedBox(height: 40),
                      _buildButton(
                        context,
                        'Gérer les Admin apps',
                        AppColors.orange,
                        Icons.people_alt,
                        () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (context) =>
                                RedirectionInscriptionapps(),
                          ));
                        },
                      ),
                         const SizedBox(height: 40),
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
                ]),
              ),
            ],
          ),
        )),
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
        mainAxisSize: MainAxisSize.min,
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
