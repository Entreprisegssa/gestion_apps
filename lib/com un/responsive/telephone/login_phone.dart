import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/authentification/chargement.dart';
import 'package:gestion_apps/com%20un/functions/donnees_locales_user.dart';
import 'package:gestion_apps/roote.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui';

class LoginPhone extends StatefulWidget {
  const LoginPhone({Key? key}) : super(key: key);

  @override
  State<LoginPhone> createState() => _LoginPhoneState();
}

class _LoginPhoneState extends State<LoginPhone>
    with SingleTickerProviderStateMixin {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isPasswordVisible = false;

  // Animation controller
  late AnimationController _animationController;
  late Animation<double> _fadeInAnimation;
  late Animation<Offset> _slideAnimation;

  // Services
  final AuthService _authService = AuthService();
  final UserStorageService _userStorageService = UserStorageService();
  bool _isLoading = false;
  String? _errorMessage;

  // Variables pour gérer le délai minimum de chargement
  DateTime? _startLoadingTime;
  Map<String, dynamic>? _authResult;
  String? _authError;

  @override
  void initState() {
    super.initState();

    // Configuration des animations
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeInAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward();

    // Vérification des identifiants stockés
    _checkStoredCredentials();
  }

  // Vérifier si des identifiants sont déjà stockés
  Future<void> _checkStoredCredentials() async {
    await _userStorageService.initialize();

    // Si l'utilisateur est déjà connecté avec des identifiants valides
    if (_userStorageService.isLoggedIn &&
        _userStorageService.phoneNumber != null &&
        _userStorageService.password != null) {
      debugPrint(
          'Identifiants trouvés en cache: ${_userStorageService.phoneNumber}@gestion-apps.com');

      // Pré-remplir les champs avec les données sauvegardées
      setState(() {
        _phoneController.text = _userStorageService.phoneNumber!;
        _passwordController.text = _userStorageService.password!;
      });
    } else {
      debugPrint('Aucun identifiant stocké en cache');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return ChargementLogo(
        imagePath: 'assets/images/ilhami.png',
        message: 'Connexion en cours...',
        dureeMinimale: const Duration(seconds: 1),
        onComplete: () {
          _handleLoadingComplete();
        },
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage("assets/images/back.png"),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _fadeInAnimation,
            builder: (context, child) {
              return SlideTransition(
                position: _slideAnimation,
                child: Opacity(
                  opacity: _fadeInAnimation.value,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Logo et en-tête
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/images/ilhami.png',
                                height: 80,
                                width: 80,
                              ),
                            ),
                          ),
                          const SizedBox(height: 25),

                          Text(
                            'BIENVENUE',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppColors.vert,
                              letterSpacing: 1.2,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.1),
                                  offset: const Offset(1, 1),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 5),

                          Text(
                            'Connectez-vous à votre compte',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[800],
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 40),

                          // Formulaire
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withOpacity(0.9),
                                  Colors.white.withOpacity(0.75),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                              border: Border.all(
                                color: Colors.white.withOpacity(0.5),
                                width: 1.5,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Champ de numéro de téléphone
                                      labelField('Numéro de téléphone'),
                                      const SizedBox(height: 8),
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.05),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: TextFormField(
                                          controller: _phoneController,
                                          style: const TextStyle(fontSize: 16),
                                          keyboardType: TextInputType.phone,
                                          inputFormatters: [
                                            FilteringTextInputFormatter
                                                .digitsOnly,
                                            LengthLimitingTextInputFormatter(
                                                10),
                                          ],
                                          decoration: InputDecoration(
                                            hintText: 'Entrez votre numéro',
                                            hintStyle: TextStyle(
                                                color: Colors.grey[400]),
                                            prefixIcon: Container(
                                              margin: const EdgeInsets.all(4),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 5),
                                              decoration: BoxDecoration(
                                                color: AppColors.orange,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                '+225',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            fillColor: Colors.white,
                                            filled: true,
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                  color: Colors.grey[200]!),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                  color: AppColors.orange,
                                                  width: 1.5),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                    vertical: 15),
                                          ),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Veuillez saisir votre numéro de téléphone';
                                            }
                                            if (value.length < 10) {
                                              return 'Le numéro doit contenir 10 chiffres';
                                            }
                                            return null;
                                          },
                                        ),
                                      ),

                                      const SizedBox(height: 20),

                                      // Champ de mot de passe
                                      labelField('Mot de passe'),
                                      const SizedBox(height: 8),
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.05),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: TextFormField(
                                          controller: _passwordController,
                                          obscureText: !_isPasswordVisible,
                                          style: const TextStyle(fontSize: 16),
                                          decoration: InputDecoration(
                                            hintText:
                                                'Entrez votre mot de passe',
                                            hintStyle: TextStyle(
                                                color: Colors.grey[400]),
                                            prefixIcon: Container(
                                              margin: const EdgeInsets.all(4),
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: AppColors.orange,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Icon(
                                                Icons.lock_outline,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _isPasswordVisible
                                                    ? Icons.visibility
                                                    : Icons.visibility_off,
                                                color: Colors.grey[600],
                                                size: 20,
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  _isPasswordVisible =
                                                      !_isPasswordVisible;
                                                });
                                              },
                                            ),
                                            fillColor: Colors.white,
                                            filled: true,
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                  color: Colors.grey[200]!),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              borderSide: BorderSide(
                                                  color: AppColors.orange,
                                                  width: 1.5),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                    vertical: 15),
                                          ),
                                          validator: (value) {
                                            if (value == null ||
                                                value.isEmpty) {
                                              return 'Veuillez saisir votre mot de passe';
                                            }
                                            return null;
                                          },
                                        ),
                                      ),

                                      const SizedBox(height: 30),

                                      // Bouton de connexion
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton(
                                          onPressed: _handleLogin,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.orange,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 15),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            elevation: 5,
                                            shadowColor: AppColors.orange
                                                .withOpacity(0.4),
                                          ),
                                          child: const Text(
                                            'CONNEXION',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1,
                                            ),
                                          ),
                                        ),
                                      ),

                                      // Message d'erreur
                                      if (_errorMessage != null)
                                        Container(
                                          margin:
                                              const EdgeInsets.only(top: 20),
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: Colors.red[50],
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.red[200]!),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.error_outline,
                                                  color: Colors.red[700],
                                                  size: 18),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  _errorMessage!,
                                                  style: TextStyle(
                                                    color: Colors.red[700],
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 30),

                          // Bas de page avec logo et copyright
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/images/ilhami.png',
                                height: 20,
                                width: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'apps GESTION © ${DateTime.now().year}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withOpacity(0.5),
                                      offset: const Offset(1, 1),
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget labelField(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 5, bottom: 5),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.grey[800],
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }

  Future<void> _handleLogin() async {
    // Validation du formulaire
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _startLoadingTime = DateTime.now();
    });

    try {
      // Tenter la connexion
      final result = await _authService.signInWithPhone(
        phone: _phoneController.text,
        password: _passwordController.text,
      );

      // Vérifier le type d'utilisateur et rediriger
      if (result['userType'] != null) {
        final userType = result['userType'];
        final uid = _authService.getCurrentUserId();

        // Sauvegarder les identifiants de l'utilisateur après connexion réussie
        await _userStorageService.saveUserLogin(
          phoneNumber: _phoneController.text,
          password: _passwordController.text,
        );

        // Vérification immédiate des données stockées
        print('Vérification des données après sauvegarde...');
        await _userStorageService.verifyStoredData();

        if (userType == AuthService.COLLECTION_apps_USERS && uid != null) {
          // Attendre un peu pour s'assurer que les données Firebase sont disponibles
          await Future.delayed(Duration(milliseconds: 700));

          // Vérifier si c'est la première connexion
          bool isFirstTimeLogin = await _authService.isFirstLogin(uid);

          if (isFirstTimeLogin && mounted) {
            debugPrint(
                "Première connexion détectée, redirection vers l'écran de rappel des rôles");
            GoRouter.of(context).go('/rappel_roles');
            return;
          }
        }

        // Pour les autres cas
        if (mounted) {
          redirectUserByRole(context);
        }
      } else {
        // Utilisateur non trouvé dans les collections
        setState(() {
          _isLoading = false;
          _errorMessage = 'Compte non associé à un profil valide';
        });
      }
    } catch (e) {
      // Gérer les erreurs d'authentification
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Identifiants incorrects. Veuillez vérifier votre numéro et mot de passe.';
      });
      debugPrint('Erreur de connexion: $e');
    }
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _handleLoadingComplete() {
    if (!mounted) return;

    if (_authError != null) {
      // Gérer les erreurs d'authentification
      setState(() {
        _isLoading = false;
        _errorMessage = _authError;
      });
      return;
    }

    if (_authResult != null) {
      // Utiliser la fonction centralisée pour rediriger selon le rôle
      redirectUserByRole(context);
    } else {
      // Si l'authentification est toujours en cours, ne rien faire
      // L'écran de chargement continuera à s'afficher
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}
