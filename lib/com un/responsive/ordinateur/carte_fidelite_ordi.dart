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

class LoyaltyCardGeneratorOrdi {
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

  // Méthode pour afficher le générateur de carte
  void showLoyaltyCardDialog(BuildContext context, Client client) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: LoyaltyCardEditor(
            client: client,
            cardKey: _cardKey,
          ),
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
  }

  @override
  void dispose() {
    _animationController.dispose();
    _titleController.dispose();
    _subtitleController.dispose();
    _pointsController.dispose();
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
  }

  // Capturer la carte comme image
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

  // Nouvelle fonction simplifiée pour gérer le partage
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

      // Afficher la prévisualisation avec les trois boutons
      _showCardPreview(frontImageData, backImageData);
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

  // Nouvelle fonction simplifiée de prévisualisation avec trois boutons
  // Nouvelle fonction simplifiée de prévisualisation avec trois boutons
  void _showCardPreview(Uint8List frontImage, Uint8List backImage) {
    // Constantes pour les dimensions de la carte
    const cardWidthMM = 85.6;
    const cardHeightMM = 54.0;
    final cardRatio = cardWidthMM / cardHeightMM;

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          // Variable pour suivre quelle face est affichée
          bool _previewShowFront = true;

          return StatefulBuilder(builder: (context, setState) {
            // Obtenir les dimensions de l'écran
            final screenSize = MediaQuery.of(context).size;
            final screenWidth = screenSize.width;
            final screenHeight = screenSize.height;

            // Limiter la largeur à 90% de l'écran
            final maxWidth = screenWidth * 0.9;
            // Limiter la hauteur à 60% de l'écran
            final maxHeight = screenHeight * 0.6;

            // Calculer la taille optimale en respectant le ratio
            double displayWidth = maxWidth;
            double displayHeight = displayWidth / cardRatio;

            // Si la hauteur calculée dépasse la hauteur maximale, ajuster
            if (displayHeight > maxHeight) {
              displayHeight = maxHeight;
              displayWidth = displayHeight * cardRatio;
            }

            return Dialog(
              insetPadding: const EdgeInsets.all(16),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: screenWidth * 0.95,
                  maxHeight: screenHeight * 0.95,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppBar(
                      title: Text(
                        _previewShowFront
                            ? 'Prévisualisation - Face avant'
                            : 'Prévisualisation - Face arrière',
                        style: const TextStyle(fontSize: 16),
                      ),
                      automaticallyImplyLeading: false,
                      actions: [
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Image avec animation de transition
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _previewShowFront = !_previewShowFront;
                                  });
                                },
                                child: Container(
                                  width: displayWidth,
                                  height: displayHeight,
                                  decoration: BoxDecoration(
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 500),
                                    transitionBuilder: (Widget child,
                                        Animation<double> animation) {
                                      return ScaleTransition(
                                          scale: animation, child: child);
                                    },
                                    child: _previewShowFront
                                        ? Image.memory(
                                            frontImage,
                                            key: const ValueKey('front'),
                                            fit: BoxFit.contain,
                                          )
                                        : Image.memory(
                                            backImage,
                                            key: const ValueKey('back'),
                                            fit: BoxFit.contain,
                                          ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Instructions pour retourner la carte
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: Colors.blue.withOpacity(0.3)),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.touch_app,
                                      color: Colors.blue,
                                      size: 16,
                                    ),
                                    SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Touchez la carte pour la retourner',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.blue,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Bouton pour basculer entre recto/verso
                              ElevatedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _previewShowFront = !_previewShowFront;
                                  });
                                },
                                icon: const Icon(
                                  Icons.flip,
                                  size: 18,
                                ),
                                label: Text(
                                  _previewShowFront
                                      ? 'Voir le verso'
                                      : 'Voir le recto',
                                  style: const TextStyle(fontSize: 13),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // BOUTONS CONDITIONNELS SELON LA PLATEFORME
                              if (UniversalPlatform.isWindows)
                                // Sur Windows, seulement le bouton Enregistrer
                                _buildActionButton(
                                  icon: Icons.save,
                                  label: 'Enregistrer',
                                  color: Colors.green,
                                  onPressed: () async {
                                    await _saveCardImages(
                                        frontImage, backImage, context);
                                    if (context.mounted) Navigator.pop(context);
                                  },
                                )
                              else
                                // Sur Android/iOS/autres, afficher les deux boutons
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildActionButton(
                                      icon: Icons.save,
                                      label: 'Enregistrer',
                                      color: Colors.green,
                                      onPressed: () async {
                                        await _saveCardImages(
                                            frontImage, backImage, context);
                                        if (context.mounted)
                                          Navigator.pop(context);
                                      },
                                    ),

                                    // Bouton Partager amélioré visuellement
                                    Container(
                                      decoration: BoxDecoration(
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.blue.withOpacity(0.3),
                                            blurRadius: 8,
                                            offset: Offset(0, 2),
                                          )
                                        ],
                                      ),
                                      child: _buildActionButton(
                                        icon: Icons.share,
                                        label: 'Partager',
                                        color: Colors.orange.shade700,
                                        onPressed: () async {
                                          await _shareCardImages(
                                              frontImage, backImage, context);
                                          if (context.mounted)
                                            Navigator.pop(context);
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          });
        },
      );
    }
  }

  // Bouton d'action standard
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18, color: Colors.white),
      label: Text(
        label,
        style: const TextStyle(fontSize: 13, color: Colors.white),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
      ),
    );
  }

  // FONCTION 1: ENREGISTRER SUR TOUTES PLATEFORMES
  Future<void> _saveCardImages(
      Uint8List frontImage, Uint8List backImage, BuildContext context) async {
    try {
      setState(() {
        _isGenerating = true;
      });

      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final clientName = widget.client.nomClient.replaceAll(' ', '_');

      // Générer un PDF avec recto-verso (garder votre code PDF existant)
      final pdf = pw.Document();
      final frontImagePdf = pw.MemoryImage(frontImage);
      final backImagePdf = pw.MemoryImage(backImage);

      // Ajouter les deux faces dans le PDF (garder votre code PDF existant)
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

      // Montrer une indication de progression
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enregistrement en cours...'),
            duration: Duration(seconds: 1),
          ),
        );
      }

      // Créer le sous-dossier pour les cartes
      final subFolder = 'gestion_apps/CartesFidelite';

      // Enregistrer les images avec notre utilitaire multiplateforme
      final frontFileName =
          'Carte_Fidelite_${clientName}_face_avant_$timestamp.png';
      final backFileName =
          'Carte_Fidelite_${clientName}_face_arriere_$timestamp.png';
      final pdfFileName = 'Carte_Fidelite_${clientName}_$timestamp.pdf';

      // Sauvegarder les fichiers
      final frontImagePath = await ImageSaverUtil.saveImage(
        imageBytes: frontImage,
        fileName: frontFileName,
        subFolder: subFolder,
      );

      final backImagePath = await ImageSaverUtil.saveImage(
        imageBytes: backImage,
        fileName: backFileName,
        subFolder: subFolder,
      );

      // Sauvegarder le PDF
      final pdfPath = await ImageSaverUtil.saveImage(
        imageBytes: Uint8List.fromList(pdfBytes),
        fileName: pdfFileName,
        subFolder: subFolder,
      );

      // Message de succès avec le chemin où les fichiers ont été enregistrés
      if (context.mounted) {
        String savePath = '';

        if (frontImagePath != null && frontImagePath != 'downloaded') {
          // Extraire le dossier du chemin complet
          final file = File(frontImagePath);
          savePath = file.parent.path;
        } else if (frontImagePath == 'downloaded') {
          savePath = 'dans vos téléchargements';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Les images et le PDF ont été enregistrés $savePath'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
            action: frontImagePath != null && frontImagePath != 'downloaded'
                ? SnackBarAction(
                    label: 'OUVRIR',
                    textColor: Colors.white,
                    onPressed: () async {
                      await ImageSaverUtil.openFolder(frontImagePath);
                    },
                  )
                : null,
          ),
        );
      }
    } catch (e) {
      print('Erreur lors de l\'enregistrement: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'enregistrement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  // FONCTION PARTAGE - Approche simplifiée et universelle
  Future<void> _shareCardImages(
      Uint8List frontImage, Uint8List backImage, BuildContext context) async {
    try {
      setState(() {
        _isGenerating = true;
      });

      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final clientName = widget.client.nomClient.replaceAll(' ', '_');

      // Générer un PDF contenant les deux faces
      final pdf = pw.Document();
      final frontImagePdf = pw.MemoryImage(frontImage);
      final backImagePdf = pw.MemoryImage(backImage);

      // Page avec les deux faces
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

      // Approche unifiée pour toutes les plateformes
      if (context.mounted) {
        // Créer des fichiers temporaires indépendamment de la plateforme
        List<XFile> filesToShare = [];
        Directory? tempDir;

        try {
          // Sur mobile et desktop, utiliser un dossier temporaire
          if (!UniversalPlatform.isWeb) {
            tempDir = await getTemporaryDirectory();

            // Enregistrer l'image de face avant
            final frontFile =
                File('${tempDir.path}/carte_avant_$timestamp.png');
            await frontFile.writeAsBytes(frontImage);
            filesToShare.add(XFile(frontFile.path, mimeType: 'image/png'));

            // Enregistrer l'image de face arrière
            final backFile =
                File('${tempDir.path}/carte_arriere_$timestamp.png');
            await backFile.writeAsBytes(backImage);
            filesToShare.add(XFile(backFile.path, mimeType: 'image/png'));

            // Enregistrer le PDF
            final pdfFile =
                File('${tempDir.path}/carte_fidelite_$timestamp.pdf');
            await pdfFile.writeAsBytes(Uint8List.fromList(pdfBytes));
            filesToShare.add(XFile(pdfFile.path, mimeType: 'application/pdf'));
          }

          // Afficher les options de partage
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (BuildContext context) {
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Partager la carte',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    Divider(height: 1, thickness: 1, color: Colors.grey[200]),

                    // Sur mobile, partager via le système natif
                    if (UniversalPlatform.isAndroid || UniversalPlatform.isIOS)
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.share, color: Colors.blue[700]),
                        ),
                        title: const Text('Partager via des applications'),
                        subtitle: const Text('Messages, Email, WhatsApp, etc.'),
                        onTap: () async {
                          Navigator.pop(context);
                          await Share.shareXFiles(
                            filesToShare,
                            text:
                                'Carte de fidélité de ${widget.client.nomClient}',
                            subject: 'Carte de fidélité',
                          );
                        },
                      ),

                    // Sur Web, télécharger les fichiers
                    if (UniversalPlatform.isWeb)
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.download, color: Colors.blue[700]),
                        ),
                        title: const Text('Télécharger les fichiers'),
                        subtitle: const Text('Pour partage manuel'),
                        onTap: () async {
                          Navigator.pop(context);

                          // Télécharger les fichiers séquentiellement
                          await FileSaver.instance.saveFile(
                            name: 'carte_fidelite_${clientName}_face_avant.png',
                            bytes: frontImage,
                            ext: 'png',
                          );

                          await Future.delayed(
                              const Duration(milliseconds: 100));

                          await FileSaver.instance.saveFile(
                            name:
                                'carte_fidelite_${clientName}_face_arriere.png',
                            bytes: backImage,
                            ext: 'png',
                          );

                          await Future.delayed(
                              const Duration(milliseconds: 100));

                          await FileSaver.instance.saveFile(
                            name: 'carte_fidelite_${clientName}.pdf',
                            bytes: Uint8List.fromList(pdfBytes),
                            ext: 'pdf',
                          );

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Fichiers téléchargés avec succès'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                      ),

                    // Sur Desktop, options spécifiques
                    if (!UniversalPlatform.isWeb &&
                        !UniversalPlatform.isAndroid &&
                        !UniversalPlatform.isIOS) ...[
                      // Email
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.email, color: Colors.blue[700]),
                        ),
                        title: const Text('Email'),
                        subtitle: const Text('Ouvrir votre client email'),
                        onTap: () async {
                          Navigator.pop(context);
                          final emailUri = Uri.parse(
                              'mailto:?subject=Carte de fidélité&body=Veuillez trouver ci-joint la carte de fidélité de ${widget.client.nomClient}.');
                          if (await canLaunchUrl(emailUri)) {
                            await launchUrl(emailUri);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Veuillez joindre les fichiers manuellement'),
                                backgroundColor: Colors.blue,
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Aucun client email configuré'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        },
                      ),

                      // WhatsApp
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.message, color: Colors.green[700]),
                        ),
                        title: const Text('WhatsApp'),
                        subtitle: const Text('Ouvrir WhatsApp'),
                        onTap: () async {
                          Navigator.pop(context);
                          try {
                            // Version Desktop
                            final whatsappUri = Uri.parse('whatsapp://');
                            if (await canLaunchUrl(whatsappUri)) {
                              await launchUrl(whatsappUri);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Veuillez joindre les fichiers manuellement dans WhatsApp'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } else {
                              // Version Web
                              final webWhatsapp =
                                  Uri.parse('https://web.whatsapp.com/');
                              if (await canLaunchUrl(webWhatsapp)) {
                                await launchUrl(webWhatsapp);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Veuillez joindre les fichiers manuellement dans WhatsApp Web'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              } else {
                                throw Exception(
                                    'Impossible d\'ouvrir WhatsApp');
                              }
                            }
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('WhatsApp n\'est pas disponible'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        },
                      ),

                      // Ouvrir le dossier
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.amber[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.folder, color: Colors.amber[700]),
                        ),
                        title: const Text('Ouvrir le dossier'),
                        subtitle: const Text('Voir les fichiers enregistrés'),
                        onTap: () async {
                          Navigator.pop(context);
                          if (tempDir != null) {
                            final uri = Uri.file(tempDir.path);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Impossible d\'ouvrir le dossier'),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Bouton Annuler
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey[300]!),
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Annuler'),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        } catch (e) {
          print('Erreur lors de la préparation du partage: $e');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur lors de la préparation du partage: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('Erreur globale de partage: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du partage: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  // Obtenir le chemin du dossier de téléchargement
  String _getDefaultDownloadsPath() {
    if (UniversalPlatform.isWindows) {
      return '${Platform.environment['USERPROFILE']}\\Downloads';
    } else if (UniversalPlatform.isMacOS) {
      return '${Platform.environment['HOME']}/Downloads';
    } else if (UniversalPlatform.isLinux) {
      return '${Platform.environment['HOME']}/Downloads';
    } else {
      return '/Downloads'; // Valeur par défaut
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

  // Retourner la carte (face avant/arrière)
  void _flipCard() {
    setState(() {
      _showFront = !_showFront;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: SizeTransition(
        sizeFactor: _animation,
        axis: Axis.horizontal,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.8,
          height: MediaQuery.of(context).size.height * 0.85,
          constraints: BoxConstraints(
            maxWidth: 1000,
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: Column(
            children: [
              // En-tête
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _selectedColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.card_membership,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Carte de Fidélité - ${widget.client.nomClient}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: _closePanel,
                    ),
                  ],
                ),
              ),

              // Corps (aperçu et options)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Partie gauche - Aperçu de la carte
                    Expanded(
                      flex: 3,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        color: Colors.grey.shade100,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Titre de la section
                            Text(
                              _showFront ? 'FACE AVANT' : 'FACE ARRIÈRE',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: _selectedColor,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Aperçu de la carte
                            GestureDetector(
                              onTap: _flipCard,
                              child: RepaintBoundary(
                                key: widget.cardKey,
                                child: Container(
                                  width: LoyaltyCardGeneratorOrdi.cardWidthPx *
                                      0.4,
                                  height:
                                      LoyaltyCardGeneratorOrdi.cardHeightPx *
                                          0.4,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 500),
                                    transitionBuilder: (Widget child,
                                        Animation<double> animation) {
                                      return ScaleTransition(
                                          scale: animation, child: child);
                                    },
                                    child: _showFront
                                        ? _buildCardFront()
                                        : _buildCardBack(),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Instructions pour retourner
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.blue.withOpacity(0.3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(
                                    Icons.touch_app,
                                    color: Colors.blue,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Taper sur la carte pour la retourner',
                                    style: TextStyle(
                                      color: Colors.blue,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Bouton principal: Partager/Sauvegarder
                            ElevatedButton.icon(
                              onPressed: _isGenerating ? null : _shareCard,
                              icon: const Icon(
                                Icons.share,
                                color: Colors.white,
                              ),
                              label: const Text(
                                "Partager / Sauvegarder",
                                style: TextStyle(color: Colors.white),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Partie droite - Options de personnalisation (inchangée)
                    // ... Le reste du code pour la personnalisation
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        color: Colors.white,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Titre de la section
                              const Text(
                                'PERSONNALISER LA CARTE',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.gris,
                                ),
                              ),

                              const SizedBox(height: 24),

                              // Choix des couleurs
                              const Text(
                                'Couleur de la carte',
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.gris,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final color in LoyaltyCardGeneratorOrdi()
                                      .availableColors)
                                    GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedColor = color;
                                        });
                                      },
                                      child: Container(
                                        width: 36,
                                        height: 36,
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
                                                color: Colors.black
                                                    .withOpacity(0.3),
                                                blurRadius: 4,
                                                spreadRadius: 2,
                                              ),
                                          ],
                                        ),
                                        child: _selectedColor == color
                                            ? const Icon(
                                                Icons.check,
                                                color: Colors.white,
                                                size: 20,
                                              )
                                            : null,
                                      ),
                                    ),
                                ],
                              ),

                              const SizedBox(height: 24),

                              // Champ pour le titre
                              TextField(
                                controller: _titleController,
                                decoration: const InputDecoration(
                                  labelText: 'Titre de la carte',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                onChanged: (value) {
                                  setState(() {});
                                },
                              ),

                              const SizedBox(height: 16),

                              // Champ pour le sous-titre
                              TextField(
                                controller: _subtitleController,
                                decoration: const InputDecoration(
                                  labelText: 'Sous-titre',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                onChanged: (value) {
                                  setState(() {});
                                },
                              ),

                              const SizedBox(height: 16),

                              // Points de fidélité
                              TextField(
                                controller: _pointsController,
                                decoration: const InputDecoration(
                                  labelText: 'Points de fidélité',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                ),
                                keyboardType: TextInputType.number,
                                onChanged: (value) {
                                  setState(() {});
                                },
                              ),

                              const SizedBox(height: 24),

                              // Informations sur la carte
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.amber.shade200,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Informations sur la carte',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.gris,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _buildInfoRow(
                                      'Numéro de carte:',
                                      _cardNumber,
                                    ),
                                    _buildInfoRow(
                                      'Client:',
                                      widget.client.nomClient,
                                    ),
                                    _buildInfoRow(
                                      'Contact:',
                                      widget.client.contact,
                                    ),
                                    _buildInfoRow(
                                      'Achats réalisés:',
                                      '${widget.client.nombreAchats}',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Boutons d'action en bas
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      spreadRadius: 1,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _closePanel,
                      child: const Text(
                        'FERMER',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Méthodes pour construire la carte
  // ... (code pour _buildInfoRow, _buildCardFront, _buildCardBack)
  // Construire une ligne d'information
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.gris,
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
    // (code inchangé)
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
    // (code inchangé)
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
