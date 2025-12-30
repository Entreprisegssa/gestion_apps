import 'package:flutter/material.dart';

/// Classe qui définit un rôle utilisateur avec son nom et son icône
class RoleInfo {
  final String nom;
  final IconData icone;

  RoleInfo({required this.nom, required this.icone});
}

/// Classe qui gère tous les rôles disponibles dans l'application
class GestionnaireRoles {
  // Instance singleton
  static final GestionnaireRoles _instance = GestionnaireRoles._internal();

  factory GestionnaireRoles() {
    return _instance;
  }

  GestionnaireRoles._internal();

  // Map des rôles disponibles avec leurs icônes associées
  final Map<String, RoleInfo> _roles = {
    // Rôles administratifs
    'admin': RoleInfo(nom: 'Admin', icone: Icons.admin_panel_settings),
    
    // Rôles de gestion
    'gérant des produits': RoleInfo(nom: 'Gérant des produits', icone: Icons.shopping_bag_outlined),
    'gérant de produits': RoleInfo(nom: 'Gérant des produits', icone: Icons.shopping_bag_outlined),
    'gérant de magasins': RoleInfo(nom: 'Gérant de magasins', icone: Icons.store),
    'gérant des comptes': RoleInfo(nom: 'Gérant des comptes', icone: Icons.people_outline),
    'gérant des utilisateurs': RoleInfo(nom: 'Gérant des utilisateurs', icone: Icons.manage_accounts),
    'gérant des fournisseurs': RoleInfo(nom: 'Gérant des fournisseurs', icone: Icons.local_shipping_outlined),
    'gérant des stocks': RoleInfo(nom: 'Gérant des stocks', icone: Icons.inventory_2_outlined),
    'gestion de prix de vente': RoleInfo(nom: 'Gestion des prix', icone: Icons.attach_money),
    
    // Rôles opérationnels
    'vendeur': RoleInfo(nom: 'Vendeur', icone: Icons.point_of_sale),
    'rapporteur': RoleInfo(nom: 'Rapporteur', icone: Icons.description_outlined),
    'controleur': RoleInfo(nom: 'Controleur', icone: Icons.fact_check),
    'transfereur de stock': RoleInfo(nom: 'Transfereur de stock', icone: Icons.swap_horiz),
    'ajusteur de stock': RoleInfo(nom: 'Ajusteur de stock', icone: Icons.tune),
  };

  // Obtenir les détails d'un rôle par son nom (insensible à la casse)
  RoleInfo? getRoleParNom(String nomRole) {
    // Convertir le nom en minuscules pour une comparaison insensible à la casse
    final nomRoleLowerCase = nomRole.toLowerCase();
    
    // Chercher la clé qui correspond (en ignorant la casse)
    for (final entry in _roles.entries) {
      if (entry.key.toLowerCase() == nomRoleLowerCase) {
        return entry.value;
      }
    }
    
    // Si le rôle n'est pas trouvé, renvoyer un rôle par défaut
    return RoleInfo(nom: nomRole, icone: Icons.work_outline);
  }

  // Obtenir l'icône d'un rôle par son nom
  IconData getIconeParNomRole(String nomRole) {
    return getRoleParNom(nomRole)?.icone ?? Icons.work_outline;
  }
}