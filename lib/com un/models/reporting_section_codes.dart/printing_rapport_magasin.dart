import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ImprimerPdfStatistiques extends StatefulWidget {
  const ImprimerPdfStatistiques({
    super.key,
    required this.dashboardData,
    required this.ventesData,
    required this.stockData,
    required this.mouvementsData,
    required this.ajustementsData,
    required this.stockMagasinADateData, // Nouvelle propriété pour les données d'historique
    required this.dateDebut,
    required this.dateFin,
    this.title = 'Rapport de statistiques',
    this.logoPath,
  });

  final Map<String, dynamic> dashboardData;
  final Map<String, dynamic> ventesData;
  final Map<String, dynamic> stockData;
  final Map<String, dynamic> mouvementsData;
  final Map<String, dynamic> ajustementsData;
  final Map<String, dynamic> stockMagasinADateData; // Données d'historique
  final DateTime dateDebut;
  final DateTime dateFin;
  final String title;
  final String? logoPath;

  @override
  State<ImprimerPdfStatistiques> createState() => _ImprimerPdfStatistiquesState();
}

class _ImprimerPdfStatistiquesState extends State<ImprimerPdfStatistiques> {
  bool _isLoading = true;
  String? _errorMessage;
  final formatMonnaie = NumberFormat("#,##0.00", "fr_FR");
  final formatDate = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _verifierDonnees();
  }

  // Vérifie la disponibilité des données
  Future<void> _verifierDonnees() async {
    setState(() => _isLoading = true);

    try {
      // Vérification simplifiée
      if (widget.logoPath != null) {
        try {
          await rootBundle.load(widget.logoPath!);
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
      pdfFileName: 'statistiques_${formatDate.format(widget.dateDebut)}_${formatDate.format(widget.dateFin)}.pdf',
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
          onPressed: (context, build, pageFormat) async {
            final bytes = await build(pageFormat);
            await Printing.sharePdf(
                bytes: bytes,
                filename: 'statistiques_${formatDate.format(widget.dateDebut)}_${formatDate.format(widget.dateFin)}.pdf');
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

  // Génère le graphique d'évolution des ventes
  pw.Widget _generateSalesChart() {
    List<Map<String, dynamic>> ventesJournalieres = [];

    if (widget.ventesData.containsKey('graphiques') &&
        widget.ventesData['graphiques'].containsKey('venteParJour')) {
      ventesJournalieres = List<Map<String, dynamic>>.from(
          widget.ventesData['graphiques']['venteParJour']);
    } else if (widget.dashboardData.containsKey('graphiques') &&
        widget.dashboardData['graphiques'].containsKey('evolutionVentes')) {
      ventesJournalieres = List<Map<String, dynamic>>.from(
          widget.dashboardData['graphiques']['evolutionVentes']);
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
                        color: PdfColors.blue400,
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
                    color: PdfColors.blue400,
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

  // Génère le PDF complet
  Future<Uint8List> _generatePdf(PdfPageFormat format, String title) async {
    final customPageFormat = format.copyWith(
      marginTop: 20.0,
      marginBottom: 20.0,
      marginLeft: 15.0,
      marginRight: 15.0,
    );

    final pdf = pw.Document(version: PdfVersion.pdf_1_5, compress: true);

    try {
      final String periodeStr = '${formatDate.format(widget.dateDebut)} au ${formatDate.format(widget.dateFin)}';

      // Chargement du logo
      pw.MemoryImage? logoImage;
      if (widget.logoPath != null) {
        try {
          final ByteData logoData = await rootBundle.load(widget.logoPath!);
          final Uint8List logoBytes = logoData.buffer.asUint8List();
          logoImage = pw.MemoryImage(logoBytes);
        } catch (e) {
          print('Erreur lors du chargement du logo: $e');
        }
      }

      final String magasinNom = _getMagasinNom();
      final kpiData = _extractKPIData();

      // Première page - Synthèse
      pdf.addPage(
        pw.Page(
          pageFormat: customPageFormat,
          build: (context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(10.0),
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
                                "RAPPORT STATISTIQUE",
                                style: pw.TextStyle(
                                  fontSize: 24,
                                  fontWeight: pw.FontWeight.bold,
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
                              pw.SizedBox(height: 5),
                              pw.Text(
                                "Généré le: ${formatDate.format(DateTime.now())}",
                                style: const pw.TextStyle(
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [],
                      ),
                    ],
                  ),

                  pw.SizedBox(height: 30),

                  // Résumé des KPIs
                  pw.Container(
                    color: PdfColors.orange50,
                    padding: const pw.EdgeInsets.all(15),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'INDICATEURS DE PERFORMANCE',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.orange900,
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

                  pw.SizedBox(height: 30),

                  // Section évolution des ventes
                  pw.Text(
                    'ÉVOLUTION DES VENTES',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _generateSalesChart(),

                  pw.SizedBox(height: 30),

                  // Produits les plus vendus
                  pw.Text(
                    'PRODUITS LES PLUS VENDUS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildTopProductsTable(),

                  pw.SizedBox(height: 30),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Column(
                      children: [
                        pw.Text(
                          "Rapport généré par gestion_apps",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Page 1/4",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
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

      // Deuxième page - Analyse des stocks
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
                      border: pw.Border(
                          bottom: pw.BorderSide(
                              width: 1, color: PdfColors.grey300)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "ANALYSE DES STOCKS",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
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

                  // Statistiques de stock
                  pw.Container(
                    color: PdfColors.blue50,
                    padding: const pw.EdgeInsets.all(15),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'ÉTAT DES STOCKS',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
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
                        
                        // Ajout des mouvements pour la période
                        pw.SizedBox(height: 15),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            _buildMovementSummaryBox('Entrées', _getTotalMouvementsPendant('entrees'), PdfColors.green100),
                            _buildMovementSummaryBox('Sorties', _getTotalMouvementsPendant('sorties'), PdfColors.red100),
                            _buildMovementSummaryBox('Transferts In', _getTotalMouvementsPendant('transfertsEntrants'), PdfColors.blue100),
                            _buildMovementSummaryBox('Transferts Out', _getTotalMouvementsPendant('transfertsSortants'), PdfColors.orange100),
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
                  _buildCriticalStockTable(),

                  pw.SizedBox(height: 20),

                  // Ajustements de stock
                  pw.Text(
                    'AJUSTEMENTS DE STOCK',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildAdjustmentsTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Column(
                      children: [
                        pw.Text(
                          "Rapport généré par gestion_apps",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Page 2/4",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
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

      // Troisième page - Performance des vendeurs et mouvements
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
                      border: pw.Border(bottom: pw.BorderSide(width: 1, color: PdfColors.grey300)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "PERFORMANCE ET MOUVEMENTS",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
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

                  // Tableau des performances des vendeurs
                  pw.Text(
                    'PERFORMANCE DES VENDEURS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildSellersPerformanceTable(),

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
                  _buildStockMovementsTable(),

                  pw.SizedBox(height: 20),

                  // Résumé des transferts
                  _buildTransfersTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Column(
                      children: [
                        pw.Text(
                          "Rapport généré par gestion_apps",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Page 3/4",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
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

      // NOUVELLE PAGE: Analyse historique des produits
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
                      border: pw.Border(bottom: pw.BorderSide(width: 1, color: PdfColors.grey300)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "ANALYSE HISTORIQUE DES PRODUITS",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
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

                  // KPI Section pour l'historique des produits
                  _buildProductHistoryKPISection(),
                  
                  pw.SizedBox(height: 20),
                  
                  // Tableau d'historique des produits
                  pw.Text(
                    'HISTORIQUE DES PRODUITS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildProductHistoryTable(),

                  pw.SizedBox(height: 20),
                  
                  // Tableau des produits avec le plus de mouvement
                  pw.Text(
                    'PRODUITS AVEC LE PLUS DE MOUVEMENTS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildProductWithMostMovementsTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Column(
                      children: [
                        pw.Text(
                          "Rapport généré par gestion_apps",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text(
                          "Page 4/4",
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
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

      return pdf.save();
    } catch (e, stack) {
      print('Erreur détaillée lors de la génération du PDF: $e');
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

  // Extraire les données KPI importantes (simplifié)
  Map<String, dynamic> _extractKPIData() {
    Map<String, dynamic> kpiData = {};

    // Chiffre d'affaires et tendances
    if (widget.dashboardData.containsKey('kpi') &&
        widget.dashboardData['kpi'].containsKey('chiffreAffaires')) {
      final caData = widget.dashboardData['kpi']['chiffreAffaires'];
      kpiData['chiffreAffaires'] = caData['valeur'] ?? 0;
      kpiData['tendanceCA'] = caData['tendance'] ?? '0%';
      kpiData['tendanceCAPositive'] = caData['tendancePositive'] ?? true;
    } else {
      kpiData['chiffreAffaires'] = 0;
      kpiData['tendanceCA'] = '0%';
      kpiData['tendanceCAPositive'] = true;
    }

    // Nombre de ventes
    if (widget.dashboardData.containsKey('kpi') &&
        widget.dashboardData['kpi'].containsKey('nombreVentes')) {
      final ventesData = widget.dashboardData['kpi']['nombreVentes'];
      kpiData['nombreVentes'] = ventesData['valeur'] ?? 0;
      kpiData['tendanceVentes'] = ventesData['tendance'] ?? '0%';
      kpiData['tendanceVentesPositive'] = ventesData['tendancePositive'] ?? true;
    } else if (widget.ventesData.containsKey('totaux')) {
      kpiData['nombreVentes'] = widget.ventesData['totaux']['nombreVentes'] ?? 0;
      kpiData['tendanceVentes'] = '0%';
      kpiData['tendanceVentesPositive'] = true;
    } else {
      kpiData['nombreVentes'] = 0;
      kpiData['tendanceVentes'] = '0%';
      kpiData['tendanceVentesPositive'] = true;
    }

    // Panier moyen
    if (widget.dashboardData.containsKey('kpi') &&
        widget.dashboardData['kpi'].containsKey('panierMoyen')) {
      final panierData = widget.dashboardData['kpi']['panierMoyen'];
      kpiData['panierMoyen'] = panierData['valeur'] ?? 0;
      kpiData['tendancePanier'] = panierData['tendance'] ?? '0%';
      kpiData['tendancePanierPositive'] = panierData['tendancePositive'] ?? true;
    } else if (widget.ventesData.containsKey('totaux')) {
      kpiData['panierMoyen'] = widget.ventesData['totaux']['moyenneMontantParVente'] ?? 0;
      kpiData['tendancePanier'] = '0%';
      kpiData['tendancePanierPositive'] = true;
    } else {
      kpiData['panierMoyen'] = 0;
      kpiData['tendancePanier'] = '0%';
      kpiData['tendancePanierPositive'] = true;
    }

    // Valeur du stock
    if (widget.dashboardData.containsKey('kpi') &&
        widget.dashboardData['kpi'].containsKey('valorisationStock')) {
      final stockData = widget.dashboardData['kpi']['valorisationStock'];
      kpiData['valeurStock'] = stockData['valeur'] ?? 0;
      kpiData['pourcentageCritique'] = stockData['pourcentageCritique'] ?? '0%';
    } else if (widget.stockData.containsKey('totaux')) {
      kpiData['valeurStock'] = widget.stockData['totaux']['valeurTotaleStock'] ?? 0;
      kpiData['pourcentageCritique'] = widget.stockData['totaux']['pourcentageCritique'] ?? '0%';
    } else {
      kpiData['valeurStock'] = 0;
      kpiData['pourcentageCritique'] = '0%';
    }

    // Stock critique
    if (widget.stockData.containsKey('totaux')) {
      kpiData['stockCritique'] = widget.stockData['totaux']['nombreProduitsStockCritique'] ?? 0;
      kpiData['nombreProduits'] = widget.stockData['totaux']['nombreProduits'] ?? 0;
    } else {
      kpiData['stockCritique'] = 0;
      kpiData['nombreProduits'] = 0;
    }

    // Taux de rotation
    if (widget.dashboardData.containsKey('kpi') &&
        widget.dashboardData['kpi'].containsKey('tauxRotation')) {
      kpiData['tauxRotation'] = widget.dashboardData['kpi']['tauxRotation']['valeur'] ?? '0';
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

  // Récupérer le nom du magasin
  String _getMagasinNom() {
    if (widget.dashboardData.containsKey('magasin') &&
        widget.dashboardData['magasin'].containsKey('nom')) {
      return widget.dashboardData['magasin']['nom'];
    } else if (widget.stockData.containsKey('magasin') &&
        widget.stockData['magasin'].containsKey('nom')) {
      return widget.stockData['magasin']['nom'];
    } else {
      return 'Magasin';
    }
  }

  // Récupère le total des mouvements pour un type spécifique
  num _getTotalMouvementsPendant(String type) {
    if (widget.stockMagasinADateData.containsKey('donnees') &&
        widget.stockMagasinADateData['donnees'].containsKey('mouvementsPendant')) {
      return widget.stockMagasinADateData['donnees']['mouvementsPendant'][type] ?? 0;
    }
    return 0;
  }

  // Construction d'une cellule KPI
  pw.Widget _buildKPICell(String title, String value, String trend, bool isPositive) {
    return pw.Container(
      width: 150,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        boxShadow: [
          pw.BoxShadow(
            color: PdfColors.grey300,
            offset: const PdfPoint(0, 1),
            blurRadius: 2,
          ),
        ],
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              color: PdfColors.grey700,
              fontSize: 12,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 14,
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
        boxShadow: [
          pw.BoxShadow(
            color: PdfColors.grey300,
            offset: const PdfPoint(0, 1),
            blurRadius: 2,
          ),
        ],
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              color: PdfColors.grey700,
              fontSize: 12,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // Construction d'une cellule résumant les mouvements
  pw.Widget _buildMovementSummaryBox(String title, num count, PdfColor bgColor) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.symmetric(horizontal: 5),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: bgColor,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              title,
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey800,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              count.toString(),
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tableau des produits les plus vendus
  pw.Widget _buildTopProductsTable() {
    if (!widget.ventesData.containsKey('graphiques') ||
        !widget.ventesData['graphiques'].containsKey('topProduits') ||
        (widget.ventesData['graphiques']['topProduits'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 100,
        child: pw.Text('Aucune donnée de produits vendus disponible'),
      );
    }

    final List<Map<String, dynamic>> topProduits =
        List<Map<String, dynamic>>.from(
            widget.ventesData['graphiques']['topProduits']);

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: PdfColors.grey200,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Montant (FCFA)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Part',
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
              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                  border: pw.Border(
                      bottom:
                          pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
                ),
                padding: const pw.EdgeInsets.all(8),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(produit['nom'] ?? 'Produit inconnu'),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        formatMonnaie.format(produit['montant'] ?? 0),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        produit['pourcentage'] ?? '0%',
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

  // Tableau des produits en stock critique
  pw.Widget _buildCriticalStockTable() {
    if (!widget.stockData.containsKey('produits') ||
        (widget.stockData['produits'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 100,
        child: pw.Text('Aucune donnée de stock disponible'),
      );
    }

    final List<Map<String, dynamic>> produits =
        List<Map<String, dynamic>>.from(widget.stockData['produits']);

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
            color: PdfColors.grey200,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Stock Actuel',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Seuil Critique',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Valeur Stock (FCFA)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount:
                produitsCritiques.length > 10 ? 10 : produitsCritiques.length,
            itemBuilder: (context, index) {
              final produit = produitsCritiques[index];
              final bool estNul = produit['estNul'] ?? false;

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: estNul
                      ? PdfColors.red50
                      : (index % 2 == 0 ? PdfColors.white : PdfColors.grey100),
                  border: pw.Border(
                      bottom:
                          pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
                ),
                padding: const pw.EdgeInsets.all(8),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(produit['nom'] ?? 'Produit inconnu'),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${produit['stockActuel']} ${produit['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                        style: estNul
                            ? const pw.TextStyle(color: PdfColors.red)
                            : null,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${produit['stockCritique']} ${produit['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        formatMonnaie.format(produit['valeurStock'] ?? 0),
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

  // Tableau des ajustements de stock (simplifié)
  pw.Widget _buildAdjustmentsTable() {
    if (!widget.ajustementsData.containsKey('ajustements') ||
        (widget.ajustementsData['ajustements'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucun ajustement de stock pour la période'),
      );
    }

    final List<Map<String, dynamic>> ajustements =
        List<Map<String, dynamic>>.from(widget.ajustementsData['ajustements']);

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: PdfColors.grey200,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Date',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Différence',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Motif',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau (simplifié)
          pw.ListView.builder(
            itemCount: ajustements.length > 8 ? 8 : ajustements.length,
            itemBuilder: (context, index) {
              final ajustement = ajustements[index];
              final difference = ajustement['difference'] ?? 0;
              final isPositive = difference >= 0;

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
                      flex: 2,
                      child: pw.Text(
                        _formatDateForPdf(ajustement['date']),
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        ajustement['nomProduit'] ?? 'Produit inconnu',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${isPositive ? '+' : ''}$difference ${ajustement['unite'] ?? ''}',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          color: isPositive
                              ? PdfColors.green700
                              : PdfColors.red700,
                          fontSize: 9,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        ajustement['motif'] ?? 'Non spécifié',
                        style: const pw.TextStyle(fontSize: 9),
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

  // Tableau des performances des vendeurs
  pw.Widget _buildSellersPerformanceTable() {
    if (!widget.dashboardData.containsKey('graphiques') ||
        !widget.dashboardData['graphiques'].containsKey('performance') ||
        (widget.dashboardData['graphiques']['performance'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de performance des vendeurs disponible'),
      );
    }

    final List<Map<String, dynamic>> vendeurs = List<Map<String, dynamic>>.from(
        widget.dashboardData['graphiques']['performance']);

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: PdfColors.orange100,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Vendeur',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Chiffre d\'Affaires',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Part',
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
              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                  border: pw.Border(
                      bottom:
                          pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
                ),
                padding: const pw.EdgeInsets.all(8),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(vendeur['nom'] ?? 'Vendeur inconnu'),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        formatMonnaie.format(vendeur['montant'] ?? 0),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        vendeur['pourcentage'] ?? '0%',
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

  // Tableau des mouvements de stock (simplifié)
  pw.Widget _buildStockMovementsTable() {
    if (!widget.mouvementsData.containsKey('produits')) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de mouvements de stock disponible'),
      );
    }

    List<Map<String, dynamic>> produitsEntrants = [];
    List<Map<String, dynamic>> produitsSortants = [];

    if (widget.mouvementsData['produits'].containsKey('entrants')) {
      produitsEntrants = List<Map<String, dynamic>>.from(
          widget.mouvementsData['produits']['entrants']);
    }

    if (widget.mouvementsData['produits'].containsKey('sortants')) {
      produitsSortants = List<Map<String, dynamic>>.from(
          widget.mouvementsData['produits']['sortants']);
    }

    if (produitsEntrants.isEmpty && produitsSortants.isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucun mouvement de stock pour la période'),
      );
    }

    // Limiter à 5 produits de chaque catégorie
    final produitsAEntrees = produitsEntrants.take(5).toList();
    final produitsASorties = produitsSortants.take(5).toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Tableau des entrées
        if (produitsAEntrees.isNotEmpty) ...[
          pw.Text(
            'Produits les plus entrés',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 12,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Column(
              children: [
                // En-tête
                pw.Container(
                  color: PdfColors.blue100,
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                          'Produit',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          'Quantité Totale',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),

                // Données
                pw.ListView.builder(
                  itemCount: produitsAEntrees.length,
                  itemBuilder: (context, index) {
                    final produit = produitsAEntrees[index];
                    return pw.Container(
                      decoration: pw.BoxDecoration(
                        color: index % 2 == 0
                            ? PdfColors.white
                            : PdfColors.grey100,
                        border: pw.Border(
                            bottom: pw.BorderSide(
                                color: PdfColors.grey300, width: 0.5)),
                      ),
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Row(
                        children: [pw.Expanded(
                            flex: 3,
                            child: pw.Text(
                              produit['nom'] ?? 'Produit inconnu',
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                          ),
                          pw.Expanded(
                            flex: 2,
                            child: pw.Text(
                              '${produit['quantiteTotale']} ${produit['unite'] ?? ''}',
                              style: const pw.TextStyle(fontSize: 10),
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
          ),
        ],

        pw.SizedBox(height: 15),

        // Tableau des sorties
        if (produitsASorties.isNotEmpty) ...[
          pw.Text(
            'Produits les plus sortis',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 12,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Column(
              children: [
                // En-tête
                pw.Container(
                  color: PdfColors.green100,
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                          'Produit',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          'Quantité Totale',
                          style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold, fontSize: 10),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),

                // Données
                pw.ListView.builder(
                  itemCount: produitsASorties.length,
                  itemBuilder: (context, index) {
                    final produit = produitsASorties[index];
                    return pw.Container(
                      decoration: pw.BoxDecoration(
                        color: index % 2 == 0
                            ? PdfColors.white
                            : PdfColors.grey100,
                        border: pw.Border(
                            bottom: pw.BorderSide(
                                color: PdfColors.grey300, width: 0.5)),
                      ),
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Row(
                        children: [
                          pw.Expanded(
                            flex: 3,
                            child: pw.Text(
                              produit['nom'] ?? 'Produit inconnu',
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                          ),
                          pw.Expanded(
                            flex: 2,
                            child: pw.Text(
                              '${produit['quantiteTotale']} ${produit['unite'] ?? ''}',
                              style: const pw.TextStyle(fontSize: 10),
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
          ),
        ],
      ],
    );
  }

  // Tableau des transferts
  pw.Widget _buildTransfersTable() {
    if (!widget.mouvementsData.containsKey('totaux') ||
        (!widget.mouvementsData['totaux'].containsKey('entrants') &&
            !widget.mouvementsData['totaux'].containsKey('sortants'))) {
      return pw.Container(
        height: 0,
        width: 0,
      );
    }

    final entrants = widget.mouvementsData['totaux']['entrants'] ?? 0;
    final sortants = widget.mouvementsData['totaux']['sortants'] ?? 0;

    if (entrants == 0 && sortants == 0) {
      return pw.Container(
        height: 0,
        width: 0,
      );
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'RÉSUMÉ DES TRANSFERTS',
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            _buildTransferSummaryBox('Transferts Entrants', entrants,
                PdfColors.green100, PdfColors.green800),
            pw.SizedBox(width: 20),
            _buildTransferSummaryBox('Transferts Sortants', sortants,
                PdfColors.blue100, PdfColors.blue800),
          ],
        ),
      ],
    );
  }

  // Boîte de résumé des transferts
  pw.Widget _buildTransferSummaryBox(
      String title, int count, PdfColor bgColor, PdfColor textColor) {
    return pw.Container(
      width: 200,
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: bgColor,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(
            color:
                PdfColor.fromInt((textColor.toInt() & 0xFFFFFF) | 0x20FFFFFF),
            width: 1),
      ),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            count.toString(),
            style: pw.TextStyle(
              color: textColor,
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // NOUVELLES FONCTIONS POUR L'ANALYSE HISTORIQUE DES PRODUITS

  // Section KPI pour l'historique des produits
  pw.Widget _buildProductHistoryKPISection() {
    if (!widget.stockMagasinADateData.containsKey('donnees')) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée historique disponible'),
      );
    }

    // Extraire les données de mouvement
    final mouvementsPendant = widget.stockMagasinADateData['donnees']['mouvementsPendant'] ?? {};
    final entrees = mouvementsPendant['entrees'] ?? 0;
    final sorties = mouvementsPendant['sorties'] ?? 0;
    final transfertsEntrants = mouvementsPendant['transfertsEntrants'] ?? 0;
    final transfertsSortants = mouvementsPendant['transfertsSortants'] ?? 0;
    final ajustementsPositifs = mouvementsPendant['ajustementsPositifs'] ?? 0;
    final ajustementsNegatifs = mouvementsPendant['ajustementsNegatifs'] ?? 0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'RÉSUMÉ DES MOUVEMENTS PRODUITS',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey800,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            children: [
              _buildHistoryKPI('Entrées', entrees, PdfColors.green700),
              _buildHistoryKPI('Ventes', sorties, PdfColors.blue700),
              _buildHistoryKPI('Transf. IN', transfertsEntrants, PdfColors.orange700),
              _buildHistoryKPI('Transf. OUT', transfertsSortants, PdfColors.red700),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            children: [
              _buildHistoryKPI('Ajust. +', ajustementsPositifs, PdfColors.green700),
              _buildHistoryKPI('Ajust. -', ajustementsNegatifs, PdfColors.red700),
              _buildHistoryKPI(
                'Bilan', 
                entrees + transfertsEntrants + ajustementsPositifs - sorties - transfertsSortants - ajustementsNegatifs,
                PdfColors.purple700
              ),
              pw.Container(width: 70), // Espace pour équilibrer
            ],
          ),
        ],
      ),
    );
  }

  // KPI pour l'historique des produits
  pw.Widget _buildHistoryKPI(String title, num value, PdfColor color) {
    return pw.Container(
      width: 70,
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        border: pw.Border.all(color: PdfColor.fromInt((color.toInt() & 0xFFFFFF) | (100 << 24))),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 9,
              color: color,
            ),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            value.toString(),
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Tableau d'historique des produits
  pw.Widget _buildProductHistoryTable() {
    if (!widget.stockMagasinADateData.containsKey('donnees') || 
        !widget.stockMagasinADateData['donnees'].containsKey('produits')) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée historique disponible'),
      );
    }

    final List<Map<String, dynamic>> produits = 
        List<Map<String, dynamic>>.from(widget.stockMagasinADateData['donnees']['produits']);

    if (produits.isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucun produit trouvé pour la période'),
      );
    }

    // Trier les produits par valeur de stock
    produits.sort((a, b) => (b['valeurStock'] as num).compareTo(a['valeurStock'] as num));
    
    // Limiter à 12 produits pour la page
    final produitsAffiches = produits.take(12).toList();

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: PdfColors.purple100,
            padding: const pw.EdgeInsets.all(6),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Stock Actuel',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Entrées',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Sorties',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Valeur Stock',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: produitsAffiches.length,
            itemBuilder: (context, index) {
              final produit = produitsAffiches[index];
              final mouvements = produit['mouvementsPendant'] ?? {};
              
              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        produit['nom'] ?? 'Produit inconnu',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${produit['stockADate']} ${produit['unite'] ?? ''}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${mouvements['entrees'] ?? 0}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${mouvements['sorties'] ?? 0}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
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

  // Tableau des produits avec le plus de mouvements
  pw.Widget _buildProductWithMostMovementsTable() {
    if (!widget.stockMagasinADateData.containsKey('donnees') || 
        !widget.stockMagasinADateData['donnees'].containsKey('produits')) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée historique disponible'),
      );
    }

    final List<Map<String, dynamic>> produits = 
        List<Map<String, dynamic>>.from(widget.stockMagasinADateData['donnees']['produits']);

    if (produits.isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucun produit trouvé pour la période'),
      );
    }

    // Calculer le total des mouvements pour chaque produit
    for (var produit in produits) {
      final mouvements = produit['mouvementsPendant'] ?? {};
      final entrees = mouvements['entrees'] ?? 0;
      final sorties = mouvements['sorties'] ?? 0;
      final transfertsEntrants = mouvements['transfertsEntrants'] ?? 0;
      final transfertsSortants = mouvements['transfertsSortants'] ?? 0;
      final ajustementsPositifs = mouvements['ajustementsPositifs'] ?? 0;
      final ajustementsNegatifs = mouvements['ajustementsNegatifs'] ?? 0;
      
      produit['totalMouvements'] = entrees + sorties + transfertsEntrants + 
                                   transfertsSortants + ajustementsPositifs + ajustementsNegatifs;
    }

    // Trier par total des mouvements
    produits.sort((a, b) => (b['totalMouvements'] as num).compareTo(a['totalMouvements'] as num));
    
    // Prendre les 8 produits avec le plus de mouvements
    final produitsAvecMouvements = produits.take(8).toList();

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: PdfColors.blue100,
            padding: const pw.EdgeInsets.all(6),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Entrées',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Sorties',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Transf. IN',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Transf. OUT',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Total',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: produitsAvecMouvements.length,
            itemBuilder: (context, index) {
              final produit = produitsAvecMouvements[index];
              final mouvements = produit['mouvementsPendant'] ?? {};
              
              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: index % 2 == 0 ? PdfColors.white : PdfColors.grey100,
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        produit['nom'] ?? 'Produit inconnu',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${mouvements['entrees'] ?? 0}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${mouvements['sorties'] ?? 0}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${mouvements['transfertsEntrants'] ?? 0}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${mouvements['transfertsSortants'] ?? 0}',
                        style: const pw.TextStyle(fontSize: 9),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '${produit['totalMouvements']}',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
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

  // Utilitaire pour formater les dates
  String _formatDateForPdf(dynamic date) {
    if (date is DateTime) {
      return formatDate.format(date);
    }
    return 'Date inconnue';
  }
}