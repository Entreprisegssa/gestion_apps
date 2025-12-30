import 'package:flutter/material.dart';

import 'package:gestion_apps/authentification/auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/redirection_statistiques_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/redirection_statistiques_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/redirection_statistiques_phone.dart';

class RedirectionStatistiques extends StatefulWidget {
  const RedirectionStatistiques({Key? key}) : super(key: key);

  @override
  State<RedirectionStatistiques> createState() =>
      _RedirectionStatistiquesState();
}

class _RedirectionStatistiquesState extends State<RedirectionStatistiques> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  String? _magasinId;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadMagasinId();
  }

  // Récupérer uniquement l'ID du magasin
  Future<void> _loadMagasinId() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final user = _authService.currentUser;

      if (user == null) {
        setState(() {
          _errorMessage = 'Vous devez être connecté pour accéder à cette page';
          _isLoading = false;
        });
        return;
      }

      // Récupérer les données utilisateur depuis Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection(AuthService.COLLECTION_apps_USERS)
          .doc(user.uid)
          .get();

      if (!userDoc.exists) {
        setState(() {
          _errorMessage = 'Données utilisateur non trouvées';
          _isLoading = false;
        });
        return;
      }

      // Convertir les données Firestore en Map
      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

      // Ajouter l'ID de l'utilisateur
      userData['userId'] = user.uid;

      // Utiliser Utils pour vérifier si l'utilisateur est dans un magasin
      final magasinStatus = Utils.checkUserMagasinStatus(userData);

      // Vérifier si l'utilisateur est dans un magasin
      if (!magasinStatus['isInMagasin']) {
        setState(() {
          _errorMessage = 'Vous n\'êtes pas affecté à un magasin';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _magasinId = magasinStatus['magasinId'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage =
            'Erreur lors du chargement des données: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Afficher un écran de chargement
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Afficher un message d'erreur si nécessaire
    if (_errorMessage.isNotEmpty) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[400],
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.red[700],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadMagasinId,
                child: Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    // Afficher l'interface si l'ID du magasin est disponible
    if (_magasinId != null) {
      return MaterialApp(
        home: Scaffold(
          body: Redirection(
            onPhone: RedirectionStatistiquesPhone(magasinId: _magasinId!),
            onTablet: RedirectionStatistiquesTablet(magasinId: _magasinId!),
            onDesktop: RedirectionStatistiquesOrdi(magasinId: _magasinId!),
          ),
        ),
      );
    }

    // Fallback (ne devrait normalement pas être atteint)
    return Scaffold(
      body: Center(
        child: Text('Erreur inattendue lors du chargement des données'),
      ),
    );
  }
}
