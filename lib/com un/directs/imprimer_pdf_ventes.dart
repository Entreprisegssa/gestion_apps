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
    // Vérification initiale des données
    _verifierDonnees();
  }

  // Vérification des données de vente pour s'assurer qu'elles sont complètes
  Future<void> _verifierDonnees() async {
    setState(() => _isLoading = true);

    try {
      // Vérifications de base des données
      if (widget.vente.produits.isEmpty) {
        throw Exception('Cette vente ne contient aucun produit.');
      }

      // Vérification de la date (utiliser un opérateur null-safe)
      if (widget.vente.date == null) {
        throw Exception('Date de vente invalide.');
      }

      // Vérification de l'existence du logo seulement si nécessaire
      // et sans bloquer l'impression si non trouvé
      if (widget.logoPath != null) {
        try {
          await rootBundle.load(widget.logoPath!);
          print('Logo chargé: ${widget.logoPath}');
        } catch (e) {
          print('Logo non disponible (${widget.logoPath}): $e');
          // Continuez sans le logo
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
          onPressed: (BuildContext context, LayoutCallback build,
              PdfPageFormat pageFormat) async {
            final bytes = await build(pageFormat);
            await Printing.sharePdf(
                bytes: bytes, filename: 'vente_${widget.vente.idVente}.pdf');
          },
        ),
      ],
      onError: (context, error) {
        // Afficher une erreur plus conviviale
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
      print('Début de génération du PDF pour ${widget.vente.idVente}');

      // Formatage de la date avec null safety
      final String date = widget.vente.date != null
          ? DateFormat('dd/MM/yyyy à HH:mm').format(widget.vente.date)
          : 'Date inconnue';

      print('Date formatée: $date');

      // Calcul de la monnaie avec null safety
      final num montantVerse =
          widget.vente.montantVerse ?? widget.vente.totalVente;
      final num monnaie = montantVerse - widget.vente.totalVente;

      print('Montant calculé: $montantVerse, Monnaie: $monnaie');

      // Formatteur pour les nombres
      final formatMonnaie = NumberFormat("#,##0.00", "fr_FR");

      // Chargement du logo de manière sécurisée (seulement si un chemin est fourni)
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
                      // Logo et détails de la facture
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
                          // Titre et numéro de facture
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
                      // Date et détails vendeur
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
                            "Vendeur: ${widget.vente.nomVendeur}",
                            style: const pw.TextStyle(
                              fontSize: 14,
                            ),
                          ),
                          pw.Text(
                            "Magasin: ${widget.vente.idMagasin ?? 'Non spécifié'}",
                            style: const pw.TextStyle(
                              fontSize: 14,
                            ),
                          )
                        ],
                      ),
                    ],
                  ),

                  pw.SizedBox(height: 30),

                  // Titre de la liste des produits
                  pw.Container(
                    color: PdfColors.blue50,
                    padding: const pw.EdgeInsets.symmetric(
                        vertical: 10, horizontal: 10),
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
                        bottom:
                            pw.BorderSide(width: .5, color: PdfColors.grey400),
                      ),
                    ),
                    padding: const pw.EdgeInsets.symmetric(vertical: 8),
                    child: pw.Row(
                      children: [
                        pw.Expanded(
                          flex: 5,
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
                            'Prix Unit.',
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            'Total',
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                            ),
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
                                width: .5, color: PdfColors.grey200),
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
                                    style: const pw.TextStyle(
                                      fontSize: 12,
                                    ),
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
                        vertical: 10, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(5)),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Row(
                          children: [
                            pw.Text(
                              "Sous-total",
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatMonnaie.format(widget.vente.totalVente)} FCFA',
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
                              "TVA (0%)",
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '0.00 FCFA',
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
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
                        vertical: 10, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blue50,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(5)),
                      border: pw.Border.all(
                        color: PdfColors.blue200,
                      ),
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
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatMonnaie.format(montantVerse)} FCFA',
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
                              "Monnaie",
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
                            ),
                            pw.Spacer(),
                            pw.Text(
                              '${formatMonnaie.format(monnaie)} FCFA',
                              style: const pw.TextStyle(
                                fontSize: 12,
                              ),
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
                          style: const pw.TextStyle(
                            fontSize: 12,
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
