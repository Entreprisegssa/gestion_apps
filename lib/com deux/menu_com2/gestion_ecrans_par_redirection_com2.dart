import 'package:flutter/material.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20deux/menu_com2/menu_com2_ordi_tablet.dart';
import 'package:gestion_apps/com%20deux/menu_com2/menu_com2_phone.dart';
import 'package:gestion_apps/redirection.dart';

class GestionEcransParRedirectionCommodie2 extends StatefulWidget {
  final Widget child;
  final String title;

  const GestionEcransParRedirectionCommodie2({
    Key? key,
    required this.child,
    required this.title,
  }) : super(key: key);

  @override
  State<GestionEcransParRedirectionCommodie2> createState() =>
      _GestionEcransParRedirectionCommodie2State();
}

class _GestionEcransParRedirectionCommodie2State
    extends State<GestionEcransParRedirectionCommodie2> {
  final AuthService _authService = AuthService();
  bool isGerantCommodie2 = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkGerantCommodie2Role();
  }

  Future<void> _checkGerantCommodie2Role() async {
    setState(() {
      isLoading = true;
    });

    final user = _authService.currentUser;
    if (user != null) {
      // Pour le développement, on définit isGerantCommodie2 à true
      // afin de voir tous les menus
      setState(() {
        isGerantCommodie2 = true;
      });
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Si l'utilisateur n'est pas gérant de Commodie 2 et essaie d'accéder à une page spécifique,
    // rediriger vers la page d'accueil
    if (!isGerantCommodie2 && widget.title != 'Tableau de bord Commodie 2') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed('/accueil_commodie2');
      });
    }

    return Redirection(
      onPhone: MenuPhoneCommodie2(
        child: widget.child,
        title: widget.title,
        authService: _authService,
      ),
      onTablet: MenuOrdiTabletCommodie2(
        child: widget.child,
        title: widget.title,
        authService: _authService,
      ),
      onDesktop: MenuOrdiTabletCommodie2(
        child: widget.child,
        title: widget.title,
        authService: _authService,
      ),
    );
  }
}
