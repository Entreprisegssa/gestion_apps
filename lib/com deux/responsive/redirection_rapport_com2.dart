import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/rapport%20com%202/rapport_com2_ordi.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20phone/rapport_com2_phone.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20tablet/rapport_com2_tablet.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/redirection.dart';

class RedirectionRapportCom2 extends StatefulWidget {
  const RedirectionRapportCom2({super.key});

  @override
  State<RedirectionRapportCom2> createState() => _RedirectionRapportCom2State();
}

class _RedirectionRapportCom2State extends State<RedirectionRapportCom2> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  Map<String, dynamic>? _userData;
  String? _magasinId;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Charger les données utilisateur
  Future<void> _loadUserData() async {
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

      // Ajouter l'ID de l'utilisateur dans les données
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
        _userData = userData;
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
                onPressed: _loadUserData,
                child: Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    // Afficher l'interface si tout est chargé et valide
    if (_userData != null && _magasinId != null) {
      return MaterialApp(
        home: Scaffold(
          body: Redirection(
              onPhone: RapportCom2Phone(
                userData: _userData!,
                entrepotId: _magasinId!,
              ),
              onTablet: RapportCom2Tablet(
                userData: _userData!,
                entrepotId: _magasinId!,
              ),
              onDesktop: RapportCom2Ordi(
                userData: _userData!,
                entrepotId: _magasinId!,
              )),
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
