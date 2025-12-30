import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/firebase%20otpimisize%20rapport%20fuction/class_rapport_by_fonction_cloud.dart';
/// Service pour gérer les opérations de modification et désactivation des magasins
class MagasinService {
  final ServiceReportingOptimise reportingService = ServiceReportingOptimise();

  // Singleton pattern
  static final MagasinService _instance = MagasinService._internal();
  factory MagasinService() => _instance;
  MagasinService._internal();

  // Référence à la collection magasins
  final CollectionReference _magasinsCollection =
      FirebaseFirestore.instance.collection('magasins');

  // Référence à la collection utilisateurs (ajusté pour correspondre à votre collection réelle)
  final CollectionReference _usersCollection =
      FirebaseFirestore.instance.collection('appsusers');

  /// Mettre à jour un magasin existant
  Future<void> updateMagasin(String magasinId, Map<String, dynamic> magasinData,
      {List<String>? userIdsToAdd, List<String>? userIdsToRemove}) async {
    try {
      // Préparer les données à mettre à jour avec des valeurs par défaut
      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Ajouter les champs de base avec protection null
      if (magasinData.containsKey('nom'))
        updateData['nom'] = magasinData['nom'] ?? '';
      if (magasinData.containsKey('ville'))
        updateData['ville'] = magasinData['ville'] ?? '';
      if (magasinData.containsKey('typeMagasin'))
        updateData['typeMagasin'] = magasinData['typeMagasin'] ?? '';
      if (magasinData.containsKey('image'))
        updateData['image'] = magasinData['image'] ?? '';

      // Si employes est fourni directement, l'utiliser
      if (magasinData.containsKey('employes')) {
        List<String> employes = [];
        if (magasinData['employes'] != null) {
          employes = List<String>.from(magasinData['employes']);
        }
        updateData['employes'] = employes;
        updateData['nombreEmployes'] = employes.length;
      }

      // Mettre à jour le document magasin
      await _magasinsCollection.doc(magasinId).update(updateData);

      // Execute funtion cloud
      await reportingService.triggerReportUpdate();

      // Déboguer la mise à jour
      print('Magasin mis à jour avec les données: $updateData');

      // Gérer les ajouts et suppressions d'employés si spécifiés explicitement
      if ((userIdsToAdd != null && userIdsToAdd.isNotEmpty) ||
          (userIdsToRemove != null && userIdsToRemove.isNotEmpty)) {
        await _updateEmployeesMagasinReferences(
            magasinId, userIdsToAdd ?? [], userIdsToRemove ?? []);
      }
    } catch (e) {
      print('Erreur lors de la mise à jour du magasin: $e');
      throw e;
    }
  }

  DocumentReference getMagasinRef(String magasinId) {
    return _magasinsCollection.doc(magasinId);
  }

  /// Désactiver un magasin (ne pas le supprimer)
  Future<void> desactiverMagasin(String magasinId) async {
    try {
      // Récupérer le magasin pour avoir la liste des employés
      final magasinDoc = await _magasinsCollection.doc(magasinId).get();

      if (!magasinDoc.exists) {
        throw Exception('Magasin non trouvé');
      }

      final data = magasinDoc.data() as Map<String, dynamic>;
      final List<String> employes = List<String>.from(data['employes'] ?? []);

      // Désactiver le magasin
      await _magasinsCollection.doc(magasinId).update({
        'actif': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Execute funtion cloud
      await reportingService.triggerReportUpdate();

      // Supprimer ce magasin des références des employés
      if (employes.isNotEmpty) {
        await _updateEmployeesMagasinReferences(magasinId, [], employes);
      }
    } catch (e) {
      print('Erreur lors de la désactivation du magasin: $e');
      throw e;
    }
  }

  /// Mettre à jour les références de magasin pour les employés
  Future<void> _updateEmployeesMagasinReferences(String magasinId,
      List<String> userIdsToAdd, List<String> userIdsToRemove) async {
    final batch = FirebaseFirestore.instance.batch();

    try {
      // Ajouter le magasin aux utilisateurs à ajouter
      for (final userId in userIdsToAdd) {
        final userRef = _usersCollection.doc(userId);
        final userDoc = await userRef.get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          List<String> magasins = List<String>.from(userData['magasins'] ?? []);

          if (!magasins.contains(magasinId)) {
            magasins.add(magasinId);
            batch.update(userRef, {
              'magasins': magasins,
              'isAffectedToMagasin': true,
              'currentMagasinId': magasinId,
            });
          }
        }
      }

      // Supprimer le magasin des utilisateurs à retirer
      for (final userId in userIdsToRemove) {
        final userRef = _usersCollection.doc(userId);
        final userDoc = await userRef.get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          List<String> magasins = List<String>.from(userData['magasins'] ?? []);

          if (magasins.contains(magasinId)) {
            magasins.remove(magasinId);

            Map<String, dynamic> updateFields = {
              'magasins': magasins,
              'isAffectedToMagasin': magasins.isNotEmpty,
            };

            // Si l'utilisateur n'a plus de magasins ou si le magasin courant est celui retiré
            if (userData.containsKey('currentMagasinId') &&
                userData['currentMagasinId'] == magasinId) {
              if (magasins.isEmpty) {
                // Supprimer le champ si plus de magasins
                updateFields['currentMagasinId'] = FieldValue.delete();
              } else {
                // Sinon, définir le dernier magasin comme courant
                updateFields['currentMagasinId'] = magasins.last;
              }
            }

            batch.update(userRef, updateFields);
          }
        }
      }

      // Mettre à jour la liste des employés du magasin
      if (userIdsToAdd.isNotEmpty || userIdsToRemove.isNotEmpty) {
        final magasinDoc = await _magasinsCollection.doc(magasinId).get();

        if (magasinDoc.exists) {
          final magasinData = magasinDoc.data() as Map<String, dynamic>;
          List<String> currentEmployes =
              List<String>.from(magasinData['employes'] ?? []);

          // Ajouter les nouveaux employés
          for (final userId in userIdsToAdd) {
            if (!currentEmployes.contains(userId)) {
              currentEmployes.add(userId);
            }
          }

          // Supprimer les employés à retirer
          currentEmployes
              .removeWhere((userId) => userIdsToRemove.contains(userId));

          // Mettre à jour le document du magasin
          batch.update(_magasinsCollection.doc(magasinId), {
            'employes': currentEmployes,
            'nombreEmployes': currentEmployes.length,
          });
        }
      }

      // Exécuter toutes les mises à jour en une seule opération
      await batch.commit();
      print('Références utilisateurs mises à jour avec succès');
    } catch (e) {
      print('Erreur lors de la mise à jour des références: $e');
      throw e;
    }
  }
}