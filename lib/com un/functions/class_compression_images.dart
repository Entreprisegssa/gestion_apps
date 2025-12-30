// Classe utilitaire pour gérer la compression d'images et les conversions base64
import 'dart:convert';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path_util;
import 'package:path_provider/path_provider.dart';

class ImageCompressor {
  // Compresse et convertit une image en base64 vers un fichier
  static Future<File> compressAndGetFile(String base64Image, String filename) async {
    try {
      // Créer un répertoire temporaire
      final Directory tempDir = await getTemporaryDirectory(); 
      final String tempPath = tempDir.path;
      final File tempFile = File('$tempPath/$filename');
      
      // Convertir base64 en bytes
      List<int> imageBytes;
      
      // Extraire la partie base64 si c'est un data URI
      if (base64Image.startsWith('data:image/')) {
        final String base64Str = base64Image.split(',')[1];
        imageBytes = base64.decode(base64Str);
      } else if (base64Image.startsWith('/9j/')) {
        // Format base64 JPEG sans préfixe
        imageBytes = base64.decode(base64Image);
      } else {
        throw Exception('Format d\'image non reconnu');
      }
      
      // Écrire les bytes dans le fichier temporaire
      await tempFile.writeAsBytes(imageBytes);
      
      // Compresser l'image si nécessaire (optionnel)
      // Vous pouvez utiliser des packages comme flutter_image_compress
      
      return tempFile;
    } catch (e) {
      print('Erreur lors de la compression de l\'image: $e');
      rethrow;
    }
  }
}

// Fonction améliorée pour uploader une image
Future<String> uploadProductImage(
    BuildContext context, String imagePath, String productName) async {
  try {
    // 1. Vérifier que le chemin d'image n'est pas vide
    if (imagePath.isEmpty) {
      print("🚫 Chemin d'image vide");
      return '';
    }

    // 2. Afficher un SnackBar pour informer l'utilisateur
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Upload de l\'image en cours...'),
        duration: Duration(seconds: 2),
      ),
    );

    // 3. Si c'est déjà une URL, la retourner directement
    if (imagePath.startsWith('http')) {
      print("✅ Image déjà en ligne: $imagePath");
      return imagePath;
    }

    // 4. Créer une référence au fichier local
    final File imageFile = File(imagePath);

    // 5. Vérifier que le fichier existe
    if (!await imageFile.exists()) {
      print("🚫 Le fichier image n'existe pas: $imagePath");
      return '';
    }

    // 6. Obtenir la taille du fichier avec gestion d'erreur
    int fileSize = 0;
    try {
      fileSize = await imageFile.length();
      print("📊 Taille du fichier: ${(fileSize / 1024).toStringAsFixed(2)} KB");
    } catch (e) {
      print("⚠️ Erreur lors de la lecture de la taille du fichier: $e");
      // Continuer malgré l'erreur
    }

    // 7. Créer un nom de fichier unique avec un timestamp
    final fileName =
        'produit_${DateTime.now().millisecondsSinceEpoch}${path_util.extension(imagePath) != '' ? path_util.extension(imagePath) : '.jpg'}';
    print("📄 Nom du fichier: $fileName");

    // 8. Créer la référence Firebase Storage
    final storageRef =
        FirebaseStorage.instance.ref().child('produits/$fileName');
    print("📁 Chemin de stockage: produits/$fileName");

    // 9. Démarrer l'upload avec gestion d'erreur renforcée
    print("⏫ Début de l'upload...");
    late final UploadTask uploadTask;
    try {
      uploadTask = storageRef.putFile(imageFile);
    } catch (e) {
      print("❌ Erreur lors de l'initialisation de l'upload: $e");
      return '';
    }

    // 10. Suivre la progression
    try {
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        print("📈 Progression: ${(progress * 100).toStringAsFixed(1)}%");
      });
    } catch (e) {
      print("⚠️ Impossible de suivre la progression: $e");
      // Continuer malgré l'erreur
    }

    // 11. Attendre la fin de l'upload avec timeout
    TaskSnapshot snapshot;
    try {
      snapshot = await uploadTask.timeout(const Duration(minutes: 2));
      print("✅ Upload terminé");
    } catch (e) {
      print("❌ Timeout ou erreur lors de l'upload: $e");
      return '';
    }

    // 12. Obtenir l'URL de téléchargement
    String downloadURL = '';
    try {
      downloadURL = await storageRef.getDownloadURL();
      print("🔗 URL obtenue: $downloadURL");
    } catch (e) {
      print("❌ Erreur lors de l'obtention de l'URL: $e");
      return '';
    }

    // 13. Informer l'utilisateur du succès
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image uploadée avec succès'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }

    return downloadURL;
  } catch (e) {
    // 14. Gérer les erreurs et informer l'utilisateur
    print("❌ ERREUR UPLOAD: $e");

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'upload: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }

    return '';
  }
}