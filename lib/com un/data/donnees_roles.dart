// Classe pour gérer les données des rôles


import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';

class DonneesRoles {
  // Instance singleton
  static final DonneesRoles _instance = DonneesRoles._internal();

  factory DonneesRoles() {
    return _instance;
  }

  DonneesRoles._internal();

  // Liste des rôles disponibles par catégorie
  final List<Role> _roles = [
    // Rôles internes
    Role(id: 'r001', nom: 'Peut vendre', categorie: 'interne'),
    Role(id: 'r002', nom: 'Peut gérer les entrée en stock', categorie: 'interne'),
    Role(id: 'r003', nom: 'Peut gérer les transferts de produits', categorie: 'interne'),

    // Rôles super users (sous-catégorie interne)
    Role(id: 'r005',nom: 'Peut gérer les prix de ventes', categorie: 'interne_super'),
    Role(id: 'r10', nom: 'Contrôleur', categorie: 'interne_super'),

    // Rôles externes
    Role(id: 'r007', nom: 'Peut gérer les produits', categorie: 'externe'),
    Role(id: 'r008', nom: 'Peut gérer les magasins', categorie: 'externe'),
    Role(id: 'r009', nom: 'Peut gérer sous comptes', categorie: 'externe'),
  ];

  // Méthodes pour accéder aux rôles
  List<Role> getTousRoles() {
    return List.from(_roles);
  }

  List<Role> getRolesParCategorie(String categorie) {
    return _roles.where((role) => role.categorie == categorie).toList();
  }

  List<String> getNomsRolesParCategorie(String categorie) {
    return _roles
        .where((role) => role.categorie == categorie)
        .map((role) => role.nom)
        .toList();
  }

  Role? getRoleParId(String id) {
    try {
      return _roles.firstWhere((role) => role.id == id);
    } catch (e) {
      return null;
    }
  }

  void ajouterRole(Role role) {
    if (!_roles.any((r) => r.id == role.id)) {
      _roles.add(role);
    }
  }
}

class DonneesRolesCom {
  // Instance singleton
  static final DonneesRolesCom _instance =DonneesRolesCom._internal();

  factory DonneesRolesCom() {
    return _instance;
  }

  DonneesRolesCom._internal();

  // Liste des rôles disponibles pour RolesUn
  final List<Role> _rolesUn = [
    // Rôles liés aux entrées
    Role(id: 'ru001', nom: 'Peut faire des entrées', categorie: 'interne'),
    
    // Rôles liés aux sorties
    Role(id: 'ru002', nom: 'Peut réaliser des sorties', categorie: 'interne'),
    
    // Rôles liés aux produits - interne
    Role(id: 'ru003', nom: 'Peut gérer les produits et catégories', categorie: 'interne'),

    Role(id: 'ru004', nom: 'Peut consulter les rapport', categorie: 'interne'),
  ];

  // Méthodes pour accéder aux rôles
  List<Role> getTousRoles() {
    return List.from(_rolesUn);
  }

  List<Role> getRolesParCategorie(String categorie) {
    return _rolesUn.where((role) => role.categorie == categorie).toList();
  }

  List<String> getNomsRolesParCategorie(String categorie) {
    return _rolesUn
        .where((role) => role.categorie == categorie)
        .map((role) => role.nom)
        .toList();
  }

  Role? getRoleParId(String id) {
    try {
      return _rolesUn.firstWhere((role) => role.id == id);
    } catch (e) {
      return null;
    }
  }

  void ajouterRole(Role role) {
    if (!_rolesUn.any((r) => r.id == role.id)) {
      _rolesUn.add(role);
    }
  }
}

// Classe pour gérer les données des rôles Yedie
class DonneesRolesYedie {
  // Instance singleton
  static final DonneesRolesYedie _instance = DonneesRolesYedie._internal();

  factory DonneesRolesYedie() {
    return _instance;
  }

  DonneesRolesYedie._internal();

  // Liste des rôles disponibles pour RolesYedie
  final List<Role> _rolesYedie = [
    // Rôles liés aux entrées - interne
    Role(id: 'ry001', nom: 'Gérant des entrées de produits', categorie: 'interne'),
    
    // Rôles liés aux sorties - interne
    Role(id: 'ry002', nom: 'Réalisateur des sorties de produits', categorie: 'interne'),
    
    // Rôles liés aux produits - interne
    Role(id: 'ry003', nom: 'Gérant des produits et catégories', categorie: 'interne'),

    // Rôles liés aux entreprises - externe
    Role(id: 'ry004', nom: 'Gérant des entreprises', categorie: 'interne'),

    Role(id: 'ry005', nom: 'Gérant des rapports', categorie: 'interne'),
  ];

  // Méthodes pour accéder aux rôles
  List<Role> getTousRoles() {
    return List.from(_rolesYedie);
  }

  List<Role> getRolesParCategorie(String categorie) {
    return _rolesYedie.where((role) => role.categorie == categorie).toList();
  }

  List<String> getNomsRolesParCategorie(String categorie) {
    return _rolesYedie
        .where((role) => role.categorie == categorie)
        .map((role) => role.nom)
        .toList();
  }

  Role? getRoleParId(String id) {
    try {
      return _rolesYedie.firstWhere((role) => role.id == id);
    } catch (e) {
      return null;
    }
  }

  void ajouterRole(Role role) {
    if (!_rolesYedie.any((r) => r.id == role.id)) {
      _rolesYedie.add(role);
    }
  }
}