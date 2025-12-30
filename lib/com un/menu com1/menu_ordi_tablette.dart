import 'dart:math' as Math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/menu%20com1/magasin_switcher.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notification_panel.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/notifications_icons.dart';
import 'package:gestion_apps/com%20un/menu%20com1/tutoriel/servive_tutorial.dart';
import 'package:gestion_apps/environnment_switcher.dart';

import 'package:gestion_apps/variable/couleur.dart';

class MenuOrdiTablet extends StatefulWidget {
  final Widget child;
  final String title;
  final bool isAdmin;
  final AuthService authService;

  const MenuOrdiTablet({
    Key? key,
    required this.child,
    required this.title,
    required this.isAdmin,
    required this.authService,
  }) : super(key: key);

  @override
  State<MenuOrdiTablet> createState() => _MenuOrdiTabletState();
}

class _MenuOrdiTabletState extends State<MenuOrdiTablet> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _showNotifications = false;
  String? _currentSelectedRoute;
  // Service de profil
  final ProfilService _profilService = ProfilService();

  // Service de tutoriel
  final appsTutorialService _tutorialService = appsTutorialService();

  // ScrollController pour le menu
  final ScrollController _menuScrollController = ScrollController();
  // Dans la classe _MenuOrdiTabletState, ajoutez :
  bool _isLoadingTutorial = false;
  bool _hasFinalMessageBeenShown = false;

  // Variables pour stocker les informations de l'utilisateur
  String _userName = "Chargement...";
  String _userRole = "...";
  String _userPhone = "...";
  String _userInitial = "...";
  int _notificationCount = 0;
  bool _isLoading = true;

  // Variable pour stocker les permissions de l'utilisateur
  Map<String, bool> _userPermissions = {};

  // Clés pour les éléments du tutoriel - utiliser debugLabel pour faciliter le dépannage
  // Utiliser des clés distinctes avec noms plus spécifiques
  final Map<String, GlobalKey> _tutorialKeys = {
    'welcome': GlobalKey(debugLabel: 'tutorial_welcome'),
    'menuButton': GlobalKey(debugLabel: 'tutorial_menuButton'),
    'magasinSwitcher': GlobalKey(debugLabel: 'tutorial_magasinSwitcher'),
    'notification': GlobalKey(debugLabel: 'tutorial_notification'),
    'profile': GlobalKey(debugLabel: 'tutorial_profile'),
    'profileDrawer': GlobalKey(
      debugLabel: 'tutorial_profileDrawer',
    ), // Distinguer le profil de l'AppBar du profil du Drawer
    'adminDashboard': GlobalKey(debugLabel: 'tutorial_adminDashboard'),
    'statistics': GlobalKey(debugLabel: 'tutorial_statistics'),
    'productRapport': GlobalKey(debugLabel: 'tutorial_productRapport'),
    'productControl': GlobalKey(debugLabel: 'tutorial_productControl'),
    'clientManagement': GlobalKey(debugLabel: 'tutorial_clientManagement'),
    'userManagement': GlobalKey(debugLabel: 'tutorial_userManagement'),
    'storeManagement': GlobalKey(debugLabel: 'tutorial_storeManagement'),
    'stockEntry': GlobalKey(debugLabel: 'tutorial_stockEntry'),
    'stockManagement': GlobalKey(debugLabel: 'tutorial_stockManagement'),
    'transfert': GlobalKey(debugLabel: 'tutorial_transfert'),
    'products': GlobalKey(debugLabel: 'tutorial_products'),
    'categories': GlobalKey(debugLabel: 'tutorial_categories'),
    'prices': GlobalKey(debugLabel: 'tutorial_prices'),
    'fournisseur': GlobalKey(debugLabel: 'tutorial_fournisseur'),
    'sellModule': GlobalKey(debugLabel: 'tutorial_sellModule'),
    'configPanel': GlobalKey(debugLabel: 'tutorial_configPanel'),
  };
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _currentSelectedRoute =
              ModalRoute.of(context)?.settings.name ??
              GoRouter.of(context).routeInformationProvider?.value?.location ??
              '';
        });
      }
    });

    _loadUserProfile();

    // Ajouter un callback post-frame pour démarrer le tutoriel
    // Utiliser un délai plus long pour s'assurer que tout est rendu correctement
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Attendre un peu plus longtemps pour s'assurer que tous les widgets sont montés
      Future.delayed(Duration(milliseconds: 1000), () {
        if (mounted) {
          _checkAndStartTutorial();
        }
      });
    });
  }

  @override
  void dispose() {
    _menuScrollController.dispose();
    super.dispose();
  }

  // Méthode appelée lors du changement d'environnement
  void _handleEnvironmentChanged() {
    if (mounted) {
      // Optionnel : recharger le profil ou effectuer d'autres actions
      _loadUserProfile();
    }
  }

  // Méthode pour vérifier si le tutoriel doit être affiché et le démarrer
  // Modifiez la fonction _checkAndStartTutorial pour éviter la duplication
  Future<void> _checkAndStartTutorial() async {
    // Appeler la nouvelle méthode qui vérifie si c'est la première connexion
    if (mounted) {
      await _tutorialService.checkAndStartTutorialIfFirstLogin(
        context,
        _tutorialKeys,
        _userPermissions,
        _openDrawerForTutorial,
        scrollController: _menuScrollController,
        ensureVisibleCallback: _ensureMenuItemVisible,
      );
    }
  }

  // Méthode spécifique pour ouvrir le drawer dans le contexte du tutoriel
  // Méthode améliorée pour ouvrir le drawer dans le contexte du tutoriel
  Future<void> _openDrawerForTutorial() async {
    if (!mounted) return;

    try {
      // Utiliser la nouvelle méthode pour s'assurer que le drawer est ouvert et stable
      await _ensureDrawerOpenedAndStable();

      // Attendre un peu plus longtemps pour s'assurer que tout est bien rendu
      await Future.delayed(Duration(milliseconds: 300));

      print("Drawer ouvert avec succès pour le tutoriel");
    } catch (e) {
      print("ERREUR lors de l'ouverture du drawer pour le tutoriel: $e");

      // Fallback en cas d'erreur - essayer simplement d'ouvrir le drawer
      if (mounted && _scaffoldKey.currentState?.isDrawerOpen != true) {
        _scaffoldKey.currentState?.openDrawer();
      }
    }
  }

  Future<void> _ensureDrawerOpenedAndStable() async {
    // 1. S'assurer que le drawer est ouvert
    if (_scaffoldKey.currentState?.isDrawerOpen != true) {
      print("Le drawer n'est pas ouvert, ouverture...");
      _scaffoldKey.currentState?.openDrawer();

      // Attendre que le drawer soit complètement ouvert
      await Future.delayed(Duration(milliseconds: 700));
    } else {
      print("Le drawer est déjà ouvert");
    }

    // 2. Vérifier si le ScrollController est attaché
    if (_menuScrollController.hasClients) {
      print("ScrollController attaché au drawer");

      // 3. Remonter tout en haut du drawer pour démarrer dans un état connu
      await _menuScrollController.animateTo(
        0,
        duration: Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );

      await Future.delayed(Duration(milliseconds: 300));

      // 4. Attendre un peu plus pour s'assurer que tout est stable
      await Future.delayed(Duration(milliseconds: 300));

      print("Drawer ouvert et stable, prêt pour le tutoriel");
      return;
    }

    // Si le ScrollController n'est pas attaché après un délai, c'est un problème
    print("ERREUR: ScrollController non attaché après l'ouverture du drawer");

    // Tenter de fermer et rouvrir le drawer
    Navigator.of(context).pop();
    await Future.delayed(Duration(milliseconds: 500));

    if (mounted) {
      _scaffoldKey.currentState?.openDrawer();
      await Future.delayed(Duration(milliseconds: 1000));
    }
  }

  Future<void> _resetAndStartTutorial() async {
    if (!mounted) return;

    try {
      setState(() {
        _isLoadingTutorial = true;
      });

      // Fermer le drawer s'il est ouvert
      if (_scaffoldKey.currentState?.isDrawerOpen == true) {
        Navigator.of(context).pop();
        await Future.delayed(Duration(milliseconds: 500));
      }

      if (!mounted) return;

      // Appeler la nouvelle méthode de redémarrage complet du tutoriel
      await _tutorialService.restartFullTutorial(
        context,
        _tutorialKeys,
        _userPermissions,
        _openDrawerForTutorial,
        scrollController: _menuScrollController,
        ensureVisibleCallback: _ensureMenuItemVisible,
      );

      // Afficher un message de confirmation
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tutoriel redémarré',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.vert,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print("ERREUR: Impossible de redémarrer le tutoriel: $e");

      // En cas d'erreur, essayer au moins le tutoriel simple
      if (mounted) {
        await _tutorialService.startSimpleTutorial(
          context,
          _tutorialKeys,
          _userPermissions,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTutorial = false;
        });
      }
    }
  }

  // Méthode améliorée pour assurer la visibilité d'un élément de menu
  void _ensureMenuItemVisible(GlobalKey key) {
    if (!mounted) return;

    if (key.currentContext != null && _menuScrollController.hasClients) {
      try {
        final RenderBox renderBox =
            key.currentContext!.findRenderObject() as RenderBox;
        final position = renderBox.localToGlobal(Offset.zero);

        // Calculer la position dans le ScrollView
        final double viewportHeight =
            _menuScrollController.position.viewportDimension;

        // Si l'élément n'est pas visible, faire défiler
        if (position.dy < 0 || position.dy > viewportHeight) {
          // Obtenir l'offset actuel
          final double scrollOffset = _menuScrollController.position.pixels;

          // Calculer la nouvelle position pour centrer l'élément
          final targetOffset =
              scrollOffset + position.dy - (viewportHeight / 2);

          // S'assurer que la position est dans les limites
          final clampedOffset = targetOffset.clamp(
            _menuScrollController.position.minScrollExtent,
            _menuScrollController.position.maxScrollExtent,
          );

          // Faire défiler avec une animation
          _menuScrollController.animateTo(
            clampedOffset,
            duration: Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      } catch (e) {
        print("Erreur lors du défilement vers l'élément de menu: $e");
      }
    }
  } // Méthode pour charger les informations du profil utilisateur

  Future<void> _loadUserProfile() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Récupérer le profil de l'utilisateur actuel
      final result = await _profilService.getCurrentUserProfile();

      if (!mounted) return; // Vérifier si le widget est toujours monté

      if (result['success']) {
        final profileData = result['data'];

        setState(() {
          _userName = profileData['name'] ?? "Utilisateur";
          _userRole = profileData['role'] ?? "Rôle non défini";
          _userPhone = profileData['phone'] ?? "Téléphone non défini";

          // Stocker les flags de permissions pour le contrôle d'accès au menu
          _userPermissions = Map<String, bool>.from(
            profileData['roleFlags'] ?? {},
          );

          // Obtenir l'initiale du nom pour l'avatar
          if (_userName.isNotEmpty) {
            _userInitial = _userName[0].toUpperCase();
          } else {
            _userInitial = "U"; // U pour utilisateur par défaut
          }

          // Pour l'exemple, on pourrait récupérer le nombre de notifications d'un autre service
          _notificationCount =
              5; // À remplacer par un appel à un service de notifications
          _isLoading = false;
        });
      } else {
        // En cas d'erreur, définir des valeurs par défaut
        setState(() {
          _userName = "Utilisateur";
          _userRole = "Rôle non défini";
          _userPhone = "Téléphone non défini";
          _userInitial = "U";
          _isLoading = false;
          // Initialiser les permissions à false par défaut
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
        // Initialiser les permissions à false par défaut
        _userPermissions = {};
      });
      print('Exception lors du chargement du profil: $e');
    }
  }

  // Méthode appelée lorsque l'utilisateur change de magasin
  void _handleMagasinChanged() {
    if (mounted) {
      // Recharger le profil pour mettre à jour les informations
      _loadUserProfile();
    }
  }

  // Méthode pour vérifier si l'utilisateur a une permission spécifique
  bool _hasPermission(String permission) {
    // Si l'utilisateur est admin, il a toutes les permissions
    if (_userPermissions['isAdmin'] == true) {
      return true;
    }

    // Vérifier la permission spécifique
    return _userPermissions[permission] == true;
  }

  // Méthode pour vérifier si l'utilisateur a une permission fonctionnelle
  bool _canDo(String permission) {
    // Si l'utilisateur est admin, il peut tout faire
    if (_userPermissions['isAdmin'] == true) {
      return true;
    }

    // Vérifier la permission fonctionnelle spécifique
    return _userPermissions[permission] == true;
  }

  // Méthode optimisée pour construire les éléments du menu
  List<Widget> _buildMenuItems(BuildContext context) {
    final List<Widget> items = [];

    // Fonction d'aide pour ajouter des en-têtes de section
    void addSectionHeader(String title) {
      items.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1.2,
            ),
          ),
        ),
      );
    }

    // // Ajouter la section RAPPORTS si l'utilisateur a les permissions
    // if (_hasPermission('isAdmin') ||
    //     _hasPermission('isControleur') ||
    //     _hasPermission('isGerant')) {
    //   addSectionHeader("RAPPORTS");
    // } // Tableau de bord - admin uniquement
    // if (_hasPermission('isAdmin')) {
    //   items.add(
    //     _buildMenuItem(
    //       key: _tutorialKeys['adminDashboard'],
    //       context: context,
    //       icon: Icons.dashboard,
    //       title: 'Tableau de bord',
    //       route: '/admin_dashboard',
    //     ),
    //   );
    // }

    // // Statistiques - pour admin, contrôleur et gérant
    // if (_hasPermission('isAdmin') ||
    //     _hasPermission('isControleur') ||
    //     _hasPermission('isGerant')) {
    //   items.add(
    //     _buildMenuItem(
    //       key: _tutorialKeys['statistics'],
    //       context: context,
    //       icon: Icons.bar_chart,
    //       title: 'Statistiques',
    //       route: '/gerant_dashboard',
    //     ),
    //   );
    // }

    // Rapport par produit
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _hasPermission('isGerant')) {
      items.add(
        _buildMenuItem(
          key: _tutorialKeys['productRapport'],
          context: context,
          icon: Icons.sticky_note_2_rounded,
          title: 'Rapport',
          route: '/rapport_par_produit',
        ),
      );
    }

    // Section PRINCIPAL
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _hasPermission('isGerant') ||
        _canDo('canManageAccounts') ||
        _hasPermission('isVendeur') ||
        _canDo('canSell')) {
      addSectionHeader("PRINCIPAL");
    }

    // if (_hasPermission('isAdmin')) {
    //   items.add(
    //     _buildMenuItem(
    //       context: context,
    //       icon: Icons.horizontal_split_outlined,
    //       title: 'Arbre',
    //       route: '/arbre',
    //     ),
    //   );
    // }

    // Centre de contrôle de produits - pour admin, contrôleur et gérant
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _hasPermission('isGerant')) {
      items.add(
        _buildMenuItem(
          key: _tutorialKeys['productControl'],
          context: context,
          icon: Icons.control_camera_rounded,
          title: 'Centre de contrôle de produits',
          route: '/centre_de_controle_produit',
        ),
      );
    }

    // Clients - pour admin, contrôleur, gérant et vendeurs
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _hasPermission('isGerant') ||
        _hasPermission('isVendeur') ||
        _canDo('canSell')) {
      items.add(
        _buildMenuItem(
          key: _tutorialKeys['clientManagement'],
          context: context,
          icon: Icons.person_add_alt,
          title: 'Clients',
          route: '/client',
        ),
      );
    }

    // Gestion Utilisateurs - pour admin, contrôleur et ceux qui peuvent gérer les comptes
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _canDo('canManageAccounts')) {
      items.add(
        _buildMenuItem(
          key: _tutorialKeys['userManagement'],
          context: context,
          icon: Icons.people,
          title: 'Gestion Utilisateurs',
          route: '/gestion_utilisateurs',
        ),
      );
    }

    // Gestion Magasins - pour admin, contrôleur et ceux qui peuvent gérer les magasins
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _canDo('canManageStores')) {
      items.add(
        _buildMenuItem(
          key: _tutorialKeys['storeManagement'],
          context: context,
          icon: Icons.shopping_bag,
          title: 'Gestion Magasins',
          route: '/gestion_magasins',
        ),
      );
    }

    // Section STOCK - visible pour admin, contrôleur et gérant
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _hasPermission('isGerant') ||
        _canDo('canManageStock') ||
        _canDo('canManageTransfers')) {
      addSectionHeader("STOCK");

      // Entrée en Stock - pour admin, contrôleur, gérant et ceux qui peuvent gérer le stock
      if (_hasPermission('isAdmin')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys['stockEntry'],
            context: context,
            icon: Icons.save_alt_rounded,
            title: 'Entrée en Stock',
            route: '/entree_en_stock',
          ),
        );
      }

      // Ajustement de Stock - pour admin, contrôleur, gérant et ceux qui peuvent gérer les ajustements
      if (_hasPermission('isAdmin') || _hasPermission('isControleur')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys['stockManagement'],
            context: context,
            icon: Icons.adjust,
            title: 'Ajustement de Stock',
            route: '/ajustement_de_stock',
          ),
        );
      }

      // Gestion des transferts - pour admin, contrôleur, gérant et ceux qui peuvent gérer les transferts
      if (_hasPermission('isAdmin') ||
          _hasPermission('isControleur') ||
          _hasPermission('isGerant')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys[''],
            context: context,
            icon: Icons.transform_sharp,
            title: 'Transferts en attente',
            route: '/transferts_en_attente',
          ),
        );
      }
      // Gestion des transferts - pour admin, contrôleur, gérant et ceux qui peuvent gérer les transferts
      if (_hasPermission('isAdmin') ||
          _hasPermission('isControleur') ||
          _canDo('canManageTransfers')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys['transfert'],
            context: context,
            icon: Icons.schema_rounded,
            title: 'Gestion des transferts',
            route: '/gestion_transfert',
          ),
        );
      }
    }

    // Section PRODUITS & INVENTAIRE
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _hasPermission('isGerant') ||
        _canDo('canManageProducts') ||
        _canDo('canManagePrices') ||
        _canDo('canManageAdjustments')) {
      addSectionHeader("PRODUITS & INVENTAIRE");

      // Gestion Produits
      if (_hasPermission('isAdmin') ||
          _hasPermission('isControleur') ||
          _canDo('canManageProducts')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys['products'],
            context: context,
            icon: Icons.inventory,
            title: 'Gestion Produits',
            route: '/gestion_produits',
          ),
        );
      }

      // Catégories Produits
      if (_hasPermission('isAdmin') ||
          _hasPermission('isControleur') ||
          _canDo('canManageProducts')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys['categories'],
            context: context,
            icon: Icons.category,
            title: 'Catégories Produits',
            route: '/categories_produits',
          ),
        );
      }

      // Prix & Tarifs
      if (_hasPermission('isAdmin')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys['prices'],
            context: context,
            icon: Icons.attach_money,
            title: 'Prix & Tarifs',
            route: '/prix_unitaires',
          ),
        );
      }

      // Fournisseurs
      if (_hasPermission('isAdmin') ||
          _hasPermission('isControleur') ||
          _hasPermission('isGerant')) {
        items.add(
          _buildMenuItem(
            key: _tutorialKeys['fournisseur'],
            context: context,
            icon: Icons.local_shipping,
            title: 'Fournisseurs',
            route: '/fournisseurs',
          ),
        );
      }
    }

    // Section VENTES
    if (_hasPermission('isAdmin') ||
        _hasPermission('isControleur') ||
        _hasPermission('isGerant') ||
        _hasPermission('isVendeur') ||
        _canDo('canSell')) {
      addSectionHeader("VENTES");

      // Module de Vente
      items.add(
        _buildMenuItem(
          key: _tutorialKeys['sellModule'],
          context: context,
          icon: Icons.shopping_cart,
          title: 'Vendre',
          route: '/vendre',
        ),
      );

      // Gestion des Ventes - pas de clé de tutoriel car pas inclus dans le tutoriel
      items.add(
        _buildMenuItem(
          context: context,
          icon: Icons.sell,
          title: 'Gestion des Ventes',
          route: '/ventes',
        ),
      );
    }

    // Section COMPTE
    addSectionHeader("COMPTE");

    // Mon Profil - accessible à tous
    items.add(
      _buildMenuItem(
        key:
            _tutorialKeys['profileDrawer'], // Utiliser une clé distincte pour le profil dans le drawer
        context: context,
        icon: Icons.person,
        title: 'Mon Profil',
        route: '/mon_profil',
      ),
    );

    // Paramètres Généraux
    items.add(
      _buildMenuItem(
        key: _tutorialKeys['configPanel'],
        context: context,
        icon: Icons.settings,
        title: 'Paramètres Généraux',
        route: '/parametres',
      ),
    );

    // Informations Entreprise
    items.add(
      _buildMenuItem(
        context: context,
        icon: Icons.business,
        title: 'Informations Entreprise',
        route: '/entreprise',
      ),
    );

    // Déconnexion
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
      ),
    );

    return items;
  }

  // Méthode optimisée pour construire un élément de menu
  Widget _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? route,
    VoidCallback? onTap,
    GlobalKey? key,
  }) {
    // Utiliser la variable d'état pour vérifier la sélection
    final isSelected = route != null && _currentSelectedRoute == route;

    return Container(
      key: key,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.vert.withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: isSelected
            ? Border.all(color: AppColors.vert.withOpacity(0.5), width: 1)
            : null,
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isSelected ? AppColors.vert : Colors.grey[700],
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppColors.vert : Colors.grey[800],
            fontSize: 15,
          ),
        ),
        onTap:
            onTap ??
            (route != null
                ? () {
                    // Fermer le drawer si ouvert avant de naviguer
                    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
                      Navigator.pop(context);
                    }

                    // Mettre à jour la route sélectionnée
                    setState(() {
                      _currentSelectedRoute = route;
                    });

                    context.go(route);
                  }
                : null),
        selected: isSelected,
        selectedTileColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        minLeadingWidth: 0,
        horizontalTitleGap: 12,
        dense: true,
        visualDensity: const VisualDensity(horizontal: 0, vertical: -0.5),
      ),
    );
  }

  // // Méthode pour afficher/masquer le panneau de notifications
  // void _toggleNotifications() {
  //   if (mounted) {
  //     setState(() {
  //       _showNotifications = !_showNotifications;
  //     });
  //   }
  // }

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
          key: _tutorialKeys['menuButton'],
          icon: Icon(Icons.menu, color: AppColors.vert),
          onPressed: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
        title: Row(
          children: [
            const SizedBox(width: 2),
            // Logo ou titre avec clé welcome
            Container(
              key: _tutorialKeys['welcome'],
              child: Text(
                "apps Gestion",
                style: TextStyle(
                  color: AppColors.vert,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 4,
        shadowColor: Colors.grey.withOpacity(0.3),
        actions: [
          // Sélecteur de magasin pour les administrateurs et contrôleurs
          if (_hasPermission('isAdmin') || _hasPermission('isControleur'))
            Container(
              key: _tutorialKeys['magasinSwitcher'],
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: MagasinSwitcher(onMagasinChanged: _handleMagasinChanged),
              ),
            ),

          // Centre de notifications
          Container(
            key: _tutorialKeys['notification'],
            child: NotificationIconWithBadge(iconColor: AppColors.orange),
          ),

          // Avatar de l'utilisateur
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              key: _tutorialKeys['profile'],
              child: _isLoading
                  ? CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
                      strokeWidth: 2.0,
                    )
                  : CircleAvatar(
                      backgroundColor: AppColors.vert,
                      child: Text(
                        _userInitial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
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
                  colors: [AppColors.vert, AppColors.vert.withOpacity(0.7)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: const Offset(0, 3),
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
                            CircleAvatar(
                              radius: 35,
                              backgroundColor: Colors.white,
                              child: Text(
                                _userInitial,
                                style: TextStyle(
                                  fontSize: 28,
                                  color: AppColors.vert,
                                  fontWeight: FontWeight.bold,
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
                                    margin: const EdgeInsets.only(top: 4),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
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
                                  Text(
                                    _userPhone,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),

            // // NOUVEAU : Sélecteur d'environnement pour les admins
            // if (_hasPermission('isAdmin'))
            //   Container(
            //     margin:
            //         const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            //     child: Column(
            //       crossAxisAlignment: CrossAxisAlignment.start,
            //       children: [
            //         Padding(
            //           padding: const EdgeInsets.only(left: 4, bottom: 8),
            //           child: Text(
            //             'ENVIRONNEMENT',
            //             style: TextStyle(
            //               fontSize: 12,
            //               fontWeight: FontWeight.bold,
            //               color: AppColors.vert,
            //               letterSpacing: 1.2,
            //             ),
            //           ),
            //         ),
            //         EnvironmentSwitcher(
            //           onEnvironmentChanged: _handleEnvironmentChanged,
            //         ),
            //       ],
            //     ),
            //   ),
            Expanded(
              child: ListView(
                key:
                    UniqueKey(), // Ajouter une clé unique pour prévenir les problèmes de ListView
                controller: _menuScrollController,
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                children: _buildMenuItems(context),
              ),
            ),
            // Footer avec version de l'application et bouton pour relancer le tutoriel
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              color: Colors.grey[100],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'apps Gestion',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.vert,
                    ),
                  ),
                  Row(
                    children: [
                      // Bouton pour relancer le tutoriel
                      IconButton(
                        icon: Icon(
                          Icons.help_outline,
                          color: AppColors.orange,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() {
                            _isLoadingTutorial = true;
                          });
                          _resetAndStartTutorial().then((_) {
                            if (mounted) {
                              setState(() {
                                _isLoadingTutorial = false;
                              });
                            }
                          });
                        },
                        tooltip: 'Relancer le tutoriel',
                      ),
                      Text(
                        'v1.0.0',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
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
                child: Container(color: Colors.white, child: widget.child),
              ),
            ),
          ),

          // Panneau de notifications (visible uniquement si _showNotifications est vrai)
          if (_showNotifications)
            NotificationsPanel(onClose: _closeNotifications),
        ],
      ),
    );
  }
}
