import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ImprimerPdfSortiesYedie extends StatefulWidget {
  const ImprimerPdfSortiesYedie({
    super.key,
    required this.sortie,
    this.title = 'Détails de la sortie',
    this.logoPath,
  });

  final SortieStockYedie sortie;
  final String title;
  final String? logoPath;

  @override
  State<ImprimerPdfSortiesYedie> createState() => _ImprimerPdfSortiesYedieState();
}

class _ImprimerPdfSortiesYedieState extends State<ImprimerPdfSortiesYedie> {
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Vérification initiale des données
    _verifierDonnees();
  }

  // Vérification des données de sortie pour s'assurer qu'elles sont complètes
  Future<void> _verifierDonnees() async {
    setState(() => _isLoading = true);

    try {
      // Vérifications de base des données
      if (widget.sortie.produits.isEmpty) {
        throw Exception('Cette sortie ne contient aucun produit.');
      }

      // Vérification de la date
      if (widget.sortie.dateSortie == null) {
        throw Exception('Date de sortie invalide.');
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
        backgroundColor: Colors.orange[700],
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
      pdfFileName: 'sortie_${widget.sortie.codeSortie}.pdf',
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
            await Printing.sharePdf(
                bytes: bytes, filename: 'sortie_${widget.sortie.codeSortie}.pdf');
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
      print('Début de génération du PDF pour sortie ${widget.sortie.codeSortie}');

      // Formatage de la date
      final String date = DateFormat('dd/MM/yyyy à HH:mm').format(widget.sortie.dateSortie.toDate());
      print('Date formatée: $date');

      // Formatteur pour les nombres
      final formatNombre = NumberFormat("#,##0.00", "fr_FR");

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

      // Génération des pages
      pdf.addPage(
        pw.Page(
          pageFormat: format,
          build: (context) {
            print('Construction de la page PDF');

            return pw.Padding(
              padding: const pw.EdgeInsets.all(8.0),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // En-tête avec logo
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      // Logo et détails de la sortie
                      pw.Row(
                        children: [
                          // Logo de l'entreprise (si disponible)
                          if (logoImage != null)
                            pw.Container(
                              width: 60,
                              height: 60,
                              margin: const pw.EdgeInsets.only(right: 15),
                              child: pw.Image(logoImage),
                            ),
                          // Titre et numéro de sortie
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                "BON DE SORTIE",
                                style: pw.TextStyle(
                                  fontSize: 24,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.orange800,
                                ),
                              ),
                              pw.SizedBox(height: 5),
                              pw.Text(
                                "Code: ${widget.sortie.codeSortie}",
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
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
                            "Date: $date",
                            style: const pw.TextStyle(
                              fontSize: 14,
                            ),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            "Saisi par: ${widget.sortie.saisiePar ?? 'Non spécifié'}",
                            style: const pw.TextStyle(
                              fontSize: 14,
                            ),
                          ),
                          pw.Text(
                            "Type: ${widget.sortie.typeSortie}",
                            style: const pw.TextStyle(
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  pw.SizedBox(height: 20),

                  // Informations de la sortie
                  pw.Container(
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.orange50,
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                      border: pw.Border.all(color: PdfColors.orange200),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          "INFORMATIONS DE LA SORTIE",
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.orange900,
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
                                    "Entreprise destinataire:",
                                    style: pw.TextStyle(
                                      fontSize: 12,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                  pw.Text(
                                    widget.sortie.nomEntreprise,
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
                                    "Destinataire:",
                                    style: pw.TextStyle(
                                      fontSize: 12,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                  pw.Text(
                                    widget.sortie.destinataire ?? 'Non spécifié',
                                    style: const pw.TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (widget.sortie.numeroCommande != null) ...[
                          pw.SizedBox(height: 8),
                          pw.Row(
                            children: [
                              pw.Text(
                                "N° Commande: ",
                                style: pw.TextStyle(
                                  fontSize: 12,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.Text(
                                widget.sortie.numeroCommande!,
                                style: const pw.TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                        if (widget.sortie.commentaire != null) ...[
                          pw.SizedBox(height: 8),
                          pw.Text(
                            "Commentaire:",
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            widget.sortie.commentaire!,
                            style: const pw.TextStyle(fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Titre de la liste des produits
                  pw.Container(
                    color: PdfColors.orange50,
                    padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                    child: pw.Text(
                      'DÉTAIL DES PRODUITS SORTIS',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.orange900,
                      ),
                    ),
                  ),

                  pw.SizedBox(height: 10),

                  // En-têtes de colonnes
                  pw.Container(
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        bottom: pw.BorderSide(width: .5, color: PdfColors.grey400),
                      ),
                    ),
                    padding: const pw.EdgeInsets.symmetric(vertical: 8),
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          flex: 4,
                          child: pw.Text(
                            'Produit',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Marque',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Quantité',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Stock Avant',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Stock Après',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),// Liste des produits
                  pw.ListView.builder(
                    itemCount: widget.sortie.produits.length,
                    itemBuilder: (context, index) {
                      final produit = widget.sortie.produits[index];
                      return pw.Container(
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                            bottom: pw.BorderSide(width: .5, color: PdfColors.grey200),
                          ),
                        ),
                        padding: const pw.EdgeInsets.symmetric(vertical: 8),
                        child: pw.Row(
                          children: [
                            pw.Expanded(
                              flex: 4,
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    produit['nomProduit'] ?? 'Produit inconnu',
                                    style: const pw.TextStyle(
                                      fontSize: 12,
                                    ),
                                  ),
                                  pw.SizedBox(height: 2),
                                  pw.Text(
                                    'Réf: ${produit['idProduit'] ?? 'N/A'}',
                                    style: const pw.TextStyle(
                                      fontSize: 10,
                                      color: PdfColors.grey600,
                                    ),
                                  ),
                                  if (produit['categorieNom'] != null)
                                    pw.Text(
                                      'Catégorie: ${produit['categorieNom']}',
                                      style: const pw.TextStyle(
                                        fontSize: 10,
                                        color: PdfColors.grey600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            pw.Expanded(
                              flex: 2,
                              child: pw.Text(
                                produit['marque'] ?? 'N/A',
                                textAlign: pw.TextAlign.center,
                                style: const pw.TextStyle(fontSize: 11),
                              ),
                            ),
                            pw.Expanded(
                              flex: 2,
                              child: pw.Text(
                                '${formatNombre.format(produit['quantite'] ?? 0)} ${produit['unite'] ?? ''}',
                                textAlign: pw.TextAlign.center,
                                style: const pw.TextStyle(fontSize: 11),
                              ),
                            ),
                            pw.Expanded(
                              flex: 2,
                              child: pw.Text(
                                '${formatNombre.format(produit['quantiteAvant'] ?? 0)} ${produit['unite'] ?? ''}',
                                textAlign: pw.TextAlign.center,
                                style: const pw.TextStyle(fontSize: 11),
                              ),
                            ),
                            pw.Expanded(
                              flex: 2,
                              child: pw.Text(
                                '${formatNombre.format(produit['quantiteApres'] ?? 0)} ${produit['unite'] ?? ''}',
                                textAlign: pw.TextAlign.center,
                                style: const pw.TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  pw.SizedBox(height: 20),

                  // Résumé des totaux
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Row(
                          children: [
                            pw.Text(
                              "Nombre de produits:",
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${widget.sortie.nombreProduits}',
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 5),
                        pw.Row(
                          children: [
                            pw.Text(
                              "Quantité totale sortie:",
                              style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatNombre.format(widget.sortie.quantiteTotale)} items',
                              style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.orange800,
                              ),
                            ),
                          ],
                        ),
                        if (widget.sortie.montantTotal != null && widget.sortie.montantTotal! > 0) ...[
                          pw.SizedBox(height: 5),
                          pw.Divider(),
                          pw.SizedBox(height: 5),
                          pw.Row(
                            children: [
                              pw.Text(
                                "Montant total:",
                                style: pw.TextStyle(
                                  fontSize: 14,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.Spacer(),
                              pw.Text(
                                '${formatNombre.format(widget.sortie.montantTotal!)} FCFA',
                                style: pw.TextStyle(
                                  fontSize: 14,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.orange800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Informations supplémentaires
                  if (widget.sortie.motifSortie != null)
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.blue50,
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                        border: pw.Border.all(color: PdfColors.blue200),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            "MOTIF DE LA SORTIE",
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue900,
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            widget.sortie.motifSortie!,
                            style: const pw.TextStyle(
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                  pw.SizedBox(height: 20),

                  // Signatures
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            "Signature du responsable:",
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
                            widget.sortie.saisiePar ?? 'Non spécifié',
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
                            "Signature du destinataire:",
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
                            widget.sortie.destinataire ?? 'Non spécifié',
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

                  // Pied de page
                  pw.Center(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          "Document généré automatiquement",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey600,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Code sortie: ${widget.sortie.codeSortie} - ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}",
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey500,
                          ),
                        ),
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
            );
          },
        ),
      );

      print('PDF généré avec succès');
      return pdf.save();
    } catch (e, stack) {
      print('Erreur détaillée lors de la génération du PDF: $e');
      print('Stack trace: $stack');

      // Créer un PDF d'erreur simple pour ne pas planter l'application
      final pdfError = pw.Document();
      pdfError.addPage(
        pw.Page(
          build: (context) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text('Erreur lors de la génération du PDF',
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