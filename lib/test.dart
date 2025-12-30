import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/functions/donnees_locales_user.dart';


class CacheTestPage extends StatelessWidget {
  final UserStorageService _service = UserStorageService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Test des données en cache')),
      body: FutureBuilder(
        future: _service.initialize(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          
          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Utilisateur connecté: ${_service.isLoggedIn ? "Oui" : "Non"}', 
                     style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                Text('Numéro de téléphone: ${_service.phoneNumber ?? "Non défini"}', 
                     style: TextStyle(fontSize: 18)),
                SizedBox(height: 10),
                Text('Email formaté: ${_service.emailForLogin ?? "Non disponible"}', 
                     style: TextStyle(fontSize: 18)),
                SizedBox(height: 10),
                Text('Mot de passe stocké: ${_service.password != null ? "****" : "Non défini"}', 
                     style: TextStyle(fontSize: 18)),
                SizedBox(height: 30),
                ElevatedButton(
                  onPressed: () {
                    _service.verifyStoredData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Vérification détaillée effectuée. Voir les logs.')),
                    );
                  },
                  child: Text('Vérifier dans les logs'),
                ),
                SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    await _service.clearAllData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Toutes les données ont été effacées')),
                    );
                    // Recharger la page
                    if (context.mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => CacheTestPage()),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: Text('Effacer toutes les données'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}