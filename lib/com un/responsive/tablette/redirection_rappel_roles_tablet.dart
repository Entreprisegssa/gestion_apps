import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/roote.dart';
import 'package:gestion_apps/variable/couleur.dart';

class RedirectionRappelRolesTablet extends StatefulWidget {
  const RedirectionRappelRolesTablet({super.key});

  @override
  State<RedirectionRappelRolesTablet> createState() =>
      _RedirectionRappelRolesTabletState();
}

class _RedirectionRappelRolesTabletState
    extends State<RedirectionRappelRolesTablet>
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
    _loadUserData();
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
    try {
      int attempts = 0;
      int maxAttempts = 5;
      bool success = false;

      while (attempts < maxAttempts && !success && mounted) {
        try {
          if (attempts > 0) {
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
            break;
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
        _showErrorSnackBar(
            "Impossible de charger vos informations après plusieurs tentatives");
      }
    } catch (e) {
      print("Erreur de chargement des données utilisateur: $e");
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar("Erreur: $e");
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
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              AppColors.vert.withOpacity(0.1),
            ],
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              // Panneau de gauche (environ 40% de l'écran)
              Expanded(
                flex: 40,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.gradient,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Logo et nom de l'application
                        AnimatedOpacity(
                          opacity: _showHeader ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.store,
                                size: 32,
                                color: AppColors.blanc,
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                "apps Gestion",
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.blanc,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(flex: 1),

                        // Bienvenue et informations utilisateur
                        AnimatedOpacity(
                          opacity: _showWelcome ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          child: AnimatedPadding(
                            padding: EdgeInsets.only(
                              left: _showWelcome ? 0 : 30,
                            ),
                            duration: const Duration(milliseconds: 800),
                            curve: Curves.easeOutCubic,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "$_greeting,",
                                  style: const TextStyle(
                                    fontSize: 28,
                                    color: AppColors.blanc,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                                Text(
                                  userName,
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.blanc,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Carte d'informations utilisateur
                        AnimatedOpacity(
                          opacity: _showUserInfo ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          child: AnimatedPadding(
                            padding: EdgeInsets.only(
                              left: _showUserInfo ? 0 : 30,
                            ),
                            duration: const Duration(milliseconds: 800),
                            curve: Curves.easeOutCubic,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.blanc.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  // Photo de profil
                                  CircleAvatar(
                                    radius: 40,
                                    backgroundColor:
                                        AppColors.blanc.withOpacity(0.2),
                                    backgroundImage: photoUrl.isNotEmpty
                                        ? NetworkImage(photoUrl)
                                            as ImageProvider
                                        : null,
                                    child: photoUrl.isEmpty
                                        ? Text(
                                            userName.isNotEmpty
                                                ? userName[0].toUpperCase()
                                                : "U",
                                            style: const TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.blanc,
                                            ),
                                          )
                                        : null,
                                  ),

                                  const SizedBox(width: 20),

                                  // Informations
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Rôle utilisateur
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.blanc
                                                .withOpacity(0.2),
                                            borderRadius:
                                                BorderRadius.circular(20),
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
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.store,
                                              color: AppColors.blanc,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              "Magasin: $storeName",
                                              style: const TextStyle(
                                                color: AppColors.blanc,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 8),

                                        // Date de connexion
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.calendar_today,
                                              color: AppColors.blanc,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              "Date: ${_getFormattedDate()}",
                                              style: const TextStyle(
                                                color: AppColors.blanc,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ),
                        ),

                        const Spacer(flex: 2),

                        // Bouton de continuation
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
                            child: Container(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: onContinuePressed,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.blanc,
                                  foregroundColor: AppColors.vert,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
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
                      ],
                    ),
                  ),
                ),
              ),

              // Panneau de droite (environ 60% de l'écran)
              Expanded(
                flex: 60,
                child: Padding(
                  padding: const EdgeInsets.all(30.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Titre de la section
                      AnimatedOpacity(
                        opacity: _showMessage ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Bienvenue sur apps Gestion",
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "Nous sommes ravis de vous accueillir sur notre plateforme. Découvrez ci-dessous vos accès personnalisés.",
                              style: TextStyle(
                                fontSize: 16,
                                color: AppColors.gris,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),

                      // En-tête de la section rôles
                      AnimatedOpacity(
                        opacity: _showRoles ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        child: Row(
                          children: [
                            Icon(
                              Icons.shield,
                              color: AppColors.vert,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              "Vos rôles et permissions",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.vert,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Liste des rôles de l'utilisateur
                      Expanded(
                        child: AnimatedOpacity(
                          opacity: _showRoles ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          child: roleFlags['isAdmin'] == true
                              ? _buildAdminRolePanel()
                              : _buildUserRolesGrid(roleFlags),
                        ),
                      ),

                      // Message de bas de page
                      AnimatedOpacity(
                        opacity: _showMessage ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.vert.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.vert.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: AppColors.vert,
                                size: 24,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  "Cliquez sur 'Continuer' pour accéder à votre tableau de bord personnalisé selon votre rôle et vos permissions.",
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.gris,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget pour le panneau d'administration
  Widget _buildAdminRolePanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.admin_panel_settings,
              color: AppColors.orange,
              size: 60,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Accès Administrateur",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.orange,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Vous disposez d'un accès complet à toutes les fonctionnalités de l'application.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: AppColors.gris,
            ),
          ),
          const SizedBox(height: 30),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 2.5,
              children: [
                _buildAdminFeatureBadge(
                    "Ventes", Icons.shopping_cart, AppColors.vert),
                _buildAdminFeatureBadge(
                    "Inventaire", Icons.inventory_2, AppColors.jaune),
                _buildAdminFeatureBadge(
                    "Transferts", Icons.compare_arrows, AppColors.vert),
                _buildAdminFeatureBadge(
                    "Prix", Icons.price_change, AppColors.orange),
                _buildAdminFeatureBadge(
                    "Ajustements", Icons.edit, AppColors.jaune),
                _buildAdminFeatureBadge(
                    "Produits", Icons.category, AppColors.vert),
                _buildAdminFeatureBadge(
                    "Magasins", Icons.store, AppColors.orange),
                _buildAdminFeatureBadge(
                    "Utilisateurs", Icons.people, AppColors.jaune),
                _buildAdminFeatureBadge(
                    "Statistiques", Icons.bar_chart, AppColors.vert),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Badge pour les fonctionnalités d'admin
  Widget _buildAdminFeatureBadge(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // Grille des rôles utilisateur
  Widget _buildUserRolesGrid(Map<String, bool> roleFlags) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        if (roleFlags['canSell'] == true)
          _buildRoleCard(
            "Ventes",
            "Vous pouvez effectuer et gérer les ventes",
            Icons.shopping_cart,
            AppColors.vert,
          ),
        if (roleFlags['canManageStock'] == true)
          _buildRoleCard(
            "Inventaire",
            "Vous pouvez gérer les stocks et l'inventaire",
            Icons.inventory_2,
            AppColors.jaune,
          ),
        if (roleFlags['canManageTransfers'] == true)
          _buildRoleCard(
            "Transferts",
            "Vous pouvez gérer les transferts entre magasins",
            Icons.compare_arrows,
            AppColors.vert,
          ),
        if (roleFlags['canManagePrices'] == true)
          _buildRoleCard(
            "Prix & Promotions",
            "Vous pouvez gérer les tarifs et les offres",
            Icons.price_change,
            AppColors.orange,
          ),
        if (roleFlags['canManageAdjustments'] == true)
          _buildRoleCard(
            "Ajustements",
            "Vous pouvez effectuer des corrections d'inventaire",
            Icons.edit,
            AppColors.jaune,
          ),
        if (roleFlags['canManageProducts'] == true)
          _buildRoleCard(
            "Produits",
            "Vous pouvez gérer le catalogue de produits",
            Icons.category,
            AppColors.vert,
          ),
        if (roleFlags['canManageStores'] == true)
          _buildRoleCard(
            "Magasins",
            "Vous pouvez gérer les points de vente",
            Icons.store,
            AppColors.orange,
          ),
        if (roleFlags['canManageAccounts'] == true)
          _buildRoleCard(
            "Utilisateurs",
            "Vous pouvez gérer les comptes utilisateurs",
            Icons.people,
            AppColors.jaune,
          ),
      ],
    );
  }

  // Carte de rôle utilisateur
  Widget _buildRoleCard(
      String title, String description, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icône
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),

            const SizedBox(height: 12),

            // Titre
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            const SizedBox(height: 6),

            // Description
            Expanded(
              child: Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.gris,
                ),
              ),
            ),
          ],
        ),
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
