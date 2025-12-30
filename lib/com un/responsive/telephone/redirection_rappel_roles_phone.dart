import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/roote.dart';
import 'package:gestion_apps/variable/couleur.dart';

class RedirectionRappelRolesPhone extends StatefulWidget {
  const RedirectionRappelRolesPhone({super.key});

  @override
  State<RedirectionRappelRolesPhone> createState() =>
      _RedirectionRappelRolesPhoneState();
}

class _RedirectionRappelRolesPhoneState
    extends State<RedirectionRappelRolesPhone>
    with SingleTickerProviderStateMixin {
  final ProfilService _profilService = ProfilService();
  final AuthService _authService = AuthService();
  Map<dynamic, dynamic>? _userData;
  bool _isLoading = true;
  String _greeting = '';
  late AnimationController _animController;

  // Variables pour les animations
  bool _showHeader = false;
  bool _showWelcome = false;
  bool _showUserInfo = false;
  bool _showMessage = false;
  bool _showRoles = false;
  bool _showButton = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _animController.forward();

    // Charger les données utilisateur
    Future.delayed(Duration(milliseconds: 500), () {
      _loadUserData();
    });
    _setGreeting();

    // Animation séquentielle
    _animateElements();
  }

  // Animation séquentielle des éléments
  void _animateElements() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted) setState(() => _showHeader = true);

    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _showWelcome = true);

    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) setState(() => _showUserInfo = true);

    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _showMessage = true);

    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() => _showRoles = true);

    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _showButton = true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // Définir la salutation en fonction de l'heure
  void _setGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      _greeting = "Bonjour";
    } else if (hour < 18) {
      _greeting = "Bon après-midi";
    } else {
      _greeting = "Bonsoir";
    }
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    int attempts = 0;
    int maxAttempts = 5;
    bool success = false;

    while (attempts < maxAttempts && !success && mounted) {
      try {
        if (attempts > 0) {
          // Attendre entre les tentatives, plus longtemps à chaque fois
          await Future.delayed(Duration(milliseconds: 500 * (attempts + 1)));
          print("Tentative de chargement ${attempts + 1}/$maxAttempts");
        }

        final result = await _profilService.getCurrentUserProfile();

        if (result['success'] == true && result['data'] != null) {
          if (mounted) {
            setState(() {
              _userData = result['data'];
              _isLoading = false;
              success = true;
            });
          }
          break; // Sortir de la boucle si réussi
        } else {
          attempts++;
        }
      } catch (e) {
        print("Erreur lors de la tentative $attempts: $e");
        attempts++;
      }
    }

    if (!success && mounted) {
      setState(() {
        _isLoading = false;
      });
      // Afficher un message d'erreur si toujours pas réussi
      _showErrorSnackBar(
          "Impossible de charger vos informations après plusieurs tentatives");
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  // Fonction pour gérer le clic sur le bouton Continuer
  void onContinuePressed() async {
    final user = _authService.currentUser;
    if (user != null) {
      try {
        // Mettre à jour le statut de première connexion dans Firestore
        await _authService.updateUserFirstLogin(user.uid);

        // Rediriger l'utilisateur vers la page principale
        if (context.mounted) {
          redirectUserByRole(context);
        }
      } catch (e) {
        print("Erreur lors de la mise à jour du statut: $e");
        if (context.mounted) {
          redirectUserByRole(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: AppColors.vert,
              ),
              const SizedBox(height: 20),
              Text(
                "Chargement de vos informations...",
                style: TextStyle(
                  color: AppColors.gris,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_userData == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: AppColors.orange),
              const SizedBox(height: 16),
              const Text(
                "Impossible de charger vos informations",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadUserData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.vert,
                ),
                child: const Text("Réessayer"),
              ),
            ],
          ),
        ),
      );
    }

    // Récupérer les informations de l'utilisateur
    final String userName = _userData!['name'] ?? 'Utilisateur';
    final String userRole = _userData!['role'] ?? 'Utilisateur';
    final String photoUrl = _userData!['photoUrl'] ?? "";
    final String storeName = _userData!['store'] ?? 'Non assigné';

    // S'assurer que roleFlags est un Map<String, bool>
    final Map<String, bool> roleFlags = {};

    if (_userData != null && _userData!['roleFlags'] is Map) {
      // Convertir explicitement le Map
      final rawFlags = _userData!['roleFlags'] as Map;
      rawFlags.forEach((key, value) {
        if (key is String && value is bool) {
          roleFlags[key] = value;
        }
      });
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              AppColors.vert.withOpacity(0.05),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),

                  // En-tête avec logo et date
                  AnimatedOpacity(
                    opacity: _showHeader ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.store,
                              size: 28,
                              color: AppColors.vert,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "apps Gestion",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.vert,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          _getFormattedDate(),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.gris,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Titre de bienvenue
                  AnimatedOpacity(
                    opacity: _showWelcome ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    child: AnimatedPadding(
                      padding: EdgeInsets.only(
                        left: _showWelcome ? 0 : 20,
                      ),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "$_greeting,",
                            style: TextStyle(
                              fontSize: 24,
                              color: AppColors.orange,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                          Text(
                            userName,
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: AppColors.orange,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Bienvenue sur votre application de gestion",
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.gris,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Carte utilisateur
                  AnimatedOpacity(
                    opacity: _showUserInfo ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    child: AnimatedPadding(
                      padding: EdgeInsets.only(
                        top: _showUserInfo ? 0 : 20,
                      ),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: AppColors.gradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.vert.withOpacity(0.3),
                              blurRadius: 10,
                              spreadRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Photo de profil
                            CircleAvatar(
                              radius: 45,
                              backgroundColor: AppColors.blanc.withOpacity(0.2),
                              backgroundImage: photoUrl.isNotEmpty
                                  ? NetworkImage(photoUrl) as ImageProvider
                                  : null,
                              child: photoUrl.isEmpty
                                  ? Text(
                                      userName.isNotEmpty
                                          ? userName[0].toUpperCase()
                                          : "U",
                                      style: const TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.blanc,
                                      ),
                                    )
                                  : null,
                            ),

                            const SizedBox(height: 16),

                            // Nom utilisateur
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.blanc,
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Badge rôle
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.blanc.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                userRole,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.blanc,
                                ),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Magasin
                            Text(
                              "Magasin: $storeName",
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.blanc.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // À propos de l'application
                  AnimatedOpacity(
                    opacity: _showMessage ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.blanc,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: AppColors.jaune.withOpacity(0.5),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: AppColors.jaune,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                "Première connexion",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.jaune,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Nous sommes ravis de vous accueillir sur votre application de gestion. Découvrez toutes les fonctionnalités disponibles selon votre rôle et commencez à utiliser l'application dès maintenant.",
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: AppColors.gris,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Titre de la section des rôles
                  AnimatedOpacity(
                    opacity: _showRoles ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    child: Row(
                      children: [
                        Icon(
                          Icons.shield,
                          color: AppColors.vert,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "Vos rôles et permissions",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.vert,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  // Liste des rôles spécifiques de l'utilisateur
                  AnimatedOpacity(
                    opacity: _showRoles ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    child: Column(
                      children: [
                        if (roleFlags['isAdmin'] == true)
                          _buildRoleItem(
                            "Administrateur",
                            "Accès complet à toutes les fonctionnalités",
                            Icons.admin_panel_settings,
                            AppColors.orange,
                          )
                        else
                          Column(
                            children: [
                              if (roleFlags['canSell'] == true)
                                _buildRoleItem(
                                  "Ventes",
                                  "Vous pouvez effectuer et gérer les ventes",
                                  Icons.shopping_cart,
                                  AppColors.vert,
                                ),
                              if (roleFlags['canManageStock'] == true)
                                _buildRoleItem(
                                  "Inventaire",
                                  "Vous pouvez gérer les stocks et l'inventaire",
                                  Icons.inventory_2,
                                  AppColors.jaune,
                                ),
                              if (roleFlags['canManageTransfers'] == true)
                                _buildRoleItem(
                                  "Transferts",
                                  "Vous pouvez gérer les transferts entre magasins",
                                  Icons.compare_arrows,
                                  AppColors.vert,
                                ),
                              if (roleFlags['canManagePrices'] == true)
                                _buildRoleItem(
                                  "Prix & Promotions",
                                  "Vous pouvez gérer les tarifs et les offres",
                                  Icons.price_change,
                                  AppColors.orange,
                                ),
                              if (roleFlags['canManageAdjustments'] == true)
                                _buildRoleItem(
                                  "Ajustements",
                                  "Vous pouvez effectuer des corrections d'inventaire",
                                  Icons.edit,
                                  AppColors.jaune,
                                ),
                              if (roleFlags['canManageProducts'] == true)
                                _buildRoleItem(
                                  "Produits",
                                  "Vous pouvez gérer le catalogue de produits",
                                  Icons.category,
                                  AppColors.vert,
                                ),
                              if (roleFlags['canManageStores'] == true)
                                _buildRoleItem(
                                  "Magasins",
                                  "Vous pouvez gérer les points de vente",
                                  Icons.store,
                                  AppColors.orange,
                                ),
                              if (roleFlags['canManageAccounts'] == true)
                                _buildRoleItem(
                                  "Utilisateurs",
                                  "Vous pouvez gérer les comptes utilisateurs",
                                  Icons.people,
                                  AppColors.jaune,
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Bouton Continuer
                  AnimatedOpacity(
                    opacity: _showButton ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeInOut,
                    child: AnimatedPadding(
                      padding: EdgeInsets.only(
                        bottom: _showButton ? 0 : 20,
                      ),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      child: Center(
                        child: Container(
                          width: 200, // Largeur fixe pour le bouton
                          margin: const EdgeInsets.only(bottom: 20),
                          child: ElevatedButton(
                            onPressed: onContinuePressed,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.vert,
                              foregroundColor: AppColors.blanc,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "CONTINUER",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.arrow_forward_rounded),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Élément de rôle avec icône et description
  Widget _buildRoleItem(
      String title, String description, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            spreadRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.gris,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Obtenir la date formatée
  String _getFormattedDate() {
    final now = DateTime.now();
    final months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre'
    ];
    return "${now.day} ${months[now.month - 1]} ${now.year}";
  }
}
