// responsive/tablette/gestion magasin/magasin_permission_service_tablet.dart

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';

class MagasinPermissionsServiceTablet {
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

  // Afficher un message d'erreur de permission adapté tablette
  void afficherMessagePermission(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.lock_outline, color: Colors.white, size: 24),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Vous n\'avez pas les droits pour effectuer cette action',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }
}