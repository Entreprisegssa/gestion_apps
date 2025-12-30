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

class LoginOrdi extends StatefulWidget {
  const LoginOrdi({super.key});

  @override
  State<LoginOrdi> createState() => _LoginOrdiState();
}

class _LoginOrdiState extends State<LoginOrdi>
    with SingleTickerProviderStateMixin {
  bool _isPasswordVisible = false;
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // Animation controller
  late AnimationController _animationController;
  late Animation<double> _fadeInAnimation;

  // Services
  final AuthService _authService = AuthService();
  final UserStorageService _userStorageService = UserStorageService();
  bool _isLoading = false;
  String? _errorMessage;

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

    _animationController.forward();
    _checkStoredCredentials();
  }

  // Vérifier si des identifiants sont déjà stockés
  Future<void> _checkStoredCredentials() async {
    await _userStorageService.initialize();

    if (_userStorageService.isLoggedIn &&
        _userStorageService.phoneNumber != null &&
        _userStorageService.password != null) {
      debugPrint(
          'Identifiants trouvés en cache (ordi): ${_userStorageService.phoneNumber}@gestion-apps.com');

      setState(() {
        _phoneController.text = _userStorageService.phoneNumber!;
        _passwordController.text = _userStorageService.password!;
      });
    } else {
      debugPrint('Aucun identifiant stocké en cache (ordi)');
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
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Colors.green[50]!,
              Colors.green[100]!.withOpacity(0.3),
            ],
          ),
        ),
        child: Row(
          children: [
            // ==================== BLOC GAUCHE ====================
            // Image et présentation de la plateforme
            _buildLeftSection(),

            // ==================== BLOC DROITE ====================
            // Formulaire de connexion
            _buildRightSection(),
          ],
        ),
      ),
    );
  }

  // ==================== BLOC GAUCHE : IMAGE PURE ====================
  Widget _buildLeftSection() {
    return Expanded(
      flex: 1, // 50% de l'écran
      child: AnimatedBuilder(
        animation: _fadeInAnimation,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeInAnimation.value,
            child: Container(
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                image: const DecorationImage(
                  image: AssetImage("assets/images/ILH.jpeg"),
                  fit: BoxFit.cover,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ==================== BLOC DROITE : FORMULAIRE ====================
  Widget _buildRightSection() {
    return Expanded(
      flex: 1, // 50% de l'écran
      child: AnimatedBuilder(
        animation: _fadeInAnimation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(30 * (1 - _fadeInAnimation.value), 0),
            child: Opacity(
              opacity: _fadeInAnimation.value,
              child: Container(
                color: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 60, vertical: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Logo uniquement
                    Center(
                      child: Image.asset(
                        'assets/images/ilhami.png',
                        height: 100,
                        width: 100,
                      ),
                    ),
                    const SizedBox(height: 60),

                    // Formulaire dans un conteneur stylé
                    Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                        border: Border.all(
                          color: Colors.grey[200]!,
                          width: 1,
                        ),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // En-tête du formulaire
                            Text(
                              'CONNEXION',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: AppColors.vert,
                                letterSpacing: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 40),

                            // Champ téléphone
                            _buildPhoneField(),
                            const SizedBox(height: 20),

                            // Champ mot de passe
                            _buildPasswordField(),
                            const SizedBox(height: 30),

                            // Bouton de connexion
                            _buildLoginButton(),

                            // Message d'erreur
                            if (_errorMessage != null) _buildErrorMessage(),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Pied de page simplifié
                    Text(
                      '© ${DateTime.now().year} Tous droits réservés',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ==================== INFORMATIONS DE LA PLATEFORME ====================
  Widget _buildPlatformInfo() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.vert.withOpacity(0.1),
            AppColors.orange.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.orange.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Logo
          Image.asset(
            'assets/images/ilhami.png',
            height: 80,
            width: 80,
          ),
          const SizedBox(height: 20),

          // Titre principal
          const Text(
            "BIENVENUE SUR LA PLATEFORME",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),

          // Sous-titre
          Text(
            "apps GESTION",
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.orange,
              letterSpacing: 2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 15),

          // Description
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Text(
              "Solution complète pour la gestion de votre entreprise",
              style: TextStyle(
                fontSize: 16,
                color: Colors.green,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Numéro de téléphone',
          style: TextStyle(
            color: Colors.grey[700],
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: _phoneController,
            style: const TextStyle(fontSize: 18),
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: InputDecoration(
              hintText: 'Entrez votre numéro',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: Container(
                margin: const EdgeInsets.all(10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(10),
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
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.vert, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Veuillez saisir votre numéro de téléphone';
              }
              if (value.length < 10) {
                return 'Le numéro doit contenir 10 chiffres';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mot de passe',
          style: TextStyle(
            color: Colors.grey[700],
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: _passwordController,
            obscureText: !_isPasswordVisible,
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(
              hintText: 'Entrez votre mot de passe',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: Container(
                margin: const EdgeInsets.all(10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lock_outline,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _isPasswordVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey[600],
                  size: 22,
                ),
                onPressed: () {
                  setState(() {
                    _isPasswordVisible = !_isPasswordVisible;
                  });
                },
              ),
              fillColor: Colors.grey[50],
              filled: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.vert, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Veuillez saisir votre mot de passe';
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    return ElevatedButton(
      onPressed: _handleLogin,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.vert,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 8,
        shadowColor: AppColors.vert.withOpacity(0.4),
      ),
      child: const Text(
        'CONNEXION',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red[700], size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: Colors.red[700],
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== LOGIQUE MÉTIER ====================

  Future<void> _handleLogin() async {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _authService.signInWithPhone(
        phone: _phoneController.text,
        password: _passwordController.text,
      );

      if (result['userType'] != null) {
        final userType = result['userType'];
        final uid = _authService.getCurrentUserId();

        await _userStorageService.saveUserLogin(
          phoneNumber: _phoneController.text,
          password: _passwordController.text,
        );

        print('Vérification des données après sauvegarde...');
        await _userStorageService.verifyStoredData();

        if (userType == AuthService.COLLECTION_apps_USERS && uid != null) {
          await Future.delayed(Duration(milliseconds: 700));

          bool isFirstTimeLogin = await _authService.isFirstLogin(uid);

          if (isFirstTimeLogin && mounted) {
            debugPrint(
                "Première connexion détectée, redirection vers l'écran de rappel des rôles");
            GoRouter.of(context).go('/rappel_roles');
            return;
          }
        }

        if (mounted) {
          redirectUserByRole(context);
        }
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Compte non associé à un profil valide';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Identifiants incorrects. Veuillez vérifier votre numéro et mot de passe.';
      });
      debugPrint('Erreur de connexion (ordi): $e');
    }
  }

  void _handleLoadingComplete() {
    if (!mounted) return;

    if (_errorMessage != null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    redirectUserByRole(context);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}
