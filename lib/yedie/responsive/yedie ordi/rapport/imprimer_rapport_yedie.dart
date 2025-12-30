import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ImprimerPdfRapportYedie extends StatefulWidget {
  const ImprimerPdfRapportYedie({
    super.key,
    required this.rapportData,
    required this.periode,
    required this.entrepotNom,
    required this.entrepriseNom,
    this.title = 'Rapport de Stock - Entrepôt de Stockage',
    this.logoPath,
  });

  final Map<String, dynamic> rapportData;
  final DateTimeRange periode;
  final String entrepotNom;
  final String entrepriseNom;
  final String title;
  final String? logoPath;

  @override
  State<ImprimerPdfRapportYedie> createState() =>
      _ImprimerPdfRapportYedieState();
}

class _ImprimerPdfRapportYedieState extends State<ImprimerPdfRapportYedie> {
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Vérification initiale des données
    _verifierDonnees();
  }

  // Vérification des données de rapport pour s'assurer qu'elles sont complètes
  Future<void> _verifierDonnees() async {
    setState(() => _isLoading = true);

    try {
      // Vérifications de base des données
      if (widget.rapportData['tableauMouvements'] == null ||
          (widget.rapportData['tableauMouvements'] as List).isEmpty) {
        throw Exception('Ce rapport ne contient aucun mouvement de stock.');
      }

      // Vérification des informations produit
      if (widget.rapportData['infosProduit'] == null) {
        throw Exception('Informations du produit manquantes.');
      }

      // Vérification des informations entreprise et entrepôt
      if (widget.rapportData['entreprise'] == null) {
        throw Exception('Informations de l\'entreprise manquantes.');
      }

      if (widget.rapportData['entrepot'] == null) {
        throw Exception('Informations de l\'entrepôt manquantes.');
      }

      // Vérification de l'existence du logo seulement si nécessaire
      if (widget.logoPath != null) {
        try {
          await rootBundle.load(widget.logoPath!);
          print('Logo chargé: ${widget.logoPath}');
        } catch (e) {
          print('Logo non disponible (${widget.logoPath}): $e');
          // Continuer sans logo
        }
      }

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erreur lors de la préparation du PDF: ${e.toString()}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.green[700],
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Préparation du document...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              'Erreur',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red[700]),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Retour'),
            ),
          ],
        ),
      );
    }

    return PdfPreview(
      build: (format) => _generatePdf(format, widget.title),
      pdfFileName:
          'rapport_stockage_${widget.rapportData['infosProduit']['nom']}_${DateFormat('yyyy-MM-dd').format(widget.periode.start)}.pdf',
      canChangeOrientation: false,
      canChangePageFormat: false,
      canDebug: false,
      loadingWidget: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Génération du PDF en cours...'),
          ],
        ),
      ),
      maxPageWidth: 700,
      actions: [
        PdfPreviewAction(
          icon: const Icon(Icons.save),
          onPressed: (BuildContext context, LayoutCallback build,
              PdfPageFormat pageFormat) async {
            final bytes = await build(pageFormat);
            final produitNom =
                widget.rapportData['infosProduit']['nom'] ?? 'produit';
            final dateDebut =
                DateFormat('yyyy-MM-dd').format(widget.periode.start);
            await Printing.sharePdf(
                bytes: bytes,
                filename: 'rapport_stockage_${produitNom}_$dateDebut.pdf');
          },
        ),
      ],
      onError: (context, error) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Impossible de générer le PDF',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red[700]),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Retour'),
            ),
          ],
        );
      },
    );
  }

  Future<Uint8List> _generatePdf(PdfPageFormat format, String title) async {
    final pdf = pw.Document(version: PdfVersion.pdf_1_5, compress: true);

    try {
      print(
          'Début de génération du PDF pour rapport entrepôt de stockage Yedie');

      // Formatage des dates
      final String dateDebut =
          DateFormat('dd/MM/yyyy').format(widget.periode.start);
      final String dateFin =
          DateFormat('dd/MM/yyyy').format(widget.periode.end);
      final String dateGeneration =
          DateFormat('dd/MM/yyyy à HH:mm').format(DateTime.now());

      // Formatteur pour les nombres
      final formatNombre = NumberFormat("#,##0.##", "fr_FR");

      // Récupération des données
      final infosProduit =
          Map<String, dynamic>.from(widget.rapportData['infosProduit']);
      final entrepriseInfo =
          Map<String, dynamic>.from(widget.rapportData['entreprise']);
      final entrepotInfo =
          Map<String, dynamic>.from(widget.rapportData['entrepot']);
      final List<Map<String, dynamic>> mouvements =
          List<Map<String, dynamic>>.from(
              widget.rapportData['tableauMouvements']);

      // Chargement du logo de manière sécurisée
      pw.MemoryImage? logoImage;
      if (widget.logoPath != null) {
        try {
          print('Tentative de chargement du logo: ${widget.logoPath}');
          final ByteData logoData = await rootBundle.load(widget.logoPath!);
          final Uint8List logoBytes = logoData.buffer.asUint8List();
          logoImage = pw.MemoryImage(logoBytes);
          print('Logo chargé avec succès');
        } catch (e) {
          print('Erreur lors du chargement du logo: $e');
          // Continuer sans logo
        }
      }

      // Calcul des totaux
      num totalEntrees = 0;
      num totalSorties = 0;
      num totalAjustements = 0;
      num totalOperations = 0;
      num valeurTotaleSorties = 0;
      num stockInitial =
          mouvements.isNotEmpty ? mouvements.first['stockDebut'] ?? 0 : 0;
      num stockFinal =
          mouvements.isNotEmpty ? mouvements.last['stockFin'] ?? 0 : 0;
      num mouvementNetTotal = 0;

      for (var mouvement in mouvements) {
        totalEntrees += mouvement['entrees'] ?? 0;
        totalSorties += mouvement['sorties'] ?? 0;
        totalAjustements += mouvement['ajustements'] ?? 0;
        totalOperations += mouvement['nombreOperations'] ?? 0;
        mouvementNetTotal += mouvement['mouvementNet'] ?? 0;

        // Calculer la valeur des sorties
        final details = mouvement['details'] ?? {};
        if (details['sortiesDetails'] != null) {
          final sortiesDetails = details['sortiesDetails'] as List;
          for (var sortie in sortiesDetails) {
            final quantite = sortie['quantite'] ?? 0;
            final prixUnitaire = sortie['prixUnitaire'] ?? 0;
            valeurTotaleSorties += quantite * prixUnitaire;
          }
        }
      }

      // Génération des pages
      pdf.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(20),
          build: (context) => [
            // En-tête avec logo
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                // Logo et détails du rapport
                pw.Row(
                  children: [
                    // Logo de l'entrepôt (si disponible)
                    if (logoImage != null)
                      pw.Container(
                        width: 60,
                        height: 60,
                        margin: const pw.EdgeInsets.only(right: 15),
                        child: pw.Image(logoImage),
                      ),
                    // Titre et informations
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          "RAPPORT DE STOCK",
                          style: pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.green800,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Entrepôt de Stockage",
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.green600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Date et détails
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      "Généré le: $dateGeneration",
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      "Période: $dateDebut - $dateFin",
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      "Entrepôt: ${widget.entrepotNom}",
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      "Entreprise: ${widget.entrepriseNom}",
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            // Informations du produit et de l'entreprise
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.green50,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                border: pw.Border.all(color: PdfColors.green200),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    "INFORMATIONS DU PRODUIT ET DE L'ENTREPRISE",
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.green900,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "Nom du produit:",
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              infosProduit['nom'] ?? 'Non spécifié',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "Catégorie:",
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              infosProduit['categorie'] ?? 'Non spécifié',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "Stock actuel:",
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              '${formatNombre.format(infosProduit['stockActuel'] ?? 0)} ${infosProduit['unite'] ?? ''}',
                              style: pw.TextStyle(
                                fontSize: 12,
                                color: (infosProduit['stockActuel'] ?? 0) <=
                                        (infosProduit['seuilAlerte'] ?? 0)
                                    ? PdfColors.red
                                    : PdfColors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "Entreprise:",
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              entrepriseInfo['nom'] ?? 'Non spécifié',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "Entrepôt:",
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              entrepotInfo['nom'] ?? 'Non spécifié',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "Seuil d'alerte:",
                              style: pw.TextStyle(
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              '${formatNombre.format(infosProduit['seuilAlerte'] ?? 0)} ${infosProduit['unite'] ?? ''}',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (infosProduit['marque'] != null ||
                      infosProduit['modele'] != null) ...[
                    pw.SizedBox(height: 8),
                    pw.Row(
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                "Marque/Modèle:",
                                style: pw.TextStyle(
                                  fontSize: 12,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.Text(
                                '${infosProduit['marque'] ?? ''} ${infosProduit['modele'] ?? ''}'
                                        .trim()
                                        .isEmpty
                                    ? 'Non spécifié'
                                    : '${infosProduit['marque'] ?? ''} ${infosProduit['modele'] ?? ''}'
                                        .trim(),
                                style: const pw.TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        pw.Expanded(child: pw.Container()), // Espace vide
                        pw.Expanded(child: pw.Container()), // Espace vide
                      ],
                    ),
                  ],
                ],
              ),
            ),

            pw.SizedBox(height: 20),

            // Résumé des totaux adapté pour entrepôt de stockage
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                border: pw.Border.all(color: PdfColors.blue200),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    "RÉSUMÉ DE LA PÉRIODE - STOCKAGE",
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          children: [
                            pw.Text(
                              "Stock Initial",
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 11),
                            ),
                            pw.Text(
                              '${formatNombre.format(stockInitial)} ${infosProduit['unite'] ?? ''}',
                              style: const pw.TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          children: [
                            pw.Text(
                              "Total Entrées",
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 11),
                            ),
                            pw.Text(
                              '${formatNombre.format(totalEntrees)} ${infosProduit['unite'] ?? ''}',
                              style: pw.TextStyle(
                                  fontSize: 11, color: PdfColors.green),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          children: [
                            pw.Text(
                              "Total Sorties",
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 11),
                            ),
                            pw.Text(
                              '${formatNombre.format(totalSorties)} ${infosProduit['unite'] ?? ''}',
                              style: pw.TextStyle(
                                  fontSize: 11, color: PdfColors.red),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          children: [
                            pw.Text(
                              "Ajustements",
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 11),
                            ),
                            pw.Text(
                              '${formatNombre.format(totalAjustements)} ${infosProduit['unite'] ?? ''}',
                              style: pw.TextStyle(
                                  fontSize: 11,
                                  color: totalAjustements >= 0
                                      ? PdfColors.green
                                      : PdfColors.red),
                            ),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          children: [
                            pw.Text(
                              "Stock Final",
                              style: pw.TextStyle(
                                  fontWeight: pw.FontWeight.bold, fontSize: 11),
                            ),
                            pw.Text(
                              '${formatNombre.format(stockFinal)} ${infosProduit['unite'] ?? ''}',
                              style: pw.TextStyle(
                                fontSize: 11,
                                fontWeight: pw.FontWeight.bold,
                                color: stockFinal <=
                                        (infosProduit['seuilAlerte'] ?? 0)
                                    ? PdfColors.red
                                    : PdfColors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 8),
                  pw.Divider(),
                  pw.SizedBox(height: 5),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      pw.Column(
                        children: [
                          pw.Text(
                            "Mouvement Net",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 12),
                          ),
                          pw.Text(
                            '${formatNombre.format(mouvementNetTotal)} ${infosProduit['unite'] ?? ''}',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: mouvementNetTotal >= 0
                                  ? PdfColors.green
                                  : PdfColors.red,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        children: [
                          pw.Text(
                            "Total Opérations",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 12),
                          ),
                          pw.Text(
                            '${totalOperations.toInt()}',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        children: [
                          pw.Text(
                            "Valeur Sorties",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 12),
                          ),
                          pw.Text(
                            '${NumberFormat('#,##0', 'fr_FR').format(valeurTotaleSorties)} FCFA',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue700,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        children: [
                          pw.Text(
                            "Nombre de Jours",
                            style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold, fontSize: 12),
                          ),
                          pw.Text(
                            '${mouvements.length}',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 20),
          ],
        ),
      );

      // Ajout du tableau des mouvements quotidiens
      pdf.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(20),
          build: (context) => [
            // Titre du tableau
            pw.Container(
              color: PdfColors.green50,
              padding:
                  const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              child: pw.Text(
                'DÉTAIL DES MOUVEMENTS QUOTIDIENS - STOCKAGE',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green900,
                ),
              ),
            ),

            pw.SizedBox(height: 10),

            // En-têtes de colonnes
            pw.Container(
              decoration: const pw.BoxDecoration(
                color: PdfColors.green100,
                border: pw.Border(
                  bottom: pw.BorderSide(width: 1, color: PdfColors.green400),
                ),
              ),
              padding:
                  const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Date',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Stock Initial',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Entrées',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Sorties',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Ajustements',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Mouvement\nNet',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Nb\nOpérations',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Stock Final',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Lig
            // Lignes de données
            ...mouvements.map((mouvement) {
              final date = mouvement['date'] as DateTime;
              final stockDebut = mouvement['stockDebut'] ?? 0;
              final entrees = mouvement['entrees'] ?? 0;
              final sorties = mouvement['sorties'] ?? 0;
              final ajustements = mouvement['ajustements'] ?? 0;
              final mouvementNet = mouvement['mouvementNet'] ?? 0;
              final nombreOperations = mouvement['nombreOperations'] ?? 0;
              final stockFin = mouvement['stockFin'] ?? 0;
              final isWeekend = date.weekday == DateTime.saturday ||
                  date.weekday == DateTime.sunday;

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: isWeekend ? PdfColors.grey50 : PdfColors.white,
                  border: const pw.Border(
                    bottom: pw.BorderSide(width: 0.5, color: PdfColors.grey300),
                  ),
                ),
                padding:
                    const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 2,
                      child: pw.Column(
                        children: [
                          pw.Text(
                            DateFormat('dd/MM/yyyy').format(date),
                            textAlign: pw.TextAlign.center,
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                          pw.Text(
                            DateFormat('EEEE', 'fr_FR').format(date),
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.grey600,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${formatNombre.format(stockDebut)}\n${infosProduit['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${formatNombre.format(entrees)}\n${infosProduit['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 9,
                          color: entrees > 0
                              ? PdfColors.green700
                              : PdfColors.black,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${formatNombre.format(sorties)}\n${infosProduit['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 9,
                          color:
                              sorties > 0 ? PdfColors.red700 : PdfColors.black,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${formatNombre.format(ajustements)}\n${infosProduit['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 9,
                          color: ajustements > 0
                              ? PdfColors.green700
                              : ajustements < 0
                                  ? PdfColors.red700
                                  : PdfColors.black,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${formatNombre.format(mouvementNet)}\nNet',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: mouvementNet > 0
                              ? PdfColors.green700
                              : mouvementNet < 0
                                  ? PdfColors.red700
                                  : PdfColors.black,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${nombreOperations.toInt()}\nOps',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 9,
                          color: nombreOperations > 0
                              ? PdfColors.blue700
                              : PdfColors.black,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${formatNombre.format(stockFin)}\n${infosProduit['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: stockFin <= (infosProduit['seuilAlerte'] ?? 0)
                              ? PdfColors.red700
                              : PdfColors.black,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),

            pw.SizedBox(height: 20),

            // Ligne de pied avec les totaux
            pw.Container(
              decoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
                border: pw.Border(
                  top: pw.BorderSide(width: 2, color: PdfColors.green400),
                ),
              ),
              padding:
                  const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'TOTAUX',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                        color: PdfColors.green900,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${formatNombre.format(stockInitial)}\n${infosProduit['unite'] ?? ''}',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${formatNombre.format(totalEntrees)}\n${infosProduit['unite'] ?? ''}',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green700,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${formatNombre.format(totalSorties)}\n${infosProduit['unite'] ?? ''}',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.red700,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${formatNombre.format(totalAjustements)}\n${infosProduit['unite'] ?? ''}',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: totalAjustements >= 0
                            ? PdfColors.green700
                            : PdfColors.red700,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${formatNombre.format(mouvementNetTotal)}\nNet',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: mouvementNetTotal >= 0
                            ? PdfColors.green700
                            : PdfColors.red700,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${totalOperations.toInt()}\nOps',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue700,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '${formatNombre.format(stockFinal)}\n${infosProduit['unite'] ?? ''}',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: stockFinal <= (infosProduit['seuilAlerte'] ?? 0)
                            ? PdfColors.red700
                            : PdfColors.black,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 30),

            // Pied de page avec informations adaptées pour entrepôt de stockage
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
              ),
              child: pw.Column(
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            "Responsable Entrepôt:",
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 30),
                          pw.Container(
                            width: 150,
                            height: 1,
                            color: PdfColors.grey400,
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            "Signature et cachet",
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.grey600,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            "Entreprise Partenaire:",
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 30),
                          pw.Container(
                            width: 150,
                            height: 1,
                            color: PdfColors.grey400,
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            "${widget.entrepriseNom}",
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.grey600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 20),
                  pw.Center(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          "Rapport généré automatiquement - Système de Gestion de Stock Yedie",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey600,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Produit: ${infosProduit['nom']} - Entreprise: ${widget.entrepriseNom} - $dateGeneration",
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey500,
                          ),
                        ),
                        if (valeurTotaleSorties > 0) ...[
                          pw.SizedBox(height: 5),
                          pw.Text(
                            "Valeur totale des sorties: ${NumberFormat('#,##0', 'fr_FR').format(valeurTotaleSorties)} FCFA",
                            style: pw.TextStyle(
                              fontSize: 11,
                              color: PdfColors.blue700,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                        if (logoImage != null) ...[
                          pw.SizedBox(height: 15),
                          pw.Container(
                            width: 40,
                            height: 40,
                            child: pw.Image(logoImage),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      print('PDF de rapport Yedie généré avec succès');
      return pdf.save();
    } catch (e, stack) {
      print('Erreur détaillée lors de la génération du PDF Yedie: $e');
      print('Stack trace: $stack');

      // Créer un PDF d'erreur simple pour ne pas planter l'application
      final pdfError = pw.Document();
      pdfError.addPage(
        pw.Page(
          build: (context) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text('Erreur lors de la génération du rapport PDF Yedie',
                    style: pw.TextStyle(fontSize: 20, color: PdfColors.red)),
                pw.SizedBox(height: 20),
                pw.Text(e.toString(),
                    style: const pw.TextStyle(color: PdfColors.red700)),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Contactez le support technique avec ces informations',
                  style: const pw.TextStyle(
                      fontSize: 12, color: PdfColors.grey700),
                  textAlign: pw.TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
      return pdfError.save();
    }
  }
}
