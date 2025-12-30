import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:file_saver/file_saver.dart';
import 'package:universal_platform/universal_platform.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ImageSaverUtil {
  // Enregistre une image sur n'importe quelle plateforme et retourne le chemin où elle a été sauvée
  static Future<String?> saveImage({
    required Uint8List imageBytes,
    required String fileName,
    String? subFolder,
  }) async {
    try {
      // Sur le Web, utiliser FileSaver
      if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: fileName,
          bytes: imageBytes,
          ext: 'png',
        );
        return 'downloaded';
      }
      
      // Sur Android/iOS, tenter de sauvegarder dans un dossier d'images accessible
      if (UniversalPlatform.isAndroid || UniversalPlatform.isIOS) {
        // Vérifier les permissions
        await _checkPermissions();
        
        // Sur Android, enregistrer dans Pictures
        if (UniversalPlatform.isAndroid) {
          return await _saveAndroidImage(imageBytes, fileName, subFolder);
        }
        // Sur iOS, enregistrer dans le répertoire des documents
        else if (UniversalPlatform.isIOS) {
          return await _saveIOSImage(imageBytes, fileName, subFolder);
        }
      }
      
      // Sur Windows/macOS/Linux, sauvegarder dans les téléchargements
      return await _saveDesktopImage(imageBytes, fileName, subFolder);
    } catch (e) {
      print('Erreur dans ImageSaverUtil.saveImage: $e');
      // En cas d'erreur, sauvegarder dans un répertoire temporaire
      try {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/$fileName');
        await file.writeAsBytes(imageBytes);
        return file.path;
      } catch (e2) {
        print('Erreur lors de la sauvegarde dans le répertoire temporaire: $e2');
        return null;
      }
    }
  }

  // Vérifier les permissions selon la plateforme
  static Future<void> _checkPermissions() async {
    if (UniversalPlatform.isAndroid) {
      // Pour Android 13+ (API 33+)
      if (await Permission.photos.request().isGranted) {
        return;
      }
      // Pour les anciennes versions d'Android
      if (await Permission.storage.request().isGranted) {
        return;
      }
      throw Exception('Permission de stockage refusée');
    } 
    else if (UniversalPlatform.isIOS) {
      if (await Permission.photos.request().isGranted) {
        return;
      }
      throw Exception('Permission photos refusée');
    }
  }

  // Enregistrer sur Android
  static Future<String?> _saveAndroidImage(Uint8List imageBytes, String fileName, String? subFolder) async {
    try {
      // Essayer d'utiliser un chemin dans Pictures
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        // Créer un chemin vers Pictures
        final basePath = externalDir.path.split('/Android')[0];
        final picturesPath = '$basePath/Pictures';
        
        // Ajouter le sous-dossier si spécifié
        final savePath = subFolder != null 
            ? '$picturesPath/$subFolder'
            : picturesPath;
            
        // Créer le dossier s'il n'existe pas
        final saveDir = Directory(savePath);
        if (!await saveDir.exists()) {
          await saveDir.create(recursive: true);
        }
        
        // Enregistrer le fichier
        final file = File('$savePath/$fileName');
        await file.writeAsBytes(imageBytes);
        
        // Tenter de notifier la galerie
        try {
          const channel = MethodChannel('app_channel');
          await channel.invokeMethod('refreshGallery', {'path': file.path});
        } catch (e) {
          print('Notification galerie ignorée: $e');
          // Continuer même si la notification échoue
        }
        
        return file.path;
      }
    } catch (e) {
      print('Erreur sur Android: $e');
    }
    
    // En cas d'échec, revenir à Documents
    final docDir = await getApplicationDocumentsDirectory();
    final folderPath = subFolder != null 
        ? '${docDir.path}/$subFolder'
        : docDir.path;
        
    final saveDir = Directory(folderPath);
    if (!await saveDir.exists()) {
      await saveDir.create(recursive: true);
    }
    
    final file = File('$folderPath/$fileName');
    await file.writeAsBytes(imageBytes);
    return file.path;
  }

  // Enregistrer sur iOS
  static Future<String?> _saveIOSImage(Uint8List imageBytes, String fileName, String? subFolder) async {
    try {
      // Enregistrer d'abord dans Documents
      final docDir = await getApplicationDocumentsDirectory();
      final folderPath = subFolder != null 
          ? '${docDir.path}/$subFolder'
          : docDir.path;
          
      final saveDir = Directory(folderPath);
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }
      
      final file = File('$folderPath/$fileName');
      await file.writeAsBytes(imageBytes);
      
      // Tenter de l'ajouter à la galerie photos via un canal
      try {
        const channel = MethodChannel('app_channel');
        await channel.invokeMethod('saveToPhotos', {'path': file.path});
      } catch (e) {
        print('Notification photos iOS ignorée: $e');
        // Continuer même si la notification échoue
      }
      
      return file.path;
    } catch (e) {
      print('Erreur sur iOS: $e');
      
      // Fallback
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(imageBytes);
      return file.path;
    }
  }

  // Enregistrer sur Desktop (Windows/macOS/Linux)
  static Future<String?> _saveDesktopImage(Uint8List imageBytes, String fileName, String? subFolder) async {
    try {
      final downloadsPath = _getDefaultDownloadsPath();
      final folderPath = subFolder != null 
          ? '$downloadsPath/$subFolder'
          : downloadsPath;
          
      final saveDir = Directory(folderPath);
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }
      
      final filePath = '$folderPath/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(imageBytes);
      return filePath;
    } catch (e) {
      print('Erreur sur Desktop: $e');
      
      // Essayer avec FileSaver en cas d'échec
      try {
        await FileSaver.instance.saveFile(
          name: fileName,
          bytes: imageBytes,
          ext: 'png',
        );
        return 'downloaded';
      } catch (e2) {
        print('Erreur avec FileSaver: $e2');
        return null;
      }
    }
  }

  // Obtenir le chemin des téléchargements selon la plateforme
  static String _getDefaultDownloadsPath() {
    if (UniversalPlatform.isWindows) {
      return '${Platform.environment['USERPROFILE']}\\Downloads';
    } else if (UniversalPlatform.isMacOS) {
      return '${Platform.environment['HOME']}/Downloads';
    } else if (UniversalPlatform.isLinux) {
      return '${Platform.environment['HOME']}/Downloads';
    } else {
      return '/Downloads'; // Fallback
    }
  }

  // Ouvrir le dossier contenant un fichier
  static Future<bool> openFolder(String filePath) async {
    try {
      // Extraire le dossier du chemin de fichier
      final file = File(filePath);
      final directory = file.parent;
      
      final uri = Uri.file(directory.path);
      return await canLaunchUrl(uri) ? await launchUrl(uri) : false;
    } catch (e) {
      print('Erreur lors de l\'ouverture du dossier: $e');
      return false;
    }
  }
}