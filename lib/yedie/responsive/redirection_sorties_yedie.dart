import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/sorties_yedie_ordi.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20phone/sorties_yedie_phone.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20tablet/sorties_yedie_tablet.dart';


class RedirectionSortiesYedie extends StatefulWidget {
  const RedirectionSortiesYedie({Key? key}) : super(key: key);

  @override
  State<RedirectionSortiesYedie> createState() => _RedirectionSortiesYedieState();
}

class _RedirectionSortiesYedieState extends State<RedirectionSortiesYedie> {
  final AuthService _authService = AuthService();
  final ProfilService _profilService = ProfilService();
  bool _isLoading = true;
  Map<String, dynamic>? _userData;
  String? _magasinId;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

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

      // Utiliser ProfilService pour récupérer le profil complet avec les roleFlags
      var profilResult = await _profilService.getCurrentUserProfile();

      if (!profilResult['success'] || profilResult['data'] == null) {
        setState(() {
          _errorMessage = profilResult['message'] ?? 'Erreur lors de la récupération du profil';
          _isLoading = false;
        });
        return;
      }

      Map<String, dynamic> userData = Map<String, dynamic>.from(profilResult['data']);
      
      // Ajouter l'ID de l'utilisateur dans les données
      userData['userId'] = user.uid;

      // Vérifier si l'utilisateur a accès aux fonctionnalités Yedie
      final roleFlags = userData['roleFlags'] as Map<String, dynamic>?;
      
      if (roleFlags == null || roleFlags['isRolesYedie'] != true) {
        setState(() {
          _errorMessage = 'Vous n\'avez pas accès aux fonctionnalités Yedie';
          _isLoading = false;
        });
        return;
      }

      // Vérifier les permissions spécifiques pour créer des sorties Yedie
      bool canRealizeExits = roleFlags['canRealizeProductExits'] == true;
      bool canManageEntries = roleFlags['canManageProductEntries'] == true;
      bool isGerantYedie = roleFlags['isGerantMagasinRolesYedie'] == true;
      bool isAdmin = roleFlags['isAdmin'] == true;

      if (!canRealizeExits && !canManageEntries && !isGerantYedie && !isAdmin) {
        setState(() {
          _errorMessage = 'Vous n\'avez pas les permissions pour créer des sorties de produits';
          _isLoading = false;
        });
        return;
      }

      // Utiliser Utils pour vérifier si l'utilisateur est dans un magasin
      final rawUserData = userData['raw'] as Map<String, dynamic>;
      final magasinStatus = Utils.checkUserMagasinStatus(rawUserData);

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
        _errorMessage = 'Erreur lors du chargement des données: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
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
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (_userData != null && _magasinId != null) {
      return MaterialApp(
        home: Scaffold(
          body: Redirection(
            onPhone: SortiesYediePhone(
              userData: _userData!,
              magasinId: _magasinId!,
            ),
            onTablet: SortiesYedieTablet(
              userData: _userData!,
              magasinId: _magasinId!,
            ),
            onDesktop: SortiesYedieOrdi(
              userData: _userData!,
              magasinId: _magasinId!,
            ),
          ),
        ),
      );
    }

    return const Scaffold(
      body: Center(
          child: Text('Erreur inattendue lors du chargement des données')),
    );
  }
}