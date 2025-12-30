import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class RapportMagasinPDF extends StatefulWidget {
  final Map<String, dynamic> rapportMagasin;
  final String magasinId;
  final String periodeType;
  final DateTime dateDebut;
  final DateTime dateFin;

  const RapportMagasinPDF({
    Key? key,
    required this.rapportMagasin,
    required this.magasinId,
    required this.periodeType,
    required this.dateDebut,
    required this.dateFin,
  }) : super(key: key);

  @override
  State<RapportMagasinPDF> createState() => _RapportMagasinPDFState();
}

class _RapportMagasinPDFState extends State<RapportMagasinPDF> {
  bool _isLoading = true;
  String? _errorMessage;
  final formatMonnaie = NumberFormat("#,##0", "fr_FR");
  final formatDate = DateFormat('dd/MM/yyyy');
  
  // Couleurs de base pour le PDF
  static const PdfColor vertPrimaire = PdfColors.green700;
  static const PdfColor vertSecondaire = PdfColors.green100;
  static const PdfColor texteNormal = PdfColors.black;
  static const PdfColor texteLeger = PdfColors.grey700;
  static const PdfColor fondTableau = PdfColors.grey100;

  @override
  void initState() {
    super.initState();
    _preparerDonnees();
  }

  Future<void> _preparerDonnees() async {
    setState(() => _isLoading = true);

    try {
      // Vérification simplifiée des données
      if (widget.rapportMagasin.isEmpty) {
        throw Exception("Aucune donnée de rapport disponible");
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
        title: const Text('Rapport du Magasin'),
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
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
            ),
            SizedBox(height: 16),
            Text('Préparation du rapport...'),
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
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return PdfPreview(
      build: (format) => _genererPDF(format),
      pdfFileName: 'rapport_${formatDate.format(widget.dateDebut)}_${formatDate.format(widget.dateFin)}.pdf',
      canChangeOrientation: false,
      canChangePageFormat: false,
      canDebug: false,
      maxPageWidth: 700,
      actions: [
        PdfPreviewAction(
          icon: const Icon(Icons.save),
          onPressed: (context, build, pageFormat) async {
            final bytes = await build(pageFormat);
            await Printing.sharePdf(
                bytes: bytes,
                filename: 'rapport_${formatDate.format(widget.dateDebut)}_${formatDate.format(widget.dateFin)}.pdf');
          },
        ),
      ],
      loadingWidget: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
            ),
            SizedBox(height: 16),
            Text('Génération du PDF en cours...'),
          ],
        ),
      ),
      onError: (context, error) {
        return Center(
          child: Column(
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }// Méthode principale pour générer le PDF
  Future<Uint8List> _genererPDF(PdfPageFormat format) async {
    final customPageFormat = format.copyWith(
      marginTop: 20.0,
      marginBottom: 20.0,
      marginLeft: 15.0,
      marginRight: 15.0,
    );

    final pdf = pw.Document(version: PdfVersion.pdf_1_5, compress: true);

    try {
      final String periodeStr = '${formatDate.format(widget.dateDebut)} au ${formatDate.format(widget.dateFin)}';
      final String magasinNom = _getMagasinNom();
      final kpiData = _extraireKPIData();

      // Première page - Synthèse générale
      pdf.addPage(
        pw.Page(
          pageFormat: customPageFormat,
          build: (context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(10.0),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // En-tête du rapport
                  pw.Container(
                    padding: const pw.EdgeInsets.only(bottom: 15),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(width: 1, color: texteLeger)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "RAPPORT D'ACTIVITÉ",
                              style: pw.TextStyle(
                                fontSize: 24,
                                fontWeight: pw.FontWeight.bold,
                                color: vertPrimaire,
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              magasinNom,
                              style: pw.TextStyle(
                                fontSize: 16,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              "Période: $periodeStr",
                              style: const pw.TextStyle(
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        pw.Text(
                          "Généré le: ${formatDate.format(DateTime.now())}",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: texteLeger,
                          ),
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Résumé des KPIs
                  pw.Container(
                    padding: const pw.EdgeInsets.all(15),
                    decoration: pw.BoxDecoration(
                      color: vertSecondaire,
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'INDICATEURS CLÉS',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: vertPrimaire,
                          ),
                        ),
                        pw.SizedBox(height: 15),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            _buildKPICell(
                              'Chiffre d\'Affaires',
                              '${formatMonnaie.format(kpiData['chiffreAffaires'])} FCFA',
                              kpiData['tendanceCA'] ?? '0%',
                              kpiData['tendanceCAPositive'] ?? true,
                            ),
                            _buildKPICell(
                              'Ventes',
                              '${kpiData['nombreVentes']}',
                              kpiData['tendanceVentes'] ?? '0%',
                              kpiData['tendanceVentesPositive'] ?? true,
                            ),
                            _buildKPICell(
                              'Panier Moyen',
                              '${formatMonnaie.format(kpiData['panierMoyen'])} FCFA',
                              kpiData['tendancePanier'] ?? '0%',
                              kpiData['tendancePanierPositive'] ?? true,
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 15),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            _buildKPICell(
                              'Valeur Stock',
                              '${formatMonnaie.format(kpiData['valeurStock'])} FCFA',
                              '',
                              true,
                            ),
                            _buildKPICell(
                              'Taux de Rotation',
                              kpiData['tauxRotation'] ?? '0',
                              '',
                              true,
                            ),
                            _buildKPICell(
                              'Stock Critique',
                              '${kpiData['stockCritique']} produits',
                              kpiData['pourcentageCritique'] ?? '0%',
                              false,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Section évolution des ventes
                  pw.Text(
                    'ÉVOLUTION DES VENTES',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _generateVentesChart(),

                  pw.SizedBox(height: 20),

                  // Produits les plus vendus
                  pw.Text(
                    'TOP PRODUITS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildTopProduitsTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      "Page 1/3 - gestion_apps",
                      style: const pw.TextStyle(
                        fontSize: 12,
                        color: texteLeger,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      // Deuxième page - Analyse du stock
      pdf.addPage(
        pw.Page(
          pageFormat: customPageFormat,
          build: (context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(10.0),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // En-tête de page
                  pw.Container(
                    padding: const pw.EdgeInsets.only(bottom: 15),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(width: 1, color: texteLeger)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "ANALYSE DES STOCKS",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: vertPrimaire,
                          ),
                        ),
                        pw.Text(
                          "Période: $periodeStr",
                          style: const pw.TextStyle(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // État des stocks
                  pw.Container(
                    padding: const pw.EdgeInsets.all(15),
                    decoration: pw.BoxDecoration(
                      color: vertSecondaire,
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'ÉTAT DES STOCKS',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: vertPrimaire,
                          ),
                        ),
                        pw.SizedBox(height: 15),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            _buildInfoCell(
                              'Valeur Totale',
                              '${formatMonnaie.format(kpiData['valeurStock'])} FCFA',
                            ),
                            _buildInfoCell(
                              'Nombre de Produits',
                              '${kpiData['nombreProduits']}',
                            ),
                            _buildInfoCell(
                              'Produits en Alerte',
                              '${kpiData['stockCritique']} (${kpiData['pourcentageCritique']})',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Produits en stock critique
                  pw.Text(
                    'PRODUITS EN STOCK CRITIQUE',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildProduitsCritiquesTable(),

                  pw.SizedBox(height: 20),

                  // Mouvements de stock
                  pw.Text(
                    'MOUVEMENTS DE STOCK',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildMouvementsStockTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      "Page 2/3 - gestion_apps",
                      style: const pw.TextStyle(
                        fontSize: 12,
                        color: texteLeger,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );// Troisième page - Performance des vendeurs et fournisseurs
      pdf.addPage(
        pw.Page(
          pageFormat: customPageFormat,
          build: (context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(10.0),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // En-tête de page
                  pw.Container(
                    padding: const pw.EdgeInsets.only(bottom: 15),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(bottom: pw.BorderSide(width: 1, color: texteLeger)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "VENDEURS ET FOURNISSEURS",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: vertPrimaire,
                          ),
                        ),
                        pw.Text(
                          "Période: $periodeStr",
                          style: const pw.TextStyle(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Performance des vendeurs
                  pw.Text(
                    'PERFORMANCE DES VENDEURS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildVendeursPerformanceTable(),

                  pw.SizedBox(height: 20),

                  // Fournisseurs
                  pw.Text(
                    'PRINCIPAUX FOURNISSEURS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildFournisseursTable(),

                  pw.SizedBox(height: 20),

                  // Transferts
                  pw.Text(
                    'RÉSUMÉ DES TRANSFERTS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildTransfertsTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      "Page 3/3 - gestion_apps",
                      style: const pw.TextStyle(
                        fontSize: 12,
                        color: texteLeger,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      return pdf.save();
    } catch (e, stack) {
      print('Erreur lors de la génération du PDF: $e');
      print('Stack trace: $stack');

      // Créer un PDF d'erreur simple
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
                  style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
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

  // Construction d'une cellule KPI
  pw.Widget _buildKPICell(String title, String value, String trend, bool isPositive) {
    return pw.Container(
      width: 150,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        border: pw.Border.all(color: PdfColor.fromInt((vertPrimaire.toInt() & 0xFFFFFF) | (100 << 24))),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              color: texteLeger,
              fontSize: 12,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 14,
              color: vertPrimaire,
            ),
          ),
          if (trend.isNotEmpty)
            pw.Container(
              margin: const pw.EdgeInsets.only(top: 5),
              child: pw.Text(
                trend,
                style: pw.TextStyle(
                  color: isPositive ? PdfColors.green700 : PdfColors.red700,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Construction d'une cellule d'information simple
  pw.Widget _buildInfoCell(String title, String value) {
    return pw.Container(
      width: 150,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        border: pw.Border.all(color: PdfColor.fromInt((vertPrimaire.toInt() & 0xFFFFFF) | (100 << 24))),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              color: texteLeger,
              fontSize: 12,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 14,
              color: vertPrimaire,
            ),
          ),
        ],
      ),
    );
  }

  // Récupérer le nom du magasin
  String _getMagasinNom() {
    if (widget.rapportMagasin.containsKey('metadata') &&
        widget.rapportMagasin['metadata'].containsKey('magasinNom')) {
      return widget.rapportMagasin['metadata']['magasinNom'];
    } else {
      return 'Magasin';
    }
  }

  // Extraire les données KPI importantes
  Map<String, dynamic> _extraireKPIData() {
    Map<String, dynamic> kpiData = {};

    // Chiffre d'affaires et tendances
    if (widget.rapportMagasin.containsKey('kpi') &&
        widget.rapportMagasin['kpi'].containsKey('chiffreAffaires')) {
      final caData = widget.rapportMagasin['kpi']['chiffreAffaires'];
      kpiData['chiffreAffaires'] = caData['valeur'] ?? 0;
      kpiData['tendanceCA'] = caData['tendance'] ?? '0%';
      kpiData['tendanceCAPositive'] = caData['tendancePositive'] ?? true;
    } else {
      kpiData['chiffreAffaires'] = 0;
      kpiData['tendanceCA'] = '0%';
      kpiData['tendanceCAPositive'] = true;
    }

    // Nombre de ventes
    if (widget.rapportMagasin.containsKey('kpi') &&
        widget.rapportMagasin['kpi'].containsKey('nombreVentes')) {
      final ventesData = widget.rapportMagasin['kpi']['nombreVentes'];
      kpiData['nombreVentes'] = ventesData['valeur'] ?? 0;
      kpiData['tendanceVentes'] = ventesData['tendance'] ?? '0%';
      kpiData['tendanceVentesPositive'] = ventesData['tendancePositive'] ?? true;
    } else if (widget.rapportMagasin.containsKey('ventes') && 
              widget.rapportMagasin['ventes'].containsKey('totaux')) {
      kpiData['nombreVentes'] = widget.rapportMagasin['ventes']['totaux']['nombreVentes'] ?? 0;
      kpiData['tendanceVentes'] = '0%';
      kpiData['tendanceVentesPositive'] = true;
    } else {
      kpiData['nombreVentes'] = 0;
      kpiData['tendanceVentes'] = '0%';
      kpiData['tendanceVentesPositive'] = true;
    }

    // Panier moyen
    if (widget.rapportMagasin.containsKey('kpi') &&
        widget.rapportMagasin['kpi'].containsKey('panierMoyen')) {
      final panierData = widget.rapportMagasin['kpi']['panierMoyen'];
      kpiData['panierMoyen'] = panierData['valeur'] ?? 0;
      kpiData['tendancePanier'] = panierData['tendance'] ?? '0%';
      kpiData['tendancePanierPositive'] = panierData['tendancePositive'] ?? true;
    } else if (widget.rapportMagasin.containsKey('ventes') && 
              widget.rapportMagasin['ventes'].containsKey('totaux')) {
      kpiData['panierMoyen'] = widget.rapportMagasin['ventes']['totaux']['moyenneMontantParVente'] ?? 0;
      kpiData['tendancePanier'] = '0%';
      kpiData['tendancePanierPositive'] = true;
    } else {
      kpiData['panierMoyen'] = 0;
      kpiData['tendancePanier'] = '0%';
      kpiData['tendancePanierPositive'] = true;
    }// Valeur du stock
    if (widget.rapportMagasin.containsKey('kpi') &&
        widget.rapportMagasin['kpi'].containsKey('valorisationStock')) {
      final stockData = widget.rapportMagasin['kpi']['valorisationStock'];
      kpiData['valeurStock'] = stockData['valeur'] ?? 0;
      kpiData['pourcentageCritique'] = stockData['pourcentageCritique'] ?? '0%';
    } else if (widget.rapportMagasin.containsKey('stock') && 
              widget.rapportMagasin['stock'].containsKey('totaux')) {
      kpiData['valeurStock'] = widget.rapportMagasin['stock']['totaux']['valeurTotaleStock'] ?? 0;
      kpiData['pourcentageCritique'] = widget.rapportMagasin['stock']['totaux']['pourcentageCritique'] ?? '0%';
    } else {
      kpiData['valeurStock'] = 0;
      kpiData['pourcentageCritique'] = '0%';
    }

    // Stock critique
    if (widget.rapportMagasin.containsKey('stock') && 
        widget.rapportMagasin['stock'].containsKey('totaux')) {
      kpiData['stockCritique'] = widget.rapportMagasin['stock']['totaux']['nombreProduitsStockCritique'] ?? 0;
      kpiData['nombreProduits'] = widget.rapportMagasin['stock']['totaux']['nombreProduits'] ?? 0;
    } else {
      kpiData['stockCritique'] = 0;
      kpiData['nombreProduits'] = 0;
    }

    // Taux de rotation
    if (widget.rapportMagasin.containsKey('kpi') &&
        widget.rapportMagasin['kpi'].containsKey('tauxRotation')) {
      kpiData['tauxRotation'] = widget.rapportMagasin['kpi']['tauxRotation']['valeur'] ?? '0';
    } else {
      final num valeurStock = kpiData['valeurStock'] ?? 0;
      final num chiffreAffaires = kpiData['chiffreAffaires'] ?? 0;

      if (valeurStock > 0) {
        final tauxRotation = chiffreAffaires / valeurStock;
        kpiData['tauxRotation'] = tauxRotation.toStringAsFixed(2);
      } else {
        kpiData['tauxRotation'] = '0';
      }
    }

    return kpiData;
  }

  // Génère le graphique d'évolution des ventes
  pw.Widget _generateVentesChart() {
    List<Map<String, dynamic>> ventesJournalieres = [];

    if (widget.rapportMagasin.containsKey('ventes') &&
        widget.rapportMagasin['ventes'].containsKey('graphiques') &&
        widget.rapportMagasin['ventes']['graphiques'].containsKey('ventesParJour')) {
      ventesJournalieres = List<Map<String, dynamic>>.from(
          widget.rapportMagasin['ventes']['graphiques']['ventesParJour']);
    }

    if (ventesJournalieres.isEmpty) {
      int nombreJours = widget.dateFin.difference(widget.dateDebut).inDays + 1;
      for (int i = 0; i < nombreJours; i++) {
        DateTime jour = widget.dateDebut.add(Duration(days: i));
        String jourFormate = DateFormat('yyyy-MM-dd').format(jour);
        ventesJournalieres.add({
          'date': jourFormate,
          'montant': 0,
        });
      }
    }

    ventesJournalieres.sort((a, b) {
      String dateA = a['date'] ?? '';
      String dateB = b['date'] ?? '';
      return dateA.compareTo(dateB);
    });

    num totalVentes = 0;
    for (var vente in ventesJournalieres) {
      totalVentes += (vente['montant'] ?? 0);
    }

    num maxValue = 1;
    for (var item in ventesJournalieres) {
      num montant = item['montant'] ?? 0;
      if (montant > maxValue) maxValue = montant;
    }

    if (ventesJournalieres.length > 15) {
      ventesJournalieres = ventesJournalieres.sublist(
          ventesJournalieres.length - 15, ventesJournalieres.length);
    }

    final double graphHeight = 200;

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        color: PdfColors.grey50,
      ),
      padding: const pw.EdgeInsets.all(10),
      height: graphHeight + 50,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            height: graphHeight,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: List.generate(ventesJournalieres.length, (index) {
                final item = ventesJournalieres[index];
                num montant = item['montant'] ?? 0;
                final double barHeight = montant > 0
                    ? (montant / maxValue * graphHeight * 0.9)
                    : 1;

                String dateStr = item['date'] ?? '';
                String dateLabel = '';

                if (dateStr.length >= 10) {
                  dateLabel = dateStr.substring(5, 10).replaceAll('-', '/');
                } else {
                  dateLabel = DateFormat('MM/dd')
                      .format(widget.dateDebut.add(Duration(days: index)));
                }

                final double barWidth = 10;

                return pw.Expanded(
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.end,
                    children: [
                      if (montant > 0)
                        pw.Text(
                          montant >= 1000
                              ? formatMonnaie.format(montant / 1000) + 'K'
                              : formatMonnaie.format(montant),
                          style: const pw.TextStyle(fontSize: 7),
                        ),
                      pw.SizedBox(height: 2),
                      pw.Container(
                        width: barWidth,
                        height: barHeight,
                        color: vertPrimaire,
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        dateLabel,
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          pw.Container(
            height: 1,
            color: PdfColors.grey400,
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                children: [
                  pw.Container(
                    width: 10,
                    height: 10,
                    color: vertPrimaire,
                  ),
                  pw.SizedBox(width: 5),
                  pw.Text('Ventes journalières'),
                ],
              ),
              pw.Text(
                'Total: ${formatMonnaie.format(totalVentes)} FCFA',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Tableau des produits les plus vendus
  pw.Widget _buildTopProduitsTable() {
    if (!widget.rapportMagasin.containsKey('ventes') ||
        !widget.rapportMagasin['ventes'].containsKey('graphiques') ||
        !widget.rapportMagasin['ventes']['graphiques'].containsKey('topProduits') ||
        (widget.rapportMagasin['ventes']['graphiques']['topProduits'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de vente disponible'),
      );
    }

    final List<Map<String, dynamic>> topProduits =
        List<Map<String, dynamic>>.from(
            widget.rapportMagasin['ventes']['graphiques']['topProduits']);

    final totauxVentes = widget.rapportMagasin['ventes']['totaux'];
    final totalCA = totauxVentes['montant'] ?? 0;

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: vertSecondaire,
            padding: const pw.EdgeInsets.all(8),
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
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Montant (FCFA)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: topProduits.length > 10 ? 10 : topProduits.length,
            itemBuilder: (context, index) {
              final produit = topProduits[index];
              final montant = produit['montant'] ?? 0;
              final quantite = produit['quantite'] ?? 0;
              
              // Calculer le pourcentage du CA total
              final pourcentage = totalCA > 0 
                  ? ((montant / totalCA) * 100).toStringAsFixed(1) + '%' 
                  : '0%';
              
              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                  border: pw.Border(
                      bottom:
                          pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 5,
                      child: pw.Text(
                        '${index + 1}. ${produit['nom'] ?? 'Produit inconnu'}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        quantite.toString(),
                        style: const pw.TextStyle(fontSize: 10),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            formatMonnaie.format(montant),
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: vertPrimaire,
                            ),
                          ),
                          pw.Text(
                            pourcentage,
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // Tableau des produits en stock critique
  pw.Widget _buildProduitsCritiquesTable() {
    if (!widget.rapportMagasin.containsKey('stock') ||
        !widget.rapportMagasin['stock'].containsKey('produits') ||
        (widget.rapportMagasin['stock']['produits'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de stock disponible'),
      );
    }

    final List<Map<String, dynamic>> produits =
        List<Map<String, dynamic>>.from(widget.rapportMagasin['stock']['produits']);

    // Filtrer seulement les produits critiques
    final produitsCritiques =
        produits.where((p) => p['estCritique'] == true).toList();

    if (produitsCritiques.isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucun produit en stock critique'),
      );
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: vertSecondaire,
            padding: const pw.EdgeInsets.all(8),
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
                    'Stock Actuel',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Seuil Critique',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Valeur (FCFA)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: produitsCritiques.length > 8 ? 8 : produitsCritiques.length,
            itemBuilder: (context, index) {
              final produit = produitsCritiques[index];
              final bool estNul = produit['estNul'] ?? false;

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: estNul
                      ? PdfColors.red50
                      : (index % 2 == 0 ? PdfColors.white : PdfColors.grey100),
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 5,
                      child: pw.Text(
                        produit['nom'] ?? 'Produit inconnu',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${produit['stockActuel']}',
                        style: pw.TextStyle(
                          fontSize: 9, 
                          color: estNul ? PdfColors.red : texteNormal
                        ),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${produit['stockCritique']}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        formatMonnaie.format(produit['valeurStock'] ?? 0),
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // Tableau des mouvements de stock
  pw.Widget _buildMouvementsStockTable() {
    final List<dynamic> topProduits = 
        widget.rapportMagasin['ventes']?['graphiques']?['topProduits'] ?? [];
    final List<dynamic> transfertsEntrants = 
        widget.rapportMagasin['transferts']?['entrants']?['produits'] ?? [];
    final List<dynamic> transfertsSortants = 
        widget.rapportMagasin['transferts']?['sortants']?['produits'] ?? [];
    final List<dynamic> entreesStock = 
        widget.rapportMagasin['entrees']?['graphiques']?['topProduits'] ?? [];

    if (topProduits.isEmpty && transfertsEntrants.isEmpty && 
        transfertsSortants.isEmpty && entreesStock.isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de mouvement disponible'),
      );
    }

    final mouvementsData = _prepareMouvementsTableData(topProduits, entreesStock,
        transfertsEntrants, transfertsSortants);

    // Trier par nombre total de mouvements
    mouvementsData.sort((a, b) => b['totalMouvements'].compareTo(a['totalMouvements']));

    // Prendre les 10 premiers produits avec le plus de mouvements
    final topMouvements = mouvementsData.take(10).toList();

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: vertSecondaire,
            padding: const pw.EdgeInsets.all(6),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 4,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Entrées',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Ventes',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Transf. IN',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Transf. OUT',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: topMouvements.length,
            itemBuilder: (context, index) {
              final produit = topMouvements[index];
              
              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 4,
                      child: pw.Text(
                        produit['nom'],
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${produit['entrees']}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${produit['ventes']}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${produit['transfertsEntrants']}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${produit['transfertsSortants']}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // Préparation des données de mouvements pour l'affichage dans le tableau
  List<Map<String, dynamic>> _prepareMouvementsTableData(
    List<dynamic> topProduits,
    List<dynamic> entreesStock,
    List<dynamic> transfertsEntrants,
    List<dynamic> transfertsSortants
  ) {
    final Map<String, Map<String, dynamic>> produitsMap = {};

    // Initialiser avec les données de ventes
    for (var produit in topProduits) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        produitsMap[id] = {
          'id': id,
          'nom': produit['nom'] ?? 'Inconnu',
          'ventes': produit['quantite'] ?? 0,
          'entrees': 0,
          'transfertsEntrants': 0,
          'transfertsSortants': 0,
          'totalMouvements': produit['quantite'] ?? 0,
        };
      }
    }

    // Ajouter les données d'entrées
    for (var produit in entreesStock) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'ventes': 0,
            'entrees': 0,
            'transfertsEntrants': 0,
            'transfertsSortants': 0,
            'totalMouvements': 0,
          };
        }
        produitsMap[id]!['entrees'] = produit['quantiteTotale'] ?? 0;
        produitsMap[id]!['totalMouvements'] += (produit['quantiteTotale'] ?? 0);
      }
    }

    // Ajouter les données de transferts entrants
    for (var produit in transfertsEntrants) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'ventes': 0,
            'entrees': 0,
            'transfertsEntrants': 0,
            'transfertsSortants': 0,
            'totalMouvements': 0,
          };
        }
        produitsMap[id]!['transfertsEntrants'] = produit['quantiteTotale'] ?? 0;
        produitsMap[id]!['totalMouvements'] += (produit['quantiteTotale'] ?? 0);
      }
    }

    // Ajouter les données de transferts sortants
    for (var produit in transfertsSortants) {
      final id = produit['id'] ?? '';
      if (id.isNotEmpty) {
        if (!produitsMap.containsKey(id)) {
          produitsMap[id] = {
            'id': id,
            'nom': produit['nom'] ?? 'Inconnu',
            'ventes': 0,
            'entrees': 0,
            'transfertsEntrants': 0,
            'transfertsSortants': 0,
            'totalMouvements': 0,
          };
        }
        produitsMap[id]!['transfertsSortants'] = produit['quantiteTotale'] ?? 0;
        produitsMap[id]!['totalMouvements'] += (produit['quantiteTotale'] ?? 0);
      }
    }

    return produitsMap.values.toList();
  }

  // Tableau des performances des vendeurs
  pw.Widget _buildVendeursPerformanceTable() {
    if (!widget.rapportMagasin.containsKey('vendeurs') ||
        (widget.rapportMagasin['vendeurs'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de vendeur disponible'),
      );
    }

    final List<Map<String, dynamic>> vendeurs =
        List<Map<String, dynamic>>.from(widget.rapportMagasin['vendeurs']);
    
    // Tri par chiffre d'affaires décroissant
    vendeurs.sort((a, b) => (b['totalVentes'] ?? 0).compareTo(a['totalVentes'] ?? 0));

    // Calcul du CA total pour les pourcentages
    final totalCA = vendeurs.fold<double>(
        0, (sum, vendeur) => sum + (vendeur['totalVentes'] ?? 0));

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: vertSecondaire,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 4,
                  child: pw.Text(
                    'Vendeur',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Nombre de ventes',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'CA (FCFA)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Part (%)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: vendeurs.length > 8 ? 8 : vendeurs.length,
            itemBuilder: (context, index) {
              final vendeur = vendeurs[index];
              final totalVentes = vendeur['totalVentes'] ?? 0;
              final nombreVentes = vendeur['nombreVentes'] ?? 0;
              final part = totalCA > 0 ? (totalVentes / totalCA * 100).toStringAsFixed(1) : '0';

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                ),
                padding: const pw.EdgeInsets.all(8),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 4,
                      child: pw.Text(
                        vendeur['nom'] ?? 'Inconnu',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '$nombreVentes',
                        style: const pw.TextStyle(fontSize: 10),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        formatMonnaie.format(totalVentes),
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: vertPrimaire,
                          fontWeight: pw.FontWeight.bold,
                        ),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '$part%',
                        style: const pw.TextStyle(fontSize: 10),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

// Tableau des fournisseurs
  pw.Widget _buildFournisseursTable() {
    if (!widget.rapportMagasin.containsKey('entrees') ||
        !widget.rapportMagasin['entrees'].containsKey('graphiques') ||
        !widget.rapportMagasin['entrees']['graphiques'].containsKey('fournisseurs') ||
        (widget.rapportMagasin['entrees']['graphiques']['fournisseurs'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de fournisseur disponible'),
      );
    }

    final List<Map<String, dynamic>> fournisseurs =
        List<Map<String, dynamic>>.from(widget.rapportMagasin['entrees']['graphiques']['fournisseurs']);
    
    // Trier par valeur totale décroissante
    fournisseurs.sort((a, b) => (b['valeurTotale'] ?? 0).compareTo(a['valeurTotale'] ?? 0));

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: vertSecondaire,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 4,
                  child: pw.Text(
                    'Fournisseur',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Bons',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Valeur (FCFA)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: fournisseurs.length > 6 ? 6 : fournisseurs.length,
            itemBuilder: (context, index) {
              final fournisseur = fournisseurs[index];
              final valeurTotale = fournisseur['valeurTotale'] ?? 0;
              final nombreBons = fournisseur['nombreBons'] ?? 0;

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                ),
                padding: const pw.EdgeInsets.all(8),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 4,
                      child: pw.Text(
                        fournisseur['nom'] ?? 'Inconnu',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '$nombreBons',
                        style: const pw.TextStyle(fontSize: 10),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        formatMonnaie.format(valeurTotale),
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: vertPrimaire,
                          fontWeight: pw.FontWeight.bold,
                        ),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // Tableau des transferts
  pw.Widget _buildTransfertsTable() {
    if (!widget.rapportMagasin.containsKey('transferts')) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de transfert disponible'),
      );
    }

    final transfertsEntrants = widget.rapportMagasin['transferts']['entrants'];
    final transfertsSortants = widget.rapportMagasin['transferts']['sortants'];
    
    final totalEntrants = transfertsEntrants['total'] ?? 0;
    final totalSortants = transfertsSortants['total'] ?? 0;

    if (totalEntrants == 0 && totalSortants == 0) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucun transfert pour la période'),
      );
    }

    // Résumé sous forme de boîtes plutôt qu'un tableau
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
      children: [
        _buildTransfertBox(
          'Transferts entrants',
          totalEntrants,
          PdfColors.green50,
          vertPrimaire,
        ),
        _buildTransfertBox(
          'Transferts sortants',
          totalSortants,
          PdfColors.grey100,
          PdfColors.grey800,
        ),
      ],
    );
  }

  // Boîte pour afficher le nombre de transferts
  pw.Widget _buildTransfertBox(
    String title,
    int count,
    PdfColor bgColor,
    PdfColor textColor,
  ) {
    return pw.Container(
      width: 150,
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: bgColor,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: PdfColor.fromInt((textColor.toInt() & 0xFFFFFF) | (100 << 24)), width: 1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 12,
              color: textColor,
            ),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            count.toString(),
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: textColor,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }
}