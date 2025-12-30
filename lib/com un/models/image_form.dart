import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/functions/get_image.dart';

class ImageForm extends StatefulWidget {
  final String? initialImage;
  final Function(String?)? onImageSelected;
  final String label;
  final double width;
  final double height;
  final BorderRadius borderRadius;
  final Color backgroundColor;
  final Color borderColor;

  const ImageForm({
    Key? key,
    this.initialImage,
    this.onImageSelected,
    this.label = 'Image produit',
    this.width = 180,
    this.height = 180,
    this.borderRadius = const BorderRadius.all(Radius.circular(8.0)),
    this.backgroundColor = Colors.white,
    this.borderColor = const Color(0xFFEEEEEE),
  }) : super(key: key);

  @override
  _ImageFormState createState() => _ImageFormState();
}

class _ImageFormState extends State<ImageForm> {
  String? _currentImage;
  bool _isLoading = true;
  final ImageHandler _imageHandler = ImageHandler();

  @override
  void initState() {
    super.initState();
    _initializeImage();
  }

  @override
  void didUpdateWidget(ImageForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialImage != widget.initialImage) {
      _initializeImage();
    }
  }

  void _initializeImage() {
    setState(() {
      _isLoading = true;
    });

    // Log pour le débogage
    print(
        "📸 Initialisation de l'image: ${widget.initialImage != null ? (widget.initialImage!.length > 50 ? widget.initialImage!.substring(0, 50) + '...' : widget.initialImage) : 'null'}");

    // Simplement définir l'image courante avec l'image initiale
    // L'affichage sera géré dans le widget de construction
    setState(() {
      _currentImage = widget.initialImage;
      _isLoading = false;
    });
  }

  Future<void> _pickImage() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Utiliser la méthode pickImage() de ImageHandler
      String? imageBase64 = await _imageHandler.pickImage();

      if (imageBase64 != null) {
        print(
            "📸 Nouvelle image sélectionnée (${imageBase64.length} caractères)");

        setState(() {
          _currentImage = imageBase64;
          _isLoading = false;
        });

        // Notifier le parent du changement
        if (widget.onImageSelected != null) {
          widget.onImageSelected!(imageBase64);
        }
      } else {
        print("📸 Aucune nouvelle image sélectionnée");
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print("❌ Erreur lors de la sélection d'image: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: widget.borderRadius,
              border: Border.all(
                color: widget.borderColor,
                width: 1.0,
              ),
            ),
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(),
                  )
                : _buildImageContent(),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          widget.label,
          style: TextStyle(
            color: Colors.black54,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildImageContent() {
    if (_currentImage == null || _currentImage!.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.camera_alt,
              size: 70,
              color: Colors.grey[300],
            ),
          ],
        ),
      );
    }

    try {
      // Déterminer le type d'image
      if (_currentImage!.startsWith('http')) {
        // C'est une URL
        print("🖼️ Affichage d'une image depuis URL");
        return ClipRRect(
          borderRadius: widget.borderRadius,
          child: _imageHandler.displayImageFromUrl(
            _currentImage,
            width: widget.width,
            height: widget.height,
            fit: BoxFit.cover,
          ),
        );
      } else if (_currentImage!.startsWith('data:image/') ||
          _currentImage!.startsWith('/9j/')) {
        // C'est une image en base64
        print("🖼️ Affichage d'une image en base64");
        // Enlever le préfixe 'data:image/png;base64,' s'il existe
        String base64String = _currentImage!;
        if (base64String.contains(',')) {
          base64String = base64String.split(',')[1];
        }

        return ClipRRect(
          borderRadius: widget.borderRadius,
          child: _imageHandler.displayImageFromBase64(
            base64String,
            width: widget.width,
            height: widget.height,
            fit: BoxFit.cover,
          ),
        );
      } else if (_currentImage!.startsWith('/')) {
        // C'est probablement un chemin de fichier local
        print("🖼️ Affichage d'une image depuis un chemin local");
        return ClipRRect(
          borderRadius: widget.borderRadius,
          child: _imageHandler.displayImageFromPath(
            _currentImage,
            width: widget.width,
            height: widget.height,
            fit: BoxFit.cover,
          ),
        );
      } else {
        // Format inconnu, essayer base64 par défaut
        print("🖼️ Tentative d'affichage avec format inconnu");
        return ClipRRect(
          borderRadius: widget.borderRadius,
          child: _imageHandler.displayImageFromBase64(
            _currentImage,
            width: widget.width,
            height: widget.height,
            fit: BoxFit.cover,
          ),
        );
      }
    } catch (e) {
      print("❌ Erreur lors de l'affichage de l'image: $e");
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 50,
              color: Colors.red[300],
            ),
            SizedBox(height: 8),
            Text(
              "Erreur d'image",
              style: TextStyle(
                color: Colors.red[300],
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }
  }
}
