import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20deux/menu_com2/Entrepot_export_switcher.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/menu%20com1/magasin_switcher.dart';
import 'package:gestion_apps/environnment_switcher.dart';
import 'package:gestion_apps/variable/couleur.dart';

class MenuOrdiTabletCommodie2 extends StatefulWidget {
  final Widget child;
  final String title;
  final AuthService authService;

  const MenuOrdiTabletCommodie2({
    Key? key,
    required this.child,
    required this.title,
    required this.authService,
  }) : super(key: key);

  @override
  State<MenuOrdiTabletCommodie2> createState() =>
      _MenuOrdiTabletCommodie2State();
}

class _MenuOrdiTabletCommodie2State extends State<MenuOrdiTabletCommodie2> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _showNotifications = false;
  String? _currentSelectedRoute;

  // Service de profil
  final ProfilService _profilService = ProfilService();

  // Variables pour stocker les informations de l'utilisateur
  String _userName = "Chargement...";
  String _userRole = "...";
  String _userPhone = "...";
  String _userInitial = "...";
  int _notificationCount = 0;
  bool _isLoading = true;

  // Variable pour stocker les permissions de l'utilisateur
  Map<String, bool> _userPermissions = {};

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _currentSelectedRoute = ModalRoute.of(context)?.settings.name ??
              GoRouter.of(context).routeInformationProvider?.value?.location ??
              '';
        });
      }
    });

    _loadUserProfile();
  }

  // Méthode appelée lors du changement d'environnement
  void _handleEnvironmentChanged() {
    if (mounted) {
      // Optionnel : recharger le profil ou effectuer d'autres actions
      _loadUserProfile();
    }
  }

// Méthode pour vérifier si l'utilisateur est admin
  bool _hasPermission(String permission) {
    if (_userPermissions['isAdmin'] == true) {
      return true;
    }
    return _userPermissions[permission] == true;
  }

  // Méthode pour charger les informations du profil utilisateur
  Future<void> _loadUserProfile() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Récupérer le profil de l'utilisateur actuel
      final result = await _profilService.getCurrentUserProfile();

      if (!mounted) return;

      if (result['success']) {
        final profileData = result['data'];

        setState(() {
          _userName = profileData['name'] ?? "Utilisateur";
          _userRole = profileData['role'] ?? "Rôle non défini";
          _userPhone = profileData['phone'] ?? "Téléphone non défini";

          // Stocker les flags de permissions
          _userPermissions =
              Map<String, bool>.from(profileData['roleFlags'] ?? {});

          // Obtenir l'initiale du nom pour l'avatar
          if (_userName.isNotEmpty) {
            _userInitial = _userName[0].toUpperCase();
          } else {
            _userInitial = "U";
          }

          _notificationCount = 5;
          _isLoading = false;
        });
      } else {
        setState(() {
          _userName = "Utilisateur";
          _userRole = "Rôle non défini";
          _userPhone = "Téléphone non défini";
          _userInitial = "U";
          _isLoading = false;
          _userPermissions = {};
        });
        print('Erreur de chargement du profil: ${result['message']}');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _userName = "Utilisateur";
        _userRole = "Rôle non défini";
        _userPhone = "Téléphone non défini";
        _userInitial = "U";
        _isLoading = false;
        _userPermissions = {};
      });
      print('Exception lors du chargement du profil: $e');
    }
  }

  // Méthode appelée lorsque l'utilisateur change de magasin
  void _handleMagasinChanged() {
    if (mounted) {
      _loadUserProfile();
    }
  } // Méthodes pour les éléments du menu

  List<Widget> _buildMenuItems(BuildContext context) {
    final List<Widget> items = [];

    // Fonction d'aide pour ajouter des en-têtes de section
    void addSectionHeader(String title) {
      items.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.vert,
              letterSpacing: 1.2,
            ),
          ),
        ),
      );
    }

    // Section RAPPORTS
    addSectionHeader("RAPPORTS");

    // Rapports produits
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.assessment,
        title: 'Rapports produits',
        route: '/rapport_commodities2',
      ),
    );

    // Section GESTION STOCK
    addSectionHeader("GESTION STOCK");

    // Entrées en stock
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.input,
        title: 'Entrées en stock',
        route: '/entrees_commodities2',
      ),
    );

    // Sorties de stock
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.output,
        title: 'Sorties de stock',
        route: '/sorties_commodities2',
      ),
    );

    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.ads_click_sharp,
        title: 'Gestion des sorties',
        route: '/gestion_sorties_commodities2',
      ),
    );

    // Section PRODUITS & CATEGORIES
    addSectionHeader("PRODUITS & CATEGORIES");

    // Gestion produits
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.inventory,
        title: 'Gestion produits',
        route: '/produits_commodities2',
      ),
    );

    // Catégories produits
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.category,
        title: 'Catégories produits',
        route: '/categories_commodities2',
      ),
    );

    // Section COMPTE
    addSectionHeader("COMPTE");

    // Mon Profil
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.person,
        title: 'Mon profil',
        route: '/profil_commodities2',
      ),
    );

    // Informations Entreprise
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.business_center,
        title: 'Entreprise',
        route: '/infos_apps_commodities2',
      ),
    );

    // Paramètres
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.settings,
        title: 'Paramètres',
        route: '/parametre_commodities2',
      ),
    );

    // Déconnexion avec nouvelle logique
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.logout,
        title: 'Déconnexion',
        onTap: () async {
          Navigator.pop(context); // Fermer le drawer
          await widget.authService.signOut();
          context.go('/login');
        },
        isSpecial: true,
      ),
    );

    return items;
  }

  // Méthode pour construire un élément de menu
  Widget _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? route,
    VoidCallback? onTap,
    bool isSpecial = false,
  }) {
    final isSelected = route != null && _currentSelectedRoute == route;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color:
            isSelected ? AppColors.vert.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: AppColors.vert.withOpacity(0.3), width: 1)
            : null,
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.vert
                : (isSpecial
                    ? Colors.red.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: isSelected
                ? Colors.white
                : (isSpecial ? Colors.red : Colors.grey[700]),
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected
                ? AppColors.vert
                : (isSpecial ? Colors.red : Colors.grey[800]),
            fontSize: 15,
          ),
        ),
        trailing: isSelected
            ? Icon(
                Icons.chevron_right,
                color: AppColors.vert,
                size: 20,
              )
            : null,
        onTap: onTap ??
            (route != null
                ? () {
                    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
                      Navigator.pop(context);
                    }

                    if (_showNotifications) {
                      _closeNotifications();
                    }

                    setState(() {
                      _currentSelectedRoute = route;
                    });

                    try {
                      context.go(route);
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.info_outline,
                                  color: Colors.white),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                    'Navigation vers "$title" en cours de développement'),
                              ),
                            ],
                          ),
                          backgroundColor: AppColors.vert,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      );
                    }
                  }
                : null),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        minLeadingWidth: 0,
        horizontalTitleGap: 12,
        dense: true,
        visualDensity: const VisualDensity(horizontal: 0, vertical: -0.5),
      ),
    );
  }

  // Méthode pour afficher/masquer le panneau de notifications
  void _toggleNotifications() {
    if (mounted) {
      setState(() {
        _showNotifications = !_showNotifications;
      });
    }
  }

  // Méthode pour fermer le panneau de notifications
  void _closeNotifications() {
    if (mounted) {
      setState(() {
        _showNotifications = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.menu, color: AppColors.vert),
          onPressed: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
        title: Row(
          children: [
            Icon(
              Icons.store,
              color: AppColors.vert,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              "apps Gestion Stock",
              style: TextStyle(
                color: AppColors.vert,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 4,
        shadowColor: Colors.grey.withOpacity(0.3),
        actions: [
          // Sélecteur de magasin pour les administrateurs et contrôleurs
          if (_hasPermission('isAdmin'))
            Container(
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: EntrepotExportSwitcher(
                  onEntrepotExportChanged: _handleMagasinChanged,
                ),
              ),
            ),

          // Icône de notification
          Stack(
            children: [
              IconButton(
                icon:
                    Icon(Icons.notifications_outlined, color: AppColors.orange),
                onPressed: _toggleNotifications,
                tooltip: 'Notifications',
              ),
              if (_notificationCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '$_notificationCount',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),

          // Avatar de l'utilisateur
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: GestureDetector(
              onTap: () => _showProfileMenu(context),
              child: _isLoading
                  ? CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
                      strokeWidth: 2.0,
                    )
                  : Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.vert.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        backgroundColor: AppColors.vert,
                        child: Text(
                          _userInitial,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        elevation: 8,
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.vert,
                    AppColors.vert.withOpacity(0.8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.vert.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 35,
                                backgroundColor: Colors.white,
                                child: Text(
                                  _userInitial,
                                  style: TextStyle(
                                      fontSize: 28,
                                      color: AppColors.vert,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _userName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.9),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      _userRole,
                                      style: TextStyle(
                                        color: AppColors.vert,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.phone,
                                        color: Colors.white.withOpacity(0.8),
                                        size: 14,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          _userPhone,
                                          style: TextStyle(
                                            color:
                                                Colors.white.withOpacity(0.9),
                                            fontSize: 13,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
            // NOUVEAU : Sélecteur d'environnement pour les admins
            if (_hasPermission('isAdmin'))
              Container(
                margin:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'ENVIRONNEMENT',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.vert,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    EnvironmentSwitcher(
                      onEnvironmentChanged: _handleEnvironmentChanged,
                    ),
                  ],
                ),
              ),

            Expanded(
              child: ListView(
                key: UniqueKey(),
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                children: _buildMenuItems(context),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.store,
                        color: AppColors.vert,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'apps Gestion Stock',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.vert,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.vert.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'v1.0.0',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.vert,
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
      body: Stack(
        children: [
          // Contenu principal
          Container(
            color: Colors.grey[100],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.0),
                child: Container(
                  color: Colors.white,
                  child: widget.child,
                ),
              ),
            ),
          ),

          // Panneau de notifications
          if (_showNotifications)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: 300,
                height: MediaQuery.of(context).size.height,
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: Offset(-2, 0),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Header du panneau
                    Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.vert,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.3),
                            blurRadius: 2,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Notifications',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, color: Colors.white),
                            onPressed: _closeNotifications,
                          ),
                        ],
                      ),
                    ),
                    // Contenu des notifications
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.all(16),
                        children: [
                          _buildNotificationItem(
                            'Nouvelle entrée stock',
                            'Un nouveau produit a été ajouté en stock',
                            Icons.inventory,
                          ),
                          _buildNotificationItem(
                            'Sortie validée',
                            'Une sortie de stock a été validée',
                            Icons.check_circle,
                          ),
                          _buildNotificationItem(
                            'Stock faible',
                            'Alerte: Stock faible pour certains produits',
                            Icons.warning,
                          ),
                          _buildNotificationItem(
                            'Rapport généré',
                            'Le rapport mensuel est disponible',
                            Icons.bar_chart,
                          ),
                          _buildNotificationItem(
                            'Ajustement stock',
                            'Un ajustement de stock a été effectué',
                            Icons.adjust,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(String title, String subtitle, IconData icon) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.vert.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: AppColors.vert,
              size: 20,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Menu profil
  void _showProfileMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.person, color: AppColors.vert),
              title: const Text('Voir le profil'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentSelectedRoute = '/profil_commodities2';
                });
                context.go('/profil_commodities2');
              },
            ),
            ListTile(
              leading: Icon(Icons.settings, color: AppColors.vert),
              title: const Text('Paramètres'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _currentSelectedRoute = '/parametre_commodities2';
                });
                context.go('/parametre_commodities2');
              },
            ),
          ],
        ),
      ),
    );
  }
}
