// responsive/telephone/gestion magasin/magasin_permissions_service_phone.dart

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';

class MagasinPermissionsServicePhone {
  final ProfilService _profilService = ProfilService();
  
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _isControleur = false;
  bool _canManageStores = false;
  
  // Getters pour accéder aux permissions
  bool get isAdmin => _isAdmin;
  bool get isControleur => _isControleur;
  bool get canManageStores => _canManageStores;
  bool get canEditStores => _isAdmin || _isControleur || _canManageStores;
  
  // Vérifier les rôles de l'utilisateur
  Future<void> verifierRole() async {
    try {
      var profilResult = await _profilService.getCurrentUserProfile();
      
      if (profilResult['success'] &&
          profilResult['data'] != null &&
          profilResult['data']['roleFlags'] != null) {
        _roleFlags = Map<String, bool>.from(profilResult['data']['roleFlags']);
      } else {
        // Valeurs par défaut
        _roleFlags = {
          'isAdmin': false,
          'isControleur': false,
          'isExterne': false,
          'canManageStores': false,
        };
      }
      
      // Mettre à jour les variables principales
      _isAdmin = _roleFlags['isAdmin'] ?? false;
      _isControleur = _roleFlags['isControleur'] ?? false;
      _canManageStores = _roleFlags['canManageStores'] ?? false;
    } catch (e) {
      debugPrint('Erreur lors de la vérification des rôles: $e');
    }
  }
  
  // Afficher un message d'erreur de permission adapté téléphone
  void afficherMessagePermission(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.lock_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Vous n\'avez pas les droits pour effectuer cette action',
                style: TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        duration: const Duration(seconds: 3),
      ),
    );
  }
  
  // Vérifier si l'utilisateur peut gérer les comptes
  bool get canManageAccounts => _isAdmin || _isControleur;
  
  // Vérifier si l'utilisateur peut voir les détails avancés
  bool get canViewAdvancedDetails => _isAdmin || _isControleur || _canManageStores;
  
  // Méthode pour obtenir le niveau d'accès sous forme de texte
  String get accessLevel {
    if (_isAdmin) return 'Administrateur';
    if (_isControleur) return 'Contrôleur';
    if (_canManageStores) return 'Gestionnaire de magasins';
    return 'Utilisateur standard';
  }
  
  // Vérifier une permission spécifique
  bool hasPermission(String permission) {
    return _roleFlags[permission] ?? false;
  }
  
  // Obtenir toutes les permissions de l'utilisateur
  Map<String, bool> get allPermissions => Map.from(_roleFlags);
}