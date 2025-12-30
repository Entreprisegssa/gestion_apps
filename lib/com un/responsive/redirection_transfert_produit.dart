import 'package:flutter/material.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/transfert_produit_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20transfert%20tablette/transfert_produit_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20transfert%20phone/transfert_produit_phone.dart';

class RedirectionTransfertProduit extends StatefulWidget {
  const RedirectionTransfertProduit({Key? key}) : super(key: key);

  @override
  State<RedirectionTransfertProduit> createState() => _RedirectionTransfertProduitState();
}

class _RedirectionTransfertProduitState extends State<RedirectionTransfertProduit> {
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

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      userData['userId'] = user.uid;

      final magasinStatus = Utils.checkUserMagasinStatus(userData);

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
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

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

    if (_userData != null && _magasinId != null) {
      return MaterialApp(
        home: Scaffold(
          body: Redirection(
            onPhone: TransfertProduitPhone(
              userData: _userData!,
              magasinId: _magasinId!,
            ),
            onTablet: TransfertProduitTablet(
              userData: _userData!,
              magasinId: _magasinId!,
            ),
            onDesktop: TransfertProduitOrdi(
              userData: _userData!,
              magasinId: _magasinId!,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: Text('Erreur inattendue lors du chargement des données'),
      ),
    );
  }
}