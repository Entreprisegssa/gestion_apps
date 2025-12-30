import 'dart:ui' as ui;
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/com%20un/functions/image_saver.dart';
import 'package:gestion_apps/variable/couleur.dart';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:universal_platform/universal_platform.dart';
import 'package:url_launcher/url_launcher.dart';

class LoyaltyCardGeneratorMobile {
  // Clé globale pour capturer la carte en image
  final GlobalKey _cardKey = GlobalKey();

  // Dimensions standard d'une carte de visite (en mm, converti en pixels)
  // Dimension standard internationale: 85.6mm x 54mm (format carte bancaire)
  static const double cardWidthMM = 85.6;
  static const double cardHeightMM = 54.0;

  // Conversion approximative de mm en pixels (à 300 DPI)
  static const double mmToPixelFactor = 11.811; // 300 DPI / 25.4 mm/inch

  // Dimensions en pixels pour l'affichage
  static double get cardWidthPx => cardWidthMM * mmToPixelFactor;
  static double get cardHeightPx => cardHeightMM * mmToPixelFactor;

  // Couleurs disponibles pour la personnalisation
  final List<Color> availableColors = [
    AppColors.vert,
    AppColors.orange,
    Colors.blue,
    Colors.purple,
    Colors.red.shade700,
    Colors.amber.shade800,
    Colors.teal,
    Colors.indigo,
  ];

  // Méthode pour afficher le générateur de carte avec bottom sheet
  void showLoyaltyCardGenerator(BuildContext context, Client client) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return LoyaltyCardEditor(
          client: client,
          cardKey: _cardKey,
        );
      },
    );
  }
}

class LoyaltyCardEditor extends StatefulWidget {
  final Client client;
  final GlobalKey cardKey;

  const LoyaltyCardEditor({
    Key? key,
    required this.client,
    required this.cardKey,
  }) : super(key: key);

  @override
  State<LoyaltyCardEditor> createState() => _LoyaltyCardEditorState();
}

class _LoyaltyCardEditorState extends State<LoyaltyCardEditor>
    with SingleTickerProviderStateMixin {
  // Animation
  late AnimationController _animationController;
  late Animation<double> _animation;

  // État
  Color _selectedColor = AppColors.vert;
  bool _isGenerating = false;
  bool _showFront = true;
  String _cardNumber = '';

  // Contrôleurs pour les champs personnalisables
  final TextEditingController _titleController =
      TextEditingController(text: 'CARTE DE FIDÉLITÉ');
  final TextEditingController _subtitleController =
      TextEditingController(text: 'Client Premium');
  final TextEditingController _pointsController =
      TextEditingController(text: '0');

  // Contrôleur pour le bottom sheet
  final DraggableScrollableController _dragController =
      DraggableScrollableController();

  @override
  void initState() {
    super.initState();

    // Configuration de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    // Démarrer l'animation
    _animationController.forward();

    // Générer un numéro de carte fictif
    _generateCardNumber();

    // Définir les points en fonction du nombre d'achats du client
    _pointsController.text = widget.client.nombreAchats.toString();

    // Initialiser la position du bottom sheet
    Future.delayed(Duration(milliseconds: 100), () {
      if (_dragController.isAttached) {
        _dragController.animateTo(
          0.65,
          duration: Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _titleController.dispose();
    _subtitleController.dispose();
    _pointsController.dispose();
    _dragController.dispose();
    super.dispose();
  }

  // Générer un numéro de carte aléatoire
  void _generateCardNumber() {
    final clientId = widget.client.idClient ?? '';
    final prefix = '7526';

    // Utiliser l'ID client ou générer une partie aléatoire
    final middlePart = clientId.isNotEmpty && clientId.length >= 8
        ? clientId
            .substring(0, 8)
            .replaceAll(RegExp(r'[^0-9]'), '0')
            .padRight(8, '0')
        : '${DateTime.now().millisecondsSinceEpoch ~/ 1000}'
            .padRight(8, '0')
            .substring(0, 8);

    // Dernier ensemble de chiffres
    final lastPart = '${widget.client.nombreAchats}'.padLeft(4, '0');

    _cardNumber = '$prefix $middlePart $lastPart';
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      Navigator.of(context).pop();
    });
  } // Capturer la carte comme image

  Future<Uint8List?> _captureCard() async {
    try {
      setState(() {
        _isGenerating = true;
      });

      // Trouver le RenderRepaintBoundary
      RenderRepaintBoundary boundary = widget.cardKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;

      // Capturer l'image avec une résolution suffisante
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);

      setState(() {
        _isGenerating = false;
      });

      return byteData?.buffer.asUint8List();
    } catch (e) {
      setState(() {
        _isGenerating = false;
      });
      print('Erreur lors de la capture: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la génération de la carte: $e'),
          backgroundColor: Colors.red,
        ),
      );
      return null;
    }
  }

  // Fonction pour partager la carte
  Future<void> _shareCard() async {
    final frontImageData = await _captureCard();
    if (frontImageData == null) return;

    setState(() {
      _isGenerating = true;
    });

    try {
      // Basculer vers l'arrière pour capturer le verso
      setState(() {
        _showFront = false;
      });
      await Future.delayed(const Duration(milliseconds: 100));
      final backImageData = await _captureCard() ?? frontImageData;

      // Revenir à l'état initial
      setState(() {
        _showFront = true;
      });

      // Afficher les options de partage en bottom sheet
      _showSharingOptions(frontImageData, backImageData);
    } catch (e) {
      print('Erreur lors du partage: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  // Fonction pour montrer les options de partage
  void _showSharingOptions(Uint8List frontImage, Uint8List backImage) {
    if (mounted) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (BuildContext context) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 5,
                  margin: EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                const Text(
                  'Partager la carte',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildSharingOption(
                      icon: Icons.save,
                      color: Colors.blue,
                      label: 'Enregistrer',
                      onTap: () async {
                        Navigator.pop(context);
                        await _saveToGallery(frontImage, backImage);
                      },
                    ),
                    _buildSharingOption(
                      icon: Icons.share,
                      color: Colors.green,
                      label: 'Partager',
                      onTap: () async {
                        Navigator.pop(context);
                        await _shareImages(frontImage, backImage);
                      },
                    ),
                    _buildSharingOption(
                      icon: Icons.picture_as_pdf,
                      color: Colors.red,
                      label: 'PDF',
                      onTap: () async {
                        Navigator.pop(context);
                        await _savePDF(frontImage, backImage);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade200,
                    foregroundColor: Colors.black87,
                    minimumSize: Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text('Annuler'),
                ),
              ],
            ),
          );
        },
      );
    }
  }

  // Widget pour une option de partage
  Widget _buildSharingOption({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.98,
      controller: _dragController,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Column(
            children: [
              // En-tête avec poignée de glissement
              Container(
                padding: EdgeInsets.symmetric(vertical: 16),
                width: double.infinity,
                alignment: Alignment.center,
                child: Column(
                  children: [
                    // Poignée de glissement
                    Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Carte de Fidélité - ${widget.client.nomClient}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _selectedColor,
                      ),
                    ),
                  ],
                ),
              ),

              Divider(height: 1),

              // Contenu principal
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.zero,
                  children: [
                    // Aperçu de la carte (recto/verso)
                    _buildCardPreview(),

                    // Panneau de personnalisation
                    _buildCustomizationPanel(),
                  ],
                ),
              ),

              // Bouton d'action principal
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: _isGenerating ? null : _shareCard,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedColor,
                      foregroundColor: Colors.white,
                      minimumSize: Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isGenerating
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Partager la carte',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  } // Fonction de sauvegarde dans la galerie

  // Fonction de sauvegarde dans la galerie
  Future<void> _saveToGallery(Uint8List frontImage, Uint8List backImage) async {
    try {
      setState(() {
        _isGenerating = true;
      });

      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final clientName = widget.client.nomClient.replaceAll(' ', '_');

      // Sous-dossier pour les cartes
      final subFolder = 'gestion_apps/CartesFidelite';

      // Sauvegarder la face avant
      final frontFileName =
          'Carte_Fidelite_${clientName}_face_avant_$timestamp.png';
      final frontImagePath = await ImageSaverUtil.saveImage(
        imageBytes: frontImage,
        fileName: frontFileName,
        subFolder: subFolder,
      );

      // Sauvegarder la face arrière
      final backFileName =
          'Carte_Fidelite_${clientName}_face_arriere_$timestamp.png';
      final backImagePath = await ImageSaverUtil.saveImage(
        imageBytes: backImage,
        fileName: backFileName,
        subFolder: subFolder,
      );

      setState(() {
        _isGenerating = false;
      });

      // Message de succès
      String message = '';
      String? location;

      if (frontImagePath != null) {
        if (frontImagePath == 'downloaded') {
          message = 'Images sauvegardées dans vos téléchargements';
        } else {
          final file = File(frontImagePath);
          location = file.parent.path;
          message = 'Images sauvegardées dans ${location.split('/').last}';
        }
      } else {
        message = 'Images sauvegardées';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: EdgeInsets.only(bottom: 16, left: 16, right: 16),
          action: location != null
              ? SnackBarAction(
                  label: 'OUVRIR',
                  textColor: Colors.white,
                  onPressed: () {
                    ImageSaverUtil.openFolder(frontImagePath!);
                  },
                )
              : null,
        ),
      );
    } catch (e) {
      setState(() {
        _isGenerating = false;
      });
      print('Erreur lors de la sauvegarde: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la sauvegarde: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: EdgeInsets.only(bottom: 16, left: 16, right: 16),
        ),
      );
    }
  }

  // Fonction de partage d'images
  Future<void> _shareImages(Uint8List frontImage, Uint8List backImage) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final clientName = widget.client.nomClient.replaceAll(' ', '_');

      // Créer des fichiers temporaires
      final tempDir = await getTemporaryDirectory();

      final frontFile = File('${tempDir.path}/carte_avant_$timestamp.png');
      await frontFile.writeAsBytes(frontImage);

      final backFile = File('${tempDir.path}/carte_arriere_$timestamp.png');
      await backFile.writeAsBytes(backImage);

      // Partager les fichiers
      await Share.shareXFiles(
        [XFile(frontFile.path), XFile(backFile.path)],
        text: 'Carte de fidélité pour ${widget.client.nomClient}',
        subject: 'Carte de fidélité',
      );
    } catch (e) {
      print('Erreur lors du partage: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du partage: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Fonction de sauvegarde en PDF
  Future<void> _savePDF(Uint8List frontImage, Uint8List backImage) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final clientName = widget.client.nomClient.replaceAll(' ', '_');

      // Générer un PDF avec recto-verso
      final pdf = pw.Document();
      final frontImagePdf = pw.MemoryImage(frontImage);
      final backImagePdf = pw.MemoryImage(backImage);

      // Ajouter les deux faces dans le PDF
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text('Face avant',
                    style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 10),
                pw.Center(child: pw.Image(frontImagePdf)),
                pw.SizedBox(height: 20),
                pw.Text('Face arrière',
                    style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 10),
                pw.Center(child: pw.Image(backImagePdf)),
              ],
            );
          },
        ),
      );

      // Générer les bytes du PDF
      final pdfBytes = await pdf.save();

      // Sur mobile, utiliser path_provider + share
      final pdfFile = File(
          '${(await getTemporaryDirectory()).path}/carte_fidelite_$timestamp.pdf');
      await pdfFile.writeAsBytes(Uint8List.fromList(pdfBytes));

      await Share.shareXFiles(
        [XFile(pdfFile.path)],
        text: 'Carte de fidélité PDF pour ${widget.client.nomClient}',
        subject: 'Carte de fidélité PDF',
      );
    } catch (e) {
      print('Erreur lors de la génération du PDF: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la génération du PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Demander les permissions de stockage
  Future<bool> _requestStoragePermission() async {
    // Pour Android 13 et plus récent (API 33+)
    if (await Permission.photos.request().isGranted) {
      return true;
    }

    // Pour les anciennes versions d'Android
    if (await Permission.storage.request().isGranted) {
      return true;
    }

    return false;
  }

  // Widget pour l'aperçu de la carte
  Widget _buildCardPreview() {
    return Container(
      padding: EdgeInsets.all(20),
      color: Colors.grey.shade50,
      child: Column(
        children: [
          // Indication face avant/arrière
          Text(
            _showFront ? 'FACE AVANT' : 'FACE ARRIÈRE',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _selectedColor,
            ),
          ),
          SizedBox(height: 20),

          // Carte avec effet d'ombre
          GestureDetector(
            onTap: () {
              setState(() {
                _showFront = !_showFront;
              });
            },
            child: Container(
              width: double.infinity,
              height: MediaQuery.of(context).size.width *
                  0.63, // Respect du ratio carte
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    spreadRadius: 1,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: RepaintBoundary(
                key: widget.cardKey,
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: 400),
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                    return ScaleTransition(scale: animation, child: child);
                  },
                  child: _showFront ? _buildCardFront() : _buildCardBack(),
                ),
              ),
            ),
          ),

          SizedBox(height: 16),

          // Instructions pour retourner
          Container(
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.touch_app, color: Colors.blue, size: 16),
                SizedBox(width: 8),
                Text(
                  'Touchez la carte pour la retourner',
                  style: TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 16),

          // Bouton pour basculer
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _showFront = !_showFront;
              });
            },
            icon: Icon(Icons.flip, size: 16),
            label: Text(_showFront ? 'Voir le verso' : 'Voir le recto'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _selectedColor,
              side: BorderSide(color: _selectedColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour le panneau de personnalisation
  Widget _buildCustomizationPanel() {
    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre de la section
          Text(
            'PERSONNALISER',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
              letterSpacing: 1.2,
            ),
          ),

          SizedBox(height: 20),

          // Sélection de couleurs
          Text(
            'Couleur de la carte',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 15,
            ),
          ),
          SizedBox(height: 12),

          // Palette de couleurs en grille
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final color in LoyaltyCardGeneratorMobile().availableColors)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color;
                    });
                  },
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _selectedColor == color
                            ? Colors.white
                            : Colors.transparent,
                        width: 2,
                      ),
                      boxShadow: [
                        if (_selectedColor == color)
                          BoxShadow(
                            color: color.withOpacity(0.4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                      ],
                    ),
                    child: _selectedColor == color
                        ? Icon(Icons.check, color: Colors.white, size: 24)
                        : null,
                  ),
                ),
            ],
          ),

          SizedBox(height: 24),

          // Champs de texte personnalisables
          _buildTextField(
            controller: _titleController,
            label: 'Titre de la carte',
            icon: Icons.title,
          ),

          SizedBox(height: 16),

          _buildTextField(
            controller: _subtitleController,
            label: 'Sous-titre',
            icon: Icons.subtitles,
          ),

          SizedBox(height: 16),

          _buildTextField(
            controller: _pointsController,
            label: 'Points de fidélité',
            icon: Icons.star,
            keyboardType: TextInputType.number,
          ),

          SizedBox(height: 24),

          // Informations client
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informations client',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade800,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 12),
                _buildInfoRow('Numéro de carte:', _cardNumber),
                _buildInfoRow('Client:', widget.client.nomClient),
                _buildInfoRow('Contact:', widget.client.contact),
                _buildInfoRow(
                    'Achats réalisés:', '${widget.client.nombreAchats}'),
              ],
            ),
          ),

          // Espace en bas pour permettre de faire défiler sous le bouton
          SizedBox(height: 80),
        ],
      ),
    );
  }

  // Widget pour les champs de texte
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _selectedColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _selectedColor, width: 2),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      keyboardType: keyboardType,
      onChanged: (value) {
        setState(() {});
      },
    );
  }

  // Widget pour les lignes d'information
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
              fontSize: 13,
            ),
          ),
          SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Face avant de la carte
  Widget _buildCardFront() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        color: _selectedColor,
        child: Stack(
          children: [
            // Motif décoratif
            Positioned(
              top: -20,
              right: -20,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -10,
              left: -30,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Contenu de la carte
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo et nom de l'entreprise
                  Row(
                    children: [
                      // Logo
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          image: DecorationImage(
                            image: AssetImage('assets/images/logo.png'),
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Nom de l'entreprise
                      const Expanded(
                        child: Text(
                          'apps GESTION',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Titre de la carte
                  Center(
                    child: Text(
                      _titleController.text.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),

                  // Sous-titre
                  Center(
                    child: Text(
                      _subtitleController.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 10,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Nom du client
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.client.nomClient.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Numéro de la carte
                  Center(
                    child: Text(
                      _cardNumber,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 10,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Face arrière de la carte
  Widget _buildCardBack() {
    final points = int.tryParse(_pointsController.text) ?? 0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        color: Colors.white,
        child: Column(
          children: [
            // Bande colorée en haut
            Container(
              height: 30,
              color: _selectedColor,
              child: Center(
                child: Text(
                  'apps GESTION',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Points de fidélité
                    Text(
                      'POINTS DE FIDÉLITÉ',
                      style: TextStyle(
                        color: _selectedColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Nombre de points
                    Text(
                      '$points',
                      style: TextStyle(
                        color: _selectedColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Barre de progression
                    Container(
                      height: 10,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: points >= 100 ? 1.0 : points / 100,
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedColor,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Texte explicatif
                    Text(
                      '100 points = 1 achat gratuit',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Pied de carte
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              width: double.infinity,
              color: Colors.grey.shade200,
              child: Column(
                children: [
                  // Date d'émission
                  Text(
                    'Émise le: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontSize: 8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  // Contact
                  Text(
                    'Contact: ${widget.client.contact}',
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      fontSize: 8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
