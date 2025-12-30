import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class RapportGlobalPDF extends StatefulWidget {
  final Map<String, dynamic> rapportGlobal;
  final String periodeType;
  final DateTime dateDebut;
  final DateTime dateFin;

  const RapportGlobalPDF({
    Key? key,
    required this.rapportGlobal,
    required this.periodeType,
    required this.dateDebut,
    required this.dateFin,
  }) : super(key: key);

  @override
  State<RapportGlobalPDF> createState() => _RapportGlobalPDFState();
}

class _RapportGlobalPDFState extends State<RapportGlobalPDF> {
  bool _isLoading = true;
  String? _errorMessage;
  final formatMonnaie = NumberFormat("#,##0", "fr_FR");
  final formatDate = DateFormat('dd/MM/yyyy');

  // Couleurs de base pour le PDF
  static const PdfColor primaire = PdfColors.green700;
  static const PdfColor secondaire = PdfColors.green100;
  static const PdfColor accentColor = PdfColors.orange;
  static const PdfColor texteNormal = PdfColors.white;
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
      if (widget.rapportGlobal.isEmpty) {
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
        title: const Text('Rapport Global de l\'Entreprise'),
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
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
            ),
            SizedBox(height: 16),
            Text('Préparation du rapport global...'),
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
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return PdfPreview(
      build: (format) => _genererPDF(format),
      pdfFileName:
          'rapport_global_${formatDate.format(widget.dateDebut)}_${formatDate.format(widget.dateFin)}.pdf',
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
                filename:
                    'rapport_global_${formatDate.format(widget.dateDebut)}_${formatDate.format(widget.dateFin)}.pdf');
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
  } // Méthode principale pour générer le PDF

  Future<Uint8List> _genererPDF(PdfPageFormat format) async {
    final customPageFormat = format.copyWith(
      marginTop: 20.0,
      marginBottom: 20.0,
      marginLeft: 15.0,
      marginRight: 15.0,
    );

    final pdf = pw.Document(version: PdfVersion.pdf_1_5, compress: true);

    try {
      final String periodeStr =
          '${formatDate.format(widget.dateDebut)} au ${formatDate.format(widget.dateFin)}';
      final String periodeLabel = _getPeriodeLabel();
      final kpiData = _extraireKPIData();
      final int nombreMagasins =
          widget.rapportGlobal['metadata']?['nombreMagasins'] ?? 0;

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
                      border: pw.Border(
                          bottom: pw.BorderSide(width: 1, color: texteLeger)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              "RAPPORT GLOBAL D'ACTIVITÉ",
                              style: pw.TextStyle(
                                fontSize: 24,
                                fontWeight: pw.FontWeight.bold,
                                color: primaire,
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              "Période: $periodeLabel",
                              style: pw.TextStyle(
                                fontSize: 16,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              "Du $periodeStr",
                              style: const pw.TextStyle(
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Text(
                              "Généré le: ${formatDate.format(DateTime.now())}",
                              style: const pw.TextStyle(
                                fontSize: 12,
                                color: texteLeger,
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              "$nombreMagasins magasins",
                              style: pw.TextStyle(
                                fontSize: 14,
                                fontWeight: pw.FontWeight.bold,
                                color: primaire,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),

                  // Résumé des KPIs
                  pw.Container(
                    padding: const pw.EdgeInsets.all(15),
                    decoration: pw.BoxDecoration(
                      color: secondaire,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(5)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'INDICATEURS CLÉS DE PERFORMANCE',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: primaire,
                          ),
                        ),
                        pw.SizedBox(height: 15),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            _buildKPICell(
                              'Chiffre d\'Affaires',
                              '${formatMonnaie.format(kpiData['chiffreAffaires'])} FCFA',
                              '',
                              true,
                            ),
                            _buildKPICell(
                              'Ventes',
                              '${formatMonnaie.format(kpiData['nombreVentes'])}',
                              '',
                              true,
                            ),
                            _buildKPICell(
                              'Panier Moyen',
                              '${formatMonnaie.format(kpiData['panierMoyen'])} FCFA',
                              '',
                              true,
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
                              'Entrées Stock',
                              '${formatMonnaie.format(kpiData['entreesStock'])} FCFA',
                              '',
                              true,
                            ),
                            _buildKPICell(
                              'Ratio E/V',
                              '${kpiData['ratioEntreesVentes']}',
                              kpiData['ratioEVInterpretation'] ?? '',
                              kpiData['ratioEVPositif'] ?? true,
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

                  // Répartition des ventes par magasin
                  pw.Text(
                    'RÉPARTITION DES VENTES PAR MAGASIN',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildVentesParMagasinChart(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      "Page 1/4 - gestion_apps",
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

      // Deuxième page - Analyse du stock et mouvements globaux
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
                          bottom: pw.BorderSide(width: 1, color: texteLeger)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "ANALYSE DES STOCKS ET MOUVEMENTS",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: primaire,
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

                  // État global des stocks
                  pw.Text(
                    'ÉTAT DES STOCKS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildStockGlobalChart(),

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

                  pw.SizedBox(height: 20),

                  // Tableau des produits en stock critique
                  pw.Text(
                    'PRODUITS EN STOCK CRITIQUE',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildProduitsCritiquesTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      "Page 2/4 - gestion_apps",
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

      // Troisième page - Top magasins et top vendeurs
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
                          bottom: pw.BorderSide(width: 1, color: texteLeger)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "PERFORMANCE PAR MAGASIN ET VENDEUR",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: primaire,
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

                  // Top magasins
                  pw.Text(
                    'TOP MAGASINS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildTopMagasinsTable(),

                  pw.SizedBox(height: 20),

                  // Top vendeurs
                  pw.Text(
                    'TOP VENDEURS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildTopVendeursTable(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      "Page 3/4 - gestion_apps",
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

      // Quatrième page - Top produits et tendances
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
                          bottom: pw.BorderSide(width: 1, color: texteLeger)),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "TOP PRODUITS ET TENDANCES",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: primaire,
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

                  // Top produits
                  pw.Text(
                    'PRODUITS LES PLUS VENDUS',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildTopProduitsTable(),

                  pw.SizedBox(height: 20),

                  // Répartition par catégorie
                  pw.Text(
                    'RÉPARTITION DES VENTES PAR CATÉGORIE',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  _buildCategoriesRepartitionChart(),

                  pw.SizedBox(height: 20),

                  // Informations additionnelles
                  _buildAdditionalInfo(),

                  pw.Spacer(),

                  // Pied de page
                  pw.Container(
                    alignment: pw.Alignment.center,
                    child: pw.Text(
                      "Page 4/4 - gestion_apps",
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
  } // Construction d'une cellule KPI

  pw.Widget _buildKPICell(
      String title, String value, String trend, bool isPositive) {
    return pw.Container(
      width: 150,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        border: pw.Border.all(
            color:
                PdfColor.fromInt((primaire.toInt() & 0xFFFFFF) | (100 << 24))),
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
              color: primaire,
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
        border: pw.Border.all(
            color:
                PdfColor.fromInt((primaire.toInt() & 0xFFFFFF) | (100 << 24))),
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
              color: primaire,
            ),
          ),
        ],
      ),
    );
  }

  // Retourne le label à afficher pour la période sélectionnée
  String _getPeriodeLabel() {
    switch (widget.periodeType) {
      case 'today':
        return "Aujourd'hui";
      case 'yesterday':
        return "Hier";
      case 'day_before_yesterday':
        return "Avant-hier";
      case 'last_3_days':
        return "3 derniers jours";
      case 'last_5_days':
        return "5 derniers jours";
      case 'last_7_days':
        return "7 derniers jours";
      case 'last_15_days':
        return "15 derniers jours";
      case 'last_30_days':
        return "30 derniers jours";
      case 'last_90_days':
        return "90 derniers jours";
      case 'last_180_days':
        return "180 derniers jours";
      case 'last_365_days':
        return "365 derniers jours";
      case 'current_month':
        return "Mois en cours";
      case 'previous_month':
        return "Mois précédent";
      case 'current_quarter':
        return "Trimestre en cours";
      case 'previous_quarter':
        return "Trimestre précédent";
      case 'current_year':
        return "Année en cours";
      case 'previous_year':
        return "Année précédente";
      default:
        // Traitement pour les périodes personnalisées
        if (widget.periodeType.startsWith('custom_')) {
          return "Période personnalisée";
        }
        return "Période définie";
    }
  }

  // Extraire les données KPI importantes
  Map<String, dynamic> _extraireKPIData() {
    Map<String, dynamic> kpiData = {};
    final totaux = widget.rapportGlobal['totaux'] ?? {};
    final ventesData = totaux['ventes'] ?? {};
    final stockData = totaux['stock'] ?? {};
    final entreesData = totaux['entrees'] ?? {};

    // Chiffre d'affaires
    kpiData['chiffreAffaires'] = ventesData['montant'] ?? 0;

    // Nombre de ventes
    kpiData['nombreVentes'] = ventesData['nombreVentes'] ?? 0;

    // Panier moyen
    kpiData['panierMoyen'] = ventesData['panierMoyen'] ?? 0;
    if (kpiData['panierMoyen'] == 0 &&
        kpiData['nombreVentes'] > 0 &&
        kpiData['chiffreAffaires'] > 0) {
      kpiData['panierMoyen'] =
          kpiData['chiffreAffaires'] / kpiData['nombreVentes'];
    }

    // Valeur du stock
    kpiData['valeurStock'] = stockData['valeur'] ?? 0;

    // Entrées stock
    kpiData['entreesStock'] = entreesData['valeur'] ?? 0;

    // Ratio Entrées/Ventes
    kpiData['ratioEntreesVentes'] = '0';
    kpiData['ratioEVInterpretation'] = '';
    kpiData['ratioEVPositif'] = true;

    if (kpiData['chiffreAffaires'] > 0) {
      double ratio = kpiData['entreesStock'] / kpiData['chiffreAffaires'];
      kpiData['ratioEntreesVentes'] = ratio.toStringAsFixed(2);

      // Interprétation du ratio
      if (ratio > 0.9 && ratio < 1.1) {
        kpiData['ratioEVInterpretation'] = 'Équilibré';
        kpiData['ratioEVPositif'] = true;
      } else if (ratio <= 0.9) {
        kpiData['ratioEVInterpretation'] = 'Sous-appro.';
        kpiData['ratioEVPositif'] = false;
      } else {
        // ratio > 1.1
        kpiData['ratioEVInterpretation'] = 'Sur-appro.';
        kpiData['ratioEVPositif'] = false;
      }
    }

    // Stock critique
    kpiData['stockCritique'] = stockData['nombreProduitsStockCritique'] ?? 0;
    kpiData['nombreProduits'] = stockData['nombreProduitsTotal'] ?? 0;
    kpiData['pourcentageCritique'] = stockData['pourcentageCritique'] ?? '0%';

    return kpiData;
  }

  // Génère le graphique d'évolution des ventes
  pw.Widget _generateVentesChart() {
    List<Map<String, dynamic>> ventesJournalieres = [];

    if (widget.rapportGlobal.containsKey('graphiques') &&
        widget.rapportGlobal['graphiques']
            .containsKey('evolutionVentesGlobale')) {
      ventesJournalieres = List<Map<String, dynamic>>.from(
          widget.rapportGlobal['graphiques']['evolutionVentesGlobale']);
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

    // Limiter le nombre de points affichés
    List<Map<String, dynamic>> displayData = ventesJournalieres;
    if (ventesJournalieres.length > 15) {
      // Prendre les 15 derniers jours si trop de données
      displayData = ventesJournalieres.sublist(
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
              children: List.generate(displayData.length, (index) {
                final item = displayData[index];
                num montant = item['montant'] ?? 0;
                final double barHeight =
                    montant > 0 ? (montant / maxValue * graphHeight * 0.9) : 1;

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
                        color: primaire,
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
                    color: primaire,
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

  // Graphique de répartition des ventes par magasin
  pw.Widget _buildVentesParMagasinChart() {
    if (!widget.rapportGlobal.containsKey('graphiques') ||
        !widget.rapportGlobal['graphiques'].containsKey('ventesParMagasin') ||
        (widget.rapportGlobal['graphiques']['ventesParMagasin'] as List)
            .isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de vente par magasin disponible'),
      );
    }

    final List<Map<String, dynamic>> ventesParMagasin =
        List<Map<String, dynamic>>.from(
            widget.rapportGlobal['graphiques']['ventesParMagasin']);

    // Trier par montant décroissant
    ventesParMagasin
        .sort((a, b) => (b['montant'] ?? 0).compareTo(a['montant'] ?? 0));

    // Limiter à 8 magasins maximum pour la lisibilité
    final displayData = ventesParMagasin.length > 8
        ? ventesParMagasin.sublist(0, 8)
        : ventesParMagasin;

    final double graphHeight = 200;
    final double maxValue = displayData.isNotEmpty
        ? (displayData[0]['montant'] ?? 1).toDouble()
        : 1.0;

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        color: PdfColors.grey50,
      ),
      padding: const pw.EdgeInsets.all(10),
      height: graphHeight + 60,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            height: graphHeight,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: List.generate(displayData.length, (index) {
                final magasin = displayData[index];
                num montant = magasin['montant'] ?? 0;
                final double barHeight =
                    montant > 0 ? (montant / maxValue * graphHeight * 0.9) : 1;

                String magasinNom = magasin['magasinNom'] ?? 'Inconnu';
                String shortName = _shortenName(magasinNom, 10);

                final double barWidth = 18;
                final PdfColor barColor =
                    index % 2 == 0 ? primaire : accentColor;

                return pw.Expanded(
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.end,
                    children: [
                      pw.Text(
                        formatMonnaie.format(montant),
                        style: const pw.TextStyle(fontSize: 7),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Container(
                        width: barWidth,
                        height: barHeight,
                        color: barColor,
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        shortName,
                        style: const pw.TextStyle(fontSize: 7),
                        textAlign: pw.TextAlign.center,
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
              pw.Text(
                'Top ${displayData.length} magasins par chiffre d\'affaires',
                style:
                    pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
              if (displayData.length < ventesParMagasin.length)
                pw.Text(
                  '(${ventesParMagasin.length - displayData.length} autres magasins non affichés)',
                  style: const pw.TextStyle(fontSize: 10, color: texteLeger),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Fonction pour raccourcir les noms longs
  String _shortenName(String name, int maxLength) {
    if (name.length <= maxLength) return name;

    final words = name.split(' ');
    if (words.length == 1) {
      return name.substring(0, maxLength);
    }

    String shortened = '';
    for (var word in words) {
      // Utiliser les initiales pour les mots longs
      if (word.length > 3) {
        shortened += word[0];
      } else {
        shortened += word;
      }
      shortened += ' ';

      // Vérifier si on a atteint la longueur maximale
      if (shortened.length >= maxLength - 1) break;
    }

    return shortened.trim();
  }

  // Graphique de l'état des stocks par catégorie
  pw.Widget _buildStockGlobalChart() {
    final stockData = widget.rapportGlobal['totaux']?['stock'] ?? {};
    final stockParCategorie =
        widget.rapportGlobal['graphiques']?['stockParCategorie'] ?? [];

    if (stockParCategorie.isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de stock par catégorie disponible'),
      );
    }

    // Extraire les données pour le graphique en camembert (représentation simplifiée)
    final List<Map<String, dynamic>> categories =
        List<Map<String, dynamic>>.from(stockParCategorie);
    categories.sort((a, b) => (b['valeur'] ?? 0).compareTo(a['valeur'] ?? 0));

    // Limiter à 5 catégories principales + "Autres"
    final displayCategories =
        categories.length > 5 ? categories.sublist(0, 5) : categories;

    // Calculer le total "Autres" si nécessaire
    double otherValue = 0;
    if (categories.length > 5) {
      for (int i = 5; i < categories.length; i++) {
        otherValue += categories[i]['valeur'] ?? 0;
      }
    }

    // Préparer les données pour l'affichage
    final List<Map<String, dynamic>> chartData = [];
    double totalValue = 0;

    for (var cat in displayCategories) {
      chartData.add({
        'categorie': cat['categorie'] ?? 'Inconnu',
        'valeur': cat['valeur'] ?? 0,
      });
      totalValue += cat['valeur'] ?? 0;
    }

    if (otherValue > 0) {
      chartData.add({
        'categorie': 'Autres',
        'valeur': otherValue,
      });
      totalValue += otherValue;
    }

    // Liste des couleurs pour les sections
    final List<PdfColor> colors = [
      primaire,
      accentColor,
      PdfColors.green700,
      PdfColors.purple700,
      PdfColors.teal700,
      PdfColors.grey700,
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: secondaire,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Valeur totale du stock',
                    style: const pw.TextStyle(
                      fontSize: 12,
                      color: texteLeger,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    '${formatMonnaie.format(stockData['valeur'] ?? 0)} FCFA',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: primaire,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Produits en stock critique',
                    style: const pw.TextStyle(
                      fontSize: 12,
                      color: texteLeger,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    '${stockData['nombreProduitsStockCritique'] ?? 0} sur ${stockData['nombreProduitsTotal'] ?? 0}',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ],
          ),

          pw.SizedBox(height: 20),

          // Représentation graphique sous forme de barres horizontales
          pw.Column(
            children: List.generate(chartData.length, (index) {
              final item = chartData[index];
              final double percentage =
                  totalValue > 0 ? (item['valeur'] / totalValue * 100) : 0;

              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Row(
                          children: [
                            pw.Container(
                              width: 12,
                              height: 12,
                              color: colors[index % colors.length],
                            ),
                            pw.SizedBox(width: 5),
                            pw.Text(
                              item['categorie'],
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                        pw.Text(
                          '${percentage.toStringAsFixed(1)}% (${formatMonnaie.format(item['valeur'])} FCFA)',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 2),
                    pw.Container(
                      height: 8,
                      width: percentage * 4, // Échelle de 400 points
                      color: colors[index % colors.length],
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  } // Tableau des mouvements de stock

  pw.Widget _buildMouvementsStockTable() {
    // Vérifier si on a des données de mouvements de stock
    final mouvementsStock = widget.rapportGlobal['mouvementsStock'];
    if (mouvementsStock == null ||
        !mouvementsStock.containsKey('produits') ||
        (mouvementsStock['produits'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de mouvement disponible'),
      );
    }

    // Récupérer les totaux globaux
    final totauxGlobaux = mouvementsStock['totauxGlobaux'] ?? {};

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        color: PdfColors.white,
      ),
      child: pw.Column(
        children: [
          // Résumé des mouvements
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            color: secondaire,
            child: pw.Column(
              children: [
                pw.Text(
                  'RÉSUMÉ DES MOUVEMENTS',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 14,
                    color: primaire,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMouvementCell(
                      'Stock Initial',
                      totauxGlobaux['stockInitial']?['quantite'] ?? 0,
                      totauxGlobaux['stockInitial']?['valeur'] ?? 0,
                    ),
                    _buildMouvementCell(
                      'Entrées',
                      totauxGlobaux['entrees']?['quantite'] ?? 0,
                      totauxGlobaux['entrees']?['valeur'] ?? 0,
                      isPositif: true,
                    ),
                    _buildMouvementCell(
                      'Ventes',
                      totauxGlobaux['ventes']?['quantite'] ?? 0,
                      totauxGlobaux['ventes']?['valeur'] ?? 0,
                      isPositif: false,
                    ),
                    _buildMouvementCell(
                      'Transferts',
                      (totauxGlobaux['transfertsEntrants']?['quantite'] ?? 0) -
                          (totauxGlobaux['transfertsSortants']?['quantite'] ??
                              0),
                      (totauxGlobaux['transfertsEntrants']?['valeur'] ?? 0) -
                          (totauxGlobaux['transfertsSortants']?['valeur'] ?? 0),
                    ),
                    _buildMouvementCell(
                      'Ajustements',
                      (totauxGlobaux['ajustements']?['augmentations'] ?? 0) -
                          (totauxGlobaux['ajustements']?['diminutions'] ?? 0),
                      0, // Pas de valeur pour les ajustements
                    ),
                    _buildMouvementCell(
                      'Stock Final',
                      totauxGlobaux['stockFinal']?['quantite'] ?? 0,
                      totauxGlobaux['stockFinal']?['valeur'] ?? 0,
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 15),

          // Tableau des produits avec les mouvements les plus importants
          pw.Text(
            'PRODUITS AVEC LES MOUVEMENTS LES PLUS IMPORTANTS',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 12,
            ),
          ),
          pw.SizedBox(height: 5),

          // En-tête du tableau
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 5),
            color: fondTableau,
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 4,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 10),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Stock Initial',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Entrées',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Ventes',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Stock Final',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Variation',
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 10),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          // Corps du tableau
          _buildMouvementsProduitsRows(mouvementsStock['produits']),
        ],
      ),
    );
  }

  // Construire les lignes du tableau de mouvement produits
  pw.Widget _buildMouvementsProduitsRows(List<dynamic> produits) {
    if (produits.isEmpty) {
      return pw.Container(
        height: 30,
        alignment: pw.Alignment.center,
        child: pw.Text('Aucun produit avec des mouvements'),
      );
    }

    // Trier les produits par quantité de mouvements
    final sortedProduits = List<Map<String, dynamic>>.from(produits);
    sortedProduits.sort((a, b) {
      final variationA = (a['stockFinal']?['quantite'] ?? 0) -
          (a['stockInitial']?['quantite'] ?? 0);
      final variationB = (b['stockFinal']?['quantite'] ?? 0) -
          (b['stockInitial']?['quantite'] ?? 0);
      return variationB.abs().compareTo(variationA.abs());
    });

    // Limiter à 10 produits pour la lisibilité
    final displayProduits = sortedProduits.length > 10
        ? sortedProduits.sublist(0, 10)
        : sortedProduits;

    return pw.Column(
      children: List.generate(displayProduits.length, (index) {
        final produit = displayProduits[index];
        final stockInitial = produit['stockInitial']?['quantite'] ?? 0;
        final stockFinal = produit['stockFinal']?['quantite'] ?? 0;
        final entrees = produit['entrees']?['quantite'] ?? 0;
        final ventes = produit['ventes']?['quantite'] ?? 0;
        final variation = stockFinal - stockInitial;

        // Calcul du pourcentage de variation
        String variationPct = stockInitial != 0
            ? '${(variation / stockInitial * 100).toStringAsFixed(1)}%'
            : 'N/A';

        // Déterminer la couleur de la variation
        final PdfColor variationColor = variation > 0
            ? PdfColors.green700
            : (variation < 0 ? PdfColors.red700 : PdfColors.grey700);

        return pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 5),
          color: index % 2 == 0 ? PdfColors.white : fondTableau,
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 4,
                child: pw.Text(
                  produit['nom'] ?? 'Inconnu',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  stockInitial.toString(),
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  entrees.toString(),
                  style: const pw.TextStyle(
                      fontSize: 9, color: PdfColors.green700),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  ventes.toString(),
                  style:
                      const pw.TextStyle(fontSize: 9, color: PdfColors.red700),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  stockFinal.toString(),
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.center,
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  '$variation ($variationPct)',
                  style: pw.TextStyle(fontSize: 9, color: variationColor),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // Cellule pour afficher un type de mouvement
  pw.Widget _buildMouvementCell(String title, num quantite, num valeur,
      {bool? isPositif}) {
    final bool hasSign = isPositif != null;
    final String signe = hasSign ? (isPositif ? '+' : '-') : '';
    final PdfColor valueColor = hasSign
        ? (isPositif ? PdfColors.green700 : PdfColors.red700)
        : primaire;

    return pw.Container(
      width: 80,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              fontSize: 10,
              color: texteLeger,
            ),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            '$signe${quantite.toInt()}',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
            textAlign: pw.TextAlign.center,
          ),
          if (valeur != 0)
            pw.Text(
              '${formatMonnaie.format(valeur)} F',
              style: const pw.TextStyle(
                fontSize: 8,
                color: texteLeger,
              ),
              textAlign: pw.TextAlign.center,
            ),
        ],
      ),
    );
  }

  // Tableau des produits en stock critique
  pw.Widget _buildProduitsCritiquesTable() {
    if (!widget.rapportGlobal.containsKey('mouvementsStock') ||
        !widget.rapportGlobal['mouvementsStock'].containsKey('produits')) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de stock disponible'),
      );
    }

    final List<dynamic> allProduits =
        widget.rapportGlobal['mouvementsStock']['produits'];

    // Filtrer uniquement les produits en stock critique (Stock final < seuil critique)
    // Comme nous n'avons pas directement accès au statut critique, nous supposerons que
    // les produits avec un stock final très bas sont critiques (par exemple < 5)
    final produitsCritiques = allProduits.where((p) {
      final stockFinal = p['stockFinal']?['quantite'] ?? 0;
      final tauxRotation = _calculerTauxRotation(p);
      // Produit critique si stock très bas ou rotation très élevée
      return stockFinal <= 5 || tauxRotation > 3;
    }).toList();

    if (produitsCritiques.isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucun produit identifié en stock critique'),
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
            color: secondaire,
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
                    'Taux Rotation',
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
            itemCount:
                produitsCritiques.length > 8 ? 8 : produitsCritiques.length,
            itemBuilder: (context, index) {
              final produit = produitsCritiques[index];
              final stockFinal = produit['stockFinal']?['quantite'] ?? 0;
              final valeurStock = produit['stockFinal']?['valeur'] ?? 0;
              final tauxRotation = _calculerTauxRotation(produit);
              final estNul = stockFinal <= 0;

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
                        '$stockFinal',
                        style: pw.TextStyle(
                            fontSize: 9,
                            color: estNul ? PdfColors.red : texteNormal),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        tauxRotation.toStringAsFixed(2),
                        style: pw.TextStyle(
                            fontSize: 9,
                            color:
                                tauxRotation > 3 ? PdfColors.red : texteNormal),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        formatMonnaie.format(valeurStock),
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

  // Calculer le taux de rotation d'un produit
  double _calculerTauxRotation(dynamic produit) {
    final stockInitial = produit['stockInitial']?['quantite'] ?? 0;
    final stockFinal = produit['stockFinal']?['quantite'] ?? 0;
    final stockMoyen = (stockInitial + stockFinal) / 2;
    final ventes = produit['ventes']?['quantite'] ?? 0;

    return stockMoyen > 0 ? ventes / stockMoyen : 0;
  }

  // Tableau des top magasins
  pw.Widget _buildTopMagasinsTable() {
    if (!widget.rapportGlobal.containsKey('performances') ||
        (widget.rapportGlobal['performances'] as List).isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de performance par magasin disponible'),
      );
    }

    final List<Map<String, dynamic>> magasins =
        List<Map<String, dynamic>>.from(widget.rapportGlobal['performances']);

    // Trier par chiffre d'affaires décroissant
    magasins.sort((a, b) => (b['ventes'] ?? 0).compareTo(a['ventes'] ?? 0));

    // Calcul du CA total pour les pourcentages
    final totalCA = magasins.fold<double>(
        0, (sum, magasin) => sum + (magasin['ventes'] ?? 0));

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: secondaire,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'Rang',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 4,
                  child: pw.Text(
                    'Magasin',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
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
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Nb Ventes',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Panier Moy',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: magasins.length > 15 ? 15 : magasins.length,
            itemBuilder: (context, index) {
              final magasin = magasins[index];
              final ca = magasin['ventes'] ?? 0;
              final part =
                  totalCA > 0 ? (ca / totalCA * 100).toStringAsFixed(1) : '0';
              final nbVentes = magasin['nombreVentes'] ?? 0;
              final panierMoyen = magasin['panierMoyen'] ?? 0;

              // Couleur de fond spéciale pour le top 3
              final bool isTop3 = index < 3;
              final PdfColor bgColor = isTop3
                  ? (index == 0 ? accentColor.shade(50) : secondaire)
                  : (index % 2 == 0 ? PdfColors.white : PdfColors.grey100);

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: PdfColors.white
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Container(
                      width: 30,
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        '${index + 1}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 4,
                      child: pw.Text(
                        magasin['magasinNom'] ?? 'Inconnu',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        formatMonnaie.format(ca),
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                          color: isTop3 ? primaire : texteNormal,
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
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '$nbVentes',
                        style: const pw.TextStyle(fontSize: 10),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        formatMonnaie.format(panierMoyen),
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

  // Tableau des top vendeurs
  pw.Widget _buildTopVendeursTable() {
    if (!widget.rapportGlobal.containsKey('graphiques') ||
        !widget.rapportGlobal['graphiques'].containsKey('topVendeursGlobal') ||
        (widget.rapportGlobal['graphiques']['topVendeursGlobal'] as List)
            .isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de performance par vendeur disponible'),
      );
    }

    final List<Map<String, dynamic>> vendeurs = List<Map<String, dynamic>>.from(
        widget.rapportGlobal['graphiques']['topVendeursGlobal']);

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: secondaire,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'Rang',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Vendeur',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Magasin',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Nb Ventes',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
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
              ],
            ),
          ),

          // Données du tableau
          pw.ListView.builder(
            itemCount: vendeurs.length > 15 ? 15 : vendeurs.length,
            itemBuilder: (context, index) {
              final vendeur = vendeurs[index];
              final ca = vendeur['totalVentes'] ?? 0;
              final nbVentes = vendeur['nombreVentes'] ?? 0;
              final bool isTop3 = index < 3;

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: isTop3
                      ? (index == 0 ? accentColor.shade(50) : secondaire)
                      : (index % 2 == 0 ? PdfColors.white : PdfColors.grey100),
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Container(
                      width: 30,
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        '${index + 1}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        vendeur['nom'] ?? 'Inconnu',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        vendeur['magasinNom'] ?? 'Inconnu',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '$nbVentes',
                        style: const pw.TextStyle(fontSize: 10),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        formatMonnaie.format(ca),
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                          color: isTop3 ? primaire : texteNormal,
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

  // Tableau des produits les plus vendus
  pw.Widget _buildTopProduitsTable() {
    if (!widget.rapportGlobal.containsKey('graphiques') ||
        !widget.rapportGlobal['graphiques'].containsKey('topProduitsGlobal') ||
        (widget.rapportGlobal['graphiques']['topProduitsGlobal'] as List)
            .isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de vente par produit disponible'),
      );
    }

    final List<Map<String, dynamic>> produits = List<Map<String, dynamic>>.from(
        widget.rapportGlobal['graphiques']['topProduitsGlobal']);

    final totalCA = widget.rapportGlobal['totaux']?['ventes']?['montant'] ?? 0;

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        children: [
          // En-tête du tableau
          pw.Container(
            color: secondaire,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 30,
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    'Rang',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 4,
                  child: pw.Text(
                    'Produit',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'Catégorie',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Qté',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    textAlign: pw.TextAlign.right,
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
            itemCount: produits.length > 15 ? 15 : produits.length,
            itemBuilder: (context, index) {
              final produit = produits[index];
              final montant = produit['montant'] ?? 0;
              final quantite = produit['quantite'] ?? 0;
              final categorie = produit['categorie'] ?? 'Non catégorisé';

              // Calculer le pourcentage du CA total
              final pourcentage = totalCA > 0
                  ? ((montant / totalCA) * 100).toStringAsFixed(1) + '%'
                  : '0%';

              // Top 3 en surbrillance
              final bool isTop3 = index < 3;

              return pw.Container(
                decoration: pw.BoxDecoration(
                  color: isTop3
                      ? (index == 0 ? accentColor.shade(50) : secondaire)
                      : (index % 2 == 0 ? PdfColors.white : PdfColors.grey100),
                ),
                padding: const pw.EdgeInsets.all(6),
                child: pw.Row(
                  children: [
                    pw.Container(
                      width: 30,
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        '${index + 1}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 4,
                      child: pw.Text(
                        produit['nom'] ?? 'Produit inconnu',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        categorie,
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '$quantite',
                        style: const pw.TextStyle(fontSize: 10),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        formatMonnaie.format(montant),
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: isTop3 ? pw.FontWeight.bold : null,
                          color: isTop3 ? primaire : texteNormal,
                        ),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        pourcentage,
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

  // Graphique de répartition des ventes par catégorie
  pw.Widget _buildCategoriesRepartitionChart() {
    if (!widget.rapportGlobal.containsKey('graphiques') ||
        !widget.rapportGlobal['graphiques'].containsKey('ventesParCategorie') ||
        (widget.rapportGlobal['graphiques']['ventesParCategorie'] as List)
            .isEmpty) {
      return pw.Container(
        alignment: pw.Alignment.center,
        height: 50,
        child: pw.Text('Aucune donnée de vente par catégorie disponible'),
      );
    }

    final List<Map<String, dynamic>> categories =
        List<Map<String, dynamic>>.from(
            widget.rapportGlobal['graphiques']['ventesParCategorie']);

    // Trier par montant décroissant
    categories.sort((a, b) => (b['montant'] ?? 0).compareTo(a['montant'] ?? 0));

    // Calculer le montant total
    final totalMontant = categories.fold<double>(
        0, (sum, category) => sum + (category['montant'] ?? 0));

    // Limiter à 8 catégories max + "Autres"
    double autresMontant = 0;
    List<Map<String, dynamic>> displayCategories = [];

    if (categories.length > 8) {
      displayCategories = categories.sublist(0, 8);
      for (int i = 8; i < categories.length; i++) {
        autresMontant += categories[i]['montant'] ?? 0;
      }
      if (autresMontant > 0) {
        displayCategories.add({
          'categorie': 'Autres',
          'montant': autresMontant,
        });
      }
    } else {
      displayCategories = categories;
    }

    // Liste des couleurs pour les sections
    final List<PdfColor> colors = [
      primaire,
      accentColor,
      PdfColors.green700,
      PdfColors.purple700,
      PdfColors.teal700,
      PdfColors.red700,
      PdfColors.orange700,
      PdfColors.blue700,
      PdfColors.grey700,
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey50,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Chiffre d\'affaires par catégorie',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                  color: primaire,
                ),
              ),
              pw.Text(
                'Total: ${formatMonnaie.format(totalMontant)} FCFA',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 15),

          // Représentation graphique sous forme de barres horizontales
          pw.Column(
            children: List.generate(displayCategories.length, (index) {
              final item = displayCategories[index];
              final double percentage =
                  totalMontant > 0 ? (item['montant'] / totalMontant * 100) : 0;

              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Row(
                          children: [
                            pw.Container(
                              width: 12,
                              height: 12,
                              color: colors[index % colors.length],
                            ),
                            pw.SizedBox(width: 5),
                            pw.Text(
                              item['categorie'],
                              style: const pw.TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                        pw.Text(
                          '${percentage.toStringAsFixed(1)}% (${formatMonnaie.format(item['montant'])} FCFA)',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 2),
                    pw.Container(
                      height: 8,
                      width: percentage * 4, // Échelle de 400 points
                      color: colors[index % colors.length],
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // Afficher des informations additionnelles
  pw.Widget _buildAdditionalInfo() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: secondaire,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'INFORMATIONS COMPLÉMENTAIRES',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: primaire,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Ce rapport a été généré automatiquement par le système gestion_apps. Les données présentées sont calculées en fonction des ventes, entrées et mouvements de stock enregistrés dans la période sélectionnée.',
            style: const pw.TextStyle(
              fontSize: 10,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Légende des indicateurs:',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Bullet(
              text:
                  'Taux de rotation: Nombre de fois que le stock a été renouvelé pendant la période.'),
          pw.Bullet(
              text:
                  'Ratio E/V: Rapport entre les entrées et les ventes, indiquant l\'équilibre du réapprovisionnement.'),
          pw.Bullet(
              text:
                  'Stock critique: Produits dont le stock est inférieur ou égal au seuil d\'alerte défini.'),
          pw.SizedBox(height: 10),
          pw.Text(
            'Pour plus de détails, veuillez consulter le tableau de bord complet dans l\'application gestion_apps.',
            style: pw.TextStyle(
              fontSize: 10,
              fontStyle: pw.FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
