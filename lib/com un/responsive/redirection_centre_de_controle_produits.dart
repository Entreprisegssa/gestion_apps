import 'package:flutter/material.dart';

import 'package:gestion_apps/authentification/auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/centre_de_controle_produits_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/centre_de_controle_produits_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/centre_de_controle_produits_phone.dart';


class RedirectionCentreDeControleProduits extends StatefulWidget {
  const RedirectionCentreDeControleProduits({Key? key}) : super(key: key);

  @override
  State<RedirectionCentreDeControleProduits> createState() =>
      _RedirectionCentreDeControleProduits();
}

class _RedirectionCentreDeControleProduits
    extends State<RedirectionCentreDeControleProduits> {
  final AuthService _authService = AuthService();
   final ProfilService _profilService =
      ProfilService(); // Ajout du service profil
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

      // NOUVELLE APPROCHE: Utiliser ProfilService pour obtenir les permissions
      final profileResult = await _profilService.getUserProfile(user.uid);

      if (!profileResult['success']) {
        setState(() {
          _errorMessage = 'Données utilisateur non trouvées';
          _isLoading = false;
        });
        return;
      }

      final profileData = profileResult['data'];
      final roleFlags = profileData['roleFlags'];

      // Récupérer aussi les données brutes pour les fonctions Utils
      final userData = profileData['raw'] as Map<String, dynamic>;

      // Log pour débogage
      print("Profile Data: $profileData");
      print("Role Flags: $roleFlags");

      // Vérifier les permissions avec la nouvelle méthode
      final bool isAdmin = roleFlags['isAdmin'] ?? false;
      final bool isGerant = roleFlags['isGerant'] ?? false;
      final bool isControleur = roleFlags['isControleur'] ?? false;

      // Utiliser Utils pour vérifier si l'utilisateur est dans un magasin
      final magasinStatus = Utils.checkUserMagasinStatus(userData);
      print("Magasin Status: $magasinStatus");

      // Vérifier si l'utilisateur est dans un magasin
      if (!magasinStatus['isInMagasin']) {
        setState(() {
          _errorMessage = 'Vous n\'êtes pas affecté à un magasin';
          _isLoading = false;
        });
        return;
      }

      // Vérifier si l'utilisateur a le droit d'accéder au centre de contrôle
      // Utiliser à la fois les permissions du magasinStatus et des roleFlags
      final hasAccess = isAdmin ||
          isGerant ||
          isControleur ||
          magasinStatus['isAdmin'] ||
          magasinStatus['isGerant'] ||
          _checkControleurRole(
              userData); // Vérification spéciale pour contrôleur

      print(
          "Access Check: Admin=$isAdmin, Gerant=$isGerant, Controleur=$isControleur");
      print("Direct Role Check: ${_checkControleurRole(userData)}");

      if (!hasAccess) {
        setState(() {
          _errorMessage =
              'Vous n\'avez pas les droits pour accéder au centre de contrôle des produits';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        // Ajouter l'ID user aux données brutes
        userData['userId'] = user.uid;
        _userData = userData;
        _magasinId = magasinStatus['magasinId'];
        _isLoading = false;
      });
    } catch (e) {
      print("Erreur complète: $e");
      setState(() {
        _errorMessage =
            'Erreur lors du chargement des données: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  // Fonction spéciale pour vérifier le rôle Contrôleur
  bool _checkControleurRole(Map<String, dynamic> userData) {
    if (userData.containsKey('role')) {
      final roles = userData['role'];
      if (roles is List) {
        // Vérifier toutes les variations possibles du rôle contrôleur
        return roles.any((role) {
          if (role is String) {
            final roleLC = role.toLowerCase();
            return roleLC == 'controleur' ||
                roleLC == 'contrôleur' ||
                roleLC == 'contrôle';
          }
          return false;
        });
      }
    }
    return false;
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
            onPhone: CentreDeControleProduitsPhone(
              userData: _userData!,
            ),
            onTablet: CentreDeControleProduitsTablet(
              userData: _userData!,
            ),
            onDesktop: CentreDeControleProduitsOrdi(
              userData: _userData!,
            ),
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
