import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart' if (dart.library.html) 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class ImageHandler {
  // Singleton pattern
  static final ImageHandler _instance = ImageHandler._internal();
  factory ImageHandler() => _instance;
  ImageHandler._internal();

  final ImagePicker _picker = ImagePicker();
  
  // Récupérer une image adaptée à la plateforme
  Future<String?> pickImage() async {
    // Sur desktop, utiliser FilePicker au lieu de ImagePicker
    if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      return await _pickImageDesktop();
    } 
    // Sur mobile et web, utiliser la galerie
    else {
      return await pickImageFromGallery();
    }
  }
  
  // Méthode spécifique pour desktop
  Future<String?> _pickImageDesktop() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );
      
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        
        // Si nous avons un chemin de plateforme (fichier local)
        if (file.path != null) {
          final File imageFile = File(file.path!);
          final bytes = await imageFile.readAsBytes();
          final String base64Image = base64Encode(bytes);
          
          // Enregistrer une copie si nécessaire
          try {
            await _saveImageLocally(XFile(file.path!));
          } catch (e) {
            debugPrint('Avertissement: Impossible d\'enregistrer localement: $e');
          }
          
          return base64Image;
        }
        // Si nous avons des bytes (web)
        else if (file.bytes != null) {
          final String base64Image = base64Encode(file.bytes!);
          return base64Image;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Erreur lors de la sélection d\'image desktop: $e');
      return null;
    }
  }

  // Récupérer une image depuis la galerie (mobile et web)
  Future<String?> pickImageFromGallery() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      
      if (pickedFile != null) {
        return await _processImage(pickedFile);
      }
      return null;
    } catch (e) {
      debugPrint('Erreur lors de la sélection d\'image: $e');
      return null;
    }
  }

  // Récupérer une image depuis la caméra (uniquement sur mobile)
  Future<String?> pickImageFromCamera() async {
    if (kIsWeb || Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      debugPrint('La capture par caméra n\'est pas supportée sur cette plateforme');
      return null;
    }
    
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      
      if (pickedFile != null) {
        return await _processImage(pickedFile);
      }
      return null;
    } catch (e) {
      debugPrint('Erreur lors de la prise de photo: $e');
      return null;
    }
  }

  // Traiter l'image et la convertir en base64 (multi-plateforme)
  Future<String> _processImage(XFile file) async {
    if (kIsWeb) {
      // Traitement pour le web
      final Uint8List bytes = await file.readAsBytes();
      final String base64Image = base64Encode(bytes);
      return base64Image;
    } else {
      // Traitement pour mobile/desktop
      final bytes = await file.readAsBytes();
      final String base64Image = base64Encode(bytes);
      
      // Enregistrer localement seulement sur mobile/desktop
      try {
        await _saveImageLocally(file);
      } catch (e) {
        debugPrint('Avertissement: Impossible d\'enregistrer localement: $e');
      }
      
      return base64Image;
    }
  }

  // Récupérer une image directement depuis le chemin de ressource (fonctionne sur toutes plateformes)
  Future<String?> getImageFromAsset(String assetPath) async {
    try {
      // Utilisez DefaultAssetBundle pour accéder aux ressources de l'application
       final ByteData data = await rootBundle.load(assetPath);
      final Uint8List bytes = data.buffer.asUint8List();
      final String base64Image = base64Encode(bytes);
      return base64Image;
    } catch (e) {
      debugPrint('Erreur lors de l\'accès à la ressource: $e');
      return null;
    }
  }

  // Enregistrer l'image localement (mobile/desktop uniquement)
  Future<String?> _saveImageLocally(XFile file) async {
    if (kIsWeb) return null;
    
    try {
      final Directory appDir = await getApplicationDocumentsDirectory();
      final String fileName = path.basename(file.path);
      final String filePath = '${appDir.path}/$fileName';
      
      // Copier le fichier dans le répertoire de l'application
      if (Platform.isAndroid || Platform.isIOS || Platform.isLinux || 
          Platform.isMacOS || Platform.isWindows) {
        await File(file.path).copy(filePath);
        return filePath;
      }
      
      return null;
    } catch (e) {
      debugPrint('Erreur lors de l\'enregistrement local: $e');
      return null;
    }
  }

  // Récupérer l'URL d'une image pour le web
  String? _getWebImageUrl(String base64String) {
    if (!kIsWeb) return null;
    
    try {
      final String dataUrl = 'data:image/png;base64,$base64String';
      return dataUrl;
    } catch (e) {
      debugPrint('Erreur lors de la création de l\'URL: $e');
      return null;
    }
  }
  
  // Afficher une image depuis une chaîne base64 (multi-plateforme)
  Widget displayImageFromBase64(String? base64String, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (base64String == null || base64String.isEmpty) {
      return _getPlaceholderImage(width, height);
    }
    
    try {
      if (kIsWeb) {
        // Pour le web, utiliser une URL de données
        final imageUrl = _getWebImageUrl(base64String);
        if (imageUrl != null) {
          return Image.network(
            imageUrl,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (context, error, stackTrace) {
              return _getPlaceholderImage(width, height);
            },
          );
        } else {
          return _getPlaceholderImage(width, height);
        }
      } else {
        // Pour mobile/desktop, utiliser Image.memory
        return Image.memory(
          base64Decode(base64String),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) {
            return _getPlaceholderImage(width, height);
          },
        );
      }
    } catch (e) {
      debugPrint('Erreur d\'affichage: $e');
      return _getPlaceholderImage(width, height);
    }
  }

  // Afficher une image depuis un chemin local (non-web uniquement)
  Widget displayImageFromPath(String? imagePath, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (imagePath == null || imagePath.isEmpty || kIsWeb) {
      return _getPlaceholderImage(width, height);
    }
    
    try {
      return Image.file(
        File(imagePath),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return _getPlaceholderImage(width, height);
        },
      );
    } catch (e) {
      debugPrint('Erreur d\'affichage depuis le chemin: $e');
      return _getPlaceholderImage(width, height);
    }
  }

  // Afficher une image depuis une ressource (assets)
  Widget displayImageFromAsset(String assetPath, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    try {
      return Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return _getPlaceholderImage(width, height);
        },
      );
    } catch (e) {
      debugPrint('Erreur d\'affichage depuis la ressource: $e');
      return _getPlaceholderImage(width, height);
    }
  }

  // Afficher une image depuis une URL (fonctionne sur toutes les plateformes)
  Widget displayImageFromUrl(String? imageUrl, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return _getPlaceholderImage(width, height);
    }
    
    try {
      return Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return _getPlaceholderImage(width, height);
        },
      );
    } catch (e) {
      debugPrint('Erreur d\'affichage depuis l\'URL: $e');
      return _getPlaceholderImage(width, height);
    }
  }

  // Image placeholder en cas d'erreur (multi-plateforme)
  Widget _getPlaceholderImage(double? width, double? height) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: Icon(
        Icons.image,
        color: Colors.grey[600],
        size: (width != null && height != null) ? min(width, height) * 0.5 : 50,
      ),
    );
  }
  
  // Utilitaire pour obtenir le min de deux nombres
  double min(double a, double b) => a < b ? a : b;
}