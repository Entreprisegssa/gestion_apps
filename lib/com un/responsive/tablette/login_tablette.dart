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

class LoginTablette extends StatefulWidget {
  const LoginTablette({super.key});

  @override
  State<LoginTablette> createState() => _LoginTabletteState();
}

class _LoginTabletteState extends State<LoginTablette>
    with SingleTickerProviderStateMixin {
  bool _isPasswordVisible = false;
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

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
          'Identifiants trouvés en cache (tablette): ${_userStorageService.phoneNumber}@gestion-apps.com');

      // Pré-remplir les champs avec les données sauvegardées
      setState(() {
        _phoneController.text = _userStorageService.phoneNumber!;
        _passwordController.text = _userStorageService.password!;
      });

      // Option: se connecter automatiquement si désiré
      // _handleLogin();
    } else {
      debugPrint('Aucun identifiant stocké en cache (tablette)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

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
        decoration: BoxDecoration(
          image: const DecorationImage(
            image: AssetImage("assets/images/backtablette.png"),
            fit: BoxFit.cover,
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.3),
              Colors.black.withOpacity(0.1),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: AnimatedBuilder(
              animation: _fadeInAnimation,
              builder: (context, child) {
                return SlideTransition(
                  position: _slideAnimation,
                  child: Opacity(
                    opacity: _fadeInAnimation.value,
                    child: Container(
                      width: 500,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 40),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 15,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                          child: Padding(
                            padding: const EdgeInsets.all(30),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Logo et titre
                                Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.vert.withOpacity(0.1),
                                  ),
                                  child: Image.asset(
                                    'assets/images/ilhami.png',
                                    height: 80,
                                    width: 80,
                                  ),
                                ),
                                const SizedBox(height: 20),

                                Text(
                                  'BIENVENUE',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.vert,
                                    letterSpacing: 1.5,
                                  ),
                                ),

                                const SizedBox(height: 5),

                                Text(
                                  'Connectez-vous à votre compte',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),

                                const SizedBox(height: 30),

                                // Formulaire
                                Form(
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
                                              blurRadius: 10,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: TextFormField(
                                          controller: _phoneController,
                                          style: const TextStyle(fontSize: 18),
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
                                              margin: const EdgeInsets.all(8),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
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
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                            fillColor: Colors.grey[50],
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
                                                  width: 2),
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
                                              blurRadius: 10,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: TextFormField(
                                          controller: _passwordController,
                                          obscureText: !_isPasswordVisible,
                                          style: const TextStyle(fontSize: 18),
                                          decoration: InputDecoration(
                                            hintText:
                                                'Entrez votre mot de passe',
                                            hintStyle: TextStyle(
                                                color: Colors.grey[400]),
                                            prefixIcon: Container(
                                              margin: const EdgeInsets.all(8),
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: AppColors.orange,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Icon(
                                                Icons.lock_outline,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _isPasswordVisible
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                        .visibility_off_outlined,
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
                                            fillColor: Colors.grey[50],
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
                                                  width: 2),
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
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 15),

                                // // Option "Se souvenir de moi" et "Mot de passe oublié"
                                // Row(
                                //   children: [
                                //     Checkbox(
                                //       value: true,
                                //       activeColor: AppColors.orange,
                                //       onChanged: (value) {
                                //         // Fonctionnalité à implémenter si nécessaire
                                //       },
                                //     ),
                                //     const Text(
                                //       'Se souvenir de moi',
                                //       style: TextStyle(
                                //         color: Colors.grey,
                                //         fontSize: 14,
                                //       ),
                                //     ),
                                //     const Spacer(),
                                //     TextButton(
                                //       onPressed: () {
                                //         // Fonctionnalité de mot de passe oublié
                                //       },
                                //       child: Text(
                                //         'Mot de passe oublié?',
                                //         style: TextStyle(
                                //           color: AppColors.orange,
                                //           fontWeight: FontWeight.w600,
                                //           fontSize: 14,
                                //         ),
                                //       ),
                                //     ),
                                //   ],
                                // ),

                                const SizedBox(height: 25),

                                // Bouton de connexion
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _handleLogin,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.orange,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 5,
                                      shadowColor:
                                          AppColors.orange.withOpacity(0.5),
                                    ),
                                    child: const Text(
                                      'CONNEXION',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                  ),
                                ),

                                // Message d'erreur
                                if (_errorMessage != null)
                                  Container(
                                    margin: const EdgeInsets.only(top: 20),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.red[50],
                                      borderRadius: BorderRadius.circular(8),
                                      border:
                                          Border.all(color: Colors.red[200]!),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.error_outline,
                                            color: Colors.red[700], size: 20),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: TextStyle(
                                              color: Colors.red[700],
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                const SizedBox(height: 20),

                                // Bas de page avec logo et copyright
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/images/ilhami.png',
                                      height: 24,
                                      width: 24,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'apps GESTION © ${DateTime.now().year}',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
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
          color: Colors.grey[700],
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

        // Ajout: Sauvegarder les identifiants de l'utilisateur après connexion réussie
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
      debugPrint('Erreur de connexion (tablette): $e');
    }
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
