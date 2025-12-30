import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ImprimerPdfVentes extends StatefulWidget {
  const ImprimerPdfVentes({
    super.key,
    required this.vente,
    this.title = 'Détails de la vente',
    this.logoPath,
  });

  final Ventes vente;
  final String title;
  final String? logoPath;

  @override
  State<ImprimerPdfVentes> createState() => _ImprimerPdfVentesState();
}

class _ImprimerPdfVentesState extends State<ImprimerPdfVentes> {
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _verifierDonnees();
  }

  Future<void> _verifierDonnees() async {
    setState(() => _isLoading = true);

    try {
      if (widget.vente.produits.isEmpty) {
        throw Exception('Cette vente ne contient aucun produit.');
      }

      if (widget.vente.date == null) {
        throw Exception('Date de vente invalide.');
      }

      if (widget.logoPath != null) {
        try {
          await rootBundle.load(widget.logoPath!);
          print('Logo chargé: ${widget.logoPath}');
        } catch (e) {
          print('Logo non disponible (${widget.logoPath}): $e');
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
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
      pdfFileName: 'vente_${widget.vente.idVente}.pdf',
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
          onPressed:
              (
                BuildContext context,
                LayoutCallback build,
                PdfPageFormat pageFormat,
              ) async {
                final bytes = await build(pageFormat);
                await Printing.sharePdf(
                  bytes: bytes,
                  filename: 'vente_${widget.vente.idVente}.pdf',
                );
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
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
      print('Début de génération du PDF pour ${widget.vente.idVente}');

      final String date = widget.vente.date != null
          ? DateFormat('dd/MM/yyyy à HH:mm').format(widget.vente.date)
          : 'Date inconnue';

      print('Date formatée: $date');

      final num montantVerse =
          widget.vente.montantVerse ?? widget.vente.totalVente;
      final num monnaie = montantVerse - widget.vente.totalVente;

      print('Montant calculé: $montantVerse, Monnaie: $monnaie');

      // Vérifier si un client est associé
      final bool avecClient = widget.vente.avecClient ?? false;
      final String? nomClient = widget.vente.nomClient;
      final String? contactClient = widget.vente.contactClient;

      final formatMonnaie = NumberFormat("#,##0.00", "fr_FR");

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
        }
      }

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
                      pw.Row(
                        children: [
                          if (logoImage != null)
                            pw.Container(
                              width: 60,
                              height: 60,
                              margin: const pw.EdgeInsets.only(right: 15),
                              child: pw.Image(logoImage),
                            ),
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                "FACTURE",
                                style: pw.TextStyle(
                                  fontSize: 24,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 5),
                              pw.Text(
                                "Vente #${widget.vente.idVente.toString().substring(0, 8)}",
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            "Date: $date",
                            style: const pw.TextStyle(fontSize: 14),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            "Vendeur: ${widget.vente.nomVendeur}",
                            style: const pw.TextStyle(fontSize: 14),
                          ),
                          pw.Text(
                            "Magasin: ${widget.vente.idMagasin ?? 'Non spécifié'}",
                            style: const pw.TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),

                  pw.SizedBox(height: 20),

                  // Section Client (nouvelle)
                  if (avecClient && nomClient != null)
                    pw.Container(
                      padding: const pw.EdgeInsets.all(12),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.green50,
                        borderRadius: const pw.BorderRadius.all(
                          pw.Radius.circular(5),
                        ),
                        border: pw.Border.all(
                          color: PdfColors.green200,
                          width: 1,
                        ),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Row(
                            children: [
                              pw.Container(
                                width: 35,
                                height: 35,
                                decoration: pw.BoxDecoration(
                                  color: PdfColors.green500,
                                  shape: pw.BoxShape.circle,
                                ),
                                child: pw.Center(
                                  child: pw.Text(
                                    nomClient.isNotEmpty
                                        ? nomClient[0].toUpperCase()
                                        : 'C',
                                    style: pw.TextStyle(
                                      color: PdfColors.white,
                                      fontSize: 18,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              pw.SizedBox(width: 12),
                              pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    "CLIENT",
                                    style: pw.TextStyle(
                                      fontSize: 10,
                                      fontWeight: pw.FontWeight.bold,
                                      color: PdfColors.green900,
                                    ),
                                  ),
                                  pw.SizedBox(height: 3),
                                  pw.Text(
                                    nomClient,
                                    style: pw.TextStyle(
                                      fontSize: 14,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                  if (contactClient != null &&
                                      contactClient.isNotEmpty)
                                    pw.Text(
                                      "Tél: $contactClient",
                                      style: const pw.TextStyle(
                                        fontSize: 12,
                                        color: PdfColors.grey700,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  if (avecClient && nomClient != null) pw.SizedBox(height: 20),

                  // Titre de la liste des produits
                  pw.Container(
                    color: PdfColors.blue50,
                    padding: const pw.EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 10,
                    ),
                    child: pw.Text(
                      'DÉTAIL DES PRODUITS',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                  ),

                  pw.SizedBox(height: 10),

                  // En-têtes de colonnes
                  pw.Container(
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        bottom: pw.BorderSide(
                          width: .5,
                          color: PdfColors.grey400,
                        ),
                      ),
                    ),
                    padding: const pw.EdgeInsets.symmetric(vertical: 8),
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          flex: 5,
                          child: pw.Text(
                            'Produit',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Quantité',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Prix Unit.',
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Total',
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Liste des produits
                  pw.ListView.builder(
                    itemCount: widget.vente.produits.length,
                    itemBuilder: (context, index) {
                      final produit = widget.vente.produits[index];
                      return pw.Container(
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                            bottom: pw.BorderSide(
                              width: .5,
                              color: PdfColors.grey200,
                            ),
                          ),
                        ),
                        padding: const pw.EdgeInsets.symmetric(vertical: 8),
                        child: pw.Row(
                          children: [
                            pw.Expanded(
                              flex: 5,
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    produit.nomProduit,
                                    style: const pw.TextStyle(fontSize: 12),
                                  ),
                                  pw.SizedBox(height: 2),
                                  pw.Text(
                                    'Réf: ${produit.idProduit}',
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
                                '${produit.qteProduit.toStringAsFixed(2)} ${produit.unite}',
                                textAlign: pw.TextAlign.center,
                              ),
                            ),
                            pw.Expanded(
                              flex: 2,
                              child: pw.Text(
                                '${formatMonnaie.format(produit.prixVente)} FCFA',
                                textAlign: pw.TextAlign.right,
                              ),
                            ),
                            pw.Expanded(
                              flex: 2,
                              child: pw.Text(
                                '${formatMonnaie.format(produit.prixTotalProduit)} FCFA',
                                textAlign: pw.TextAlign.right,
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
                    padding: const pw.EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 10,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(5),
                      ),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Row(
                          children: [
                            pw.Text(
                              "Sous-total",
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatMonnaie.format(widget.vente.totalVente)} FCFA',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 5),
                        pw.Row(
                          children: [
                            pw.Text(
                              "TVA (0%)",
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '0.00 FCFA',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 5),
                        pw.Divider(),
                        pw.SizedBox(height: 5),
                        pw.Row(
                          children: [
                            pw.Text(
                              "TOTAL",
                              style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatMonnaie.format(widget.vente.totalVente)} FCFA',
                              style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 15),

                  // Détails du paiement
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 10,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blue50,
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(5),
                      ),
                      border: pw.Border.all(color: PdfColors.blue200),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          "PAIEMENT",
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Row(
                          children: [
                            pw.Text(
                              "Montant versé",
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatMonnaie.format(montantVerse)} FCFA',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 5),
                        pw.Row(
                          children: [
                            pw.Text(
                              "Monnaie",
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatMonnaie.format(monnaie)} FCFA',
                              style: const pw.TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 30),

                  // Pied de page
                  pw.Center(
                    child: pw.Column(
                      children: [
                        pw.Text(
                          "Merci pour votre achat!",
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Pour toute question, contactez-nous",
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                        if (avecClient && nomClient != null)
                          pw.SizedBox(height: 10),
                        if (avecClient && nomClient != null)
                          pw.Text(
                            "Au plaisir de vous revoir, $nomClient!",
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontStyle: pw.FontStyle.italic,
                              color: PdfColors.green700,
                            ),
                          ),
                        if (logoImage != null) pw.SizedBox(height: 15),
                        if (logoImage != null)
                          pw.Container(
                            width: 40,
                            height: 40,
                            child: pw.Image(logoImage),
                          ),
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

      final pdfError = pw.Document();
      pdfError.addPage(
        pw.Page(
          build: (context) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'Erreur lors de la génération du PDF',
                  style: pw.TextStyle(fontSize: 20, color: PdfColors.red),
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  e.toString(),
                  style: const pw.TextStyle(color: PdfColors.red700),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Contactez le support technique avec ces informations',
                  style: const pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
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
