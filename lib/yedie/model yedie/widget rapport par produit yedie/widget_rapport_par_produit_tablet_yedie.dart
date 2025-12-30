import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

/// Widget de tableau pour afficher les mouvements quotidiens de stock - Version Tablette Entrepôt Export
class WidgetRapportParProduitTabletYedie extends StatelessWidget {
  final List<Map<String, dynamic>> mouvements;
  final Map<String, dynamic> infosProduit;
  final DateTimeRange periode;
  final Function(DateTime)? onJourSelectionne;

  const WidgetRapportParProduitTabletYedie({
    Key? key,
    required this.mouvements,
    required this.infosProduit,
    required this.periode,
    this.onJourSelectionne,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final moneyFormat = NumberFormat.currency(
        locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);
    final quantityFormat = NumberFormat('#,##0.##', 'fr_FR');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),

        // Tableau des mouvements
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Lignes du tableau
              if (mouvements.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Center(
                    child: Text(
                      'Aucun mouvement pour la période sélectionnée',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: mouvements.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final mouvement = mouvements[index];
                    final date = mouvement['date'] as DateTime;
                    final isToday = DateUtils.isSameDay(date, DateTime.now());
                    final isWeekend = date.weekday == DateTime.saturday ||
                        date.weekday == DateTime.sunday;

                    // Calculer les indicateurs supplémentaires
                    final mouvementNet = mouvement['mouvementNet'] ?? 0;
                    final nombreOperations = mouvement['nombreOperations'] ?? 0;
                    final details = mouvement['details'] ?? {};

                    return InkWell(
                      onTap: () {
                        if (onJourSelectionne != null) {
                          onJourSelectionne!(date);
                        }
                      },
                      child: Container(
                        color: isToday
                            ? theme.primaryColor.withOpacity(0.05)
                            : isWeekend
                                ? Colors.grey[50]
                                : Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 12),
                        child: Row(
                          children: [
                            // Date (avec jour de la semaine)
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateFormat('dd MMM yyyy').format(date),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: isToday
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color:
                                          isToday ? theme.primaryColor : null,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('EEEE', 'fr_FR').format(date),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: isToday
                                          ? theme.primaryColor
                                          : Colors.grey[600],
                                      fontStyle: FontStyle.italic,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Stock Initial
                            _buildDataCell(
                              quantityFormat
                                  .format(mouvement['stockDebut'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                            ),

                            // Entrées
                            _buildDataCell(
                              quantityFormat.format(mouvement['entrees'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              positive: (mouvement['entrees'] ?? 0) > 0,
                            ),

                            // Sorties (Exports)
                            _buildDataCell(
                              quantityFormat.format(mouvement['sorties'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              negative: (mouvement['sorties'] ?? 0) > 0,
                            ),

                            // Ajustements
                            _buildDataCell(
                              quantityFormat
                                  .format(mouvement['ajustements'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              positive: (mouvement['ajustements'] ?? 0) > 0,
                              negative: (mouvement['ajustements'] ?? 0) < 0,
                            ),

                            // Mouvement Net
                            _buildDataCell(
                              quantityFormat.format(mouvementNet),
                              secondaryText: 'Net',
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              positive: mouvementNet > 0,
                              negative: mouvementNet < 0,
                              fontWeight: FontWeight.w600,
                            ),

                            // Nombre d'Opérations
                            _buildDataCell(
                              nombreOperations.toString(),
                              secondaryText: 'Opér.',
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              positive: nombreOperations > 0,
                            ),

                            // Stock Final
                            _buildDataCell(
                              quantityFormat.format(mouvement['stockFin'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              fontWeight: FontWeight.bold,
                              textColor: isToday ? theme.primaryColor : null,
                              warning: (mouvement['stockFin'] ?? 0) <=
                                  (infosProduit['seuilAlerte'] ?? 0),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

              // Pied de tableau avec les totaux
              _buildFooterRow(quantityFormat, moneyFormat, theme),
            ],
          ),
        ),
      ],
    );
  }

  // Calculer la valeur des sorties pour une journée
  String _calculerValeurSorties(Map<String, dynamic> details) {
    if (details['sortiesDetails'] == null) return '0';

    final sortiesDetails = details['sortiesDetails'] as List;
    num valeurTotale = 0;

    for (var sortie in sortiesDetails) {
      final quantite = sortie['quantite'] ?? 0;
      final prixUnitaire = sortie['prixUnitaire'] ?? 0;
      valeurTotale += quantite * prixUnitaire;
    }

    return NumberFormat('#,##0', 'fr_FR').format(valeurTotale);
  }

  // Cellule de données du tableau (adaptée pour tablette)
  Widget _buildDataCell(
    String text, {
    String? secondaryText,
    int flex = 1,
    FontWeight? fontWeight,
    Color? textColor,
    bool positive = false,
    bool negative = false,
    bool warning = false,
  }) {
    Color valueColor = textColor ?? Colors.black87;

    if (positive) {
      valueColor = Colors.green[700]!;
    } else if (negative) {
      valueColor = Colors.red[700]!;
    } else if (warning) {
      valueColor = Colors.amber[800]!;
    }

    return Expanded(
      flex: flex,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: fontWeight ?? FontWeight.normal,
              color: valueColor,
              fontSize: 13,
            ),
          ),
          if (secondaryText != null)
            Text(
              secondaryText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                color: textColor?.withOpacity(0.7) ?? Colors.grey[600],
              ),
            ),
        ],
      ),
    );
  }

  // Ligne de pied avec les totaux (version complète adaptée pour tablette)
  Widget _buildFooterRow(
      NumberFormat quantityFormat, NumberFormat moneyFormat, ThemeData theme) {
    // Calculer les totaux
    num totalEntrees = 0;
    num totalSorties = 0;
    num totalAjustements = 0;
    num totalOperations = 0;
    num valeurTotaleSorties = 0;

    // Stock initial (premier jour) et final (dernier jour)
    num stockInitial =
        mouvements.isNotEmpty ? mouvements.first['stockDebut'] ?? 0 : 0;
    num stockFinal =
        mouvements.isNotEmpty ? mouvements.last['stockFin'] ?? 0 : 0;

    // Mouvement net total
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

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF5F7FA),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              'TOTAUX',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
                fontSize: 13,
              ),
            ),
          ),
          _buildDataCell(
            quantityFormat.format(stockInitial),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
          ),
          _buildDataCell(
            quantityFormat.format(totalEntrees),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
            positive: totalEntrees > 0,
          ),
          _buildDataCell(
            quantityFormat.format(totalSorties),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
            negative: totalSorties > 0,
          ),
          _buildDataCell(
            quantityFormat.format(totalAjustements),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
            positive: totalAjustements > 0,
            negative: totalAjustements < 0,
          ),
          _buildDataCell(
            quantityFormat.format(mouvementNetTotal),
            secondaryText: 'Net',
            flex: 2,
            fontWeight: FontWeight.bold,
            positive: mouvementNetTotal > 0,
            negative: mouvementNetTotal < 0,
          ),
          _buildDataCell(
            totalOperations.toString(),
            secondaryText: 'Opér.',
            flex: 2,
            fontWeight: FontWeight.bold,
            positive: totalOperations > 0,
          ),
          _buildDataCell(
            quantityFormat.format(stockFinal),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
            warning: stockFinal <= (infosProduit['seuilAlerte'] ?? 0),
          ),
        ],
      ),
    );
  }
}