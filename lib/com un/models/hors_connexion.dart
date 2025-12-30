import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class ConnectivityScreen extends StatefulWidget {
  final Widget child; // Le widget à afficher quand la connexion est disponible

  const ConnectivityScreen({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  State<ConnectivityScreen> createState() => _ConnectivityScreenState();
}

class _ConnectivityScreenState extends State<ConnectivityScreen>
    with SingleTickerProviderStateMixin {
  late StreamSubscription<List<ConnectivityResult>> _subscription;
  bool _isConnected = true;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // Vérifier l'état de la connexion au démarrage
    _checkConnectivity();

    // S'abonner aux changements d'état de connectivité
    _subscription = Connectivity().onConnectivityChanged.listen((results) {
      // Utiliser le premier résultat de la liste
      if (results.isNotEmpty) {
        _updateConnectionStatus(results.first);
      }
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    _animationController.dispose();
    super.dispose();
  }

  // Vérifier l'état initial de la connectivité
  Future<void> _checkConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    if (results is List<ConnectivityResult> && results.isNotEmpty) {
      _updateConnectionStatus(results.first);
    } else if (results is ConnectivityResult) {
      // Pour compatibilité avec les anciennes versions
      _updateConnectionStatus(results as ConnectivityResult);
    }
  }

  // Mettre à jour l'état de connexion
  void _updateConnectionStatus(ConnectivityResult result) {
    final bool wasConnected = _isConnected;
    final bool isConnected = result != ConnectivityResult.none;

    if (wasConnected != isConnected) {
      setState(() {
        _isConnected = isConnected;

        if (_isConnected) {
          _animationController.forward();
        } else {
          _animationController.reset();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: _isConnected ? widget.child : _buildNoConnectionScreen(),
    );
  }

  Widget _buildNoConnectionScreen() {
    return Scaffold(
      body: Container(
        color: Colors.white,
        width: double.infinity,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Logo apps
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF3EC25C), // vert
                          Color(0xFFFF6600), // orange
                          Color(0xFFF3CA00), // jaune
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        "apps",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Animation Lottie
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: Lottie.asset(
                      'assets/animations/no_connection.json',
                      fit: BoxFit.contain,
                      repeat: true,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Message d'erreur
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32.0),
                    child: Text(
                      "Pas de connexion Internet",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFF6600), // orange
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32.0),
                    child: Text(
                      "Nous ne pouvons pas charger les données. Veuillez vérifier votre connexion internet et réessayer.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Color.fromARGB(255, 117, 116, 116), // gris
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Bouton pour rafraîchir
                  ElevatedButton.icon(
                    onPressed: _checkConnectivity,
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    label: const Text(
                      "Réessayer",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3EC25C), // vert
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
