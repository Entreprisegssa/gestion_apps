import 'package:flutter/material.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20un/menu%20com1/menu_ordi_tablette.dart';
import 'package:gestion_apps/com%20un/menu%20com1/menu_phone.dart';
import 'package:gestion_apps/com%20un/responsive/redirection.dart';

class GestionEcransParRedirection extends StatefulWidget {
  final Widget child;
  final String title;
  
  const GestionEcransParRedirection({
    Key? key,
    required this.child,
    required this.title,
  }) : super(key: key);
  
  @override
  State<GestionEcransParRedirection> createState() => _GestionEcransParRedirectionState();
}

class _GestionEcransParRedirectionState extends State<GestionEcransParRedirection> {
  final AuthService _authService = AuthService();
  bool isAdmin = false;
  bool isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _checkAdminRole();
  }
  
  Future<void> _checkAdminRole() async {
    setState(() {
      isLoading = true;
    });
    
    final user = _authService.currentUser;
    if (user != null) {
      // Pour le développement, on définit isAdmin à true
      // afin de voir tous les menus
      setState(() {
        isAdmin = true;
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
    
    // Si l'utilisateur n'est pas admin et essaie d'accéder à une page admin,
    // rediriger vers la page d'accueil
    if (!isAdmin && widget.title != 'Tableau de bord') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed('/accueil_admin');
      });
    }
    
    return Redirection(
      onPhone: MenuPhone(
        child: widget.child,
        title: widget.title,
        isAdmin: isAdmin,
        authService: _authService,
      ),
      onTablet: MenuOrdiTablet(
        child: widget.child,
        title: widget.title,
        isAdmin: isAdmin,
        authService: _authService,
      ),
      onDesktop: MenuOrdiTablet(
        child: widget.child,
        title: widget.title,
        isAdmin: isAdmin,
        authService: _authService,
      ),
    );
  }
}