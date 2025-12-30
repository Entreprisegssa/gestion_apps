import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Widget de tableau pour afficher les mouvements quotidiens de stock - Version Tablette
class MouvementsStockTableTablet extends StatelessWidget {
  final List<Map<String, dynamic>> mouvements;
  final Map<String, dynamic> infosProduit;
  final DateTimeRange periode;
  final Function(DateTime)? onJourSelectionne;

  const MouvementsStockTableTablet({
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
        // En-tête avec les informations du produit (version simplifiée pour tablette)

        const SizedBox(height: 4),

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
                            vertical: 12, horizontal: 12),
                        child: Row(
                          children: [
                            // Date (avec jour de la semaine)
                            Expanded(
                              flex: 4,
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
                                    ),
                                  ),
                                  Text(
                                    DateFormat('EEEE', 'fr_FR').format(date),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: isToday
                                          ? theme.primaryColor
                                          : Colors.grey[600],
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  // Ajouter le prix de vente sous la date (spécifique à la version tablette)
                                  Text(
                                    'Prix: ${moneyFormat.format(mouvement['prixVente'] ?? 0)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.primaryColor,
                                      fontWeight: FontWeight.w500,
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

                            // Ventes
                            _buildDataCell(
                              quantityFormat.format(mouvement['ventes'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              negative: (mouvement['ventes'] ?? 0) > 0,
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

                            // Transferts Sortants
                            _buildDataCell(
                              quantityFormat
                                  .format(mouvement['transfertsSortants'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              negative:
                                  (mouvement['transfertsSortants'] ?? 0) > 0,
                            ),

                            // Transferts Entrants
                            _buildDataCell(
                              quantityFormat
                                  .format(mouvement['transfertsEntrants'] ?? 0),
                              secondaryText: infosProduit['unite'],
                              flex: 2,
                              textColor: isToday ? theme.primaryColor : null,
                              positive:
                                  (mouvement['transfertsEntrants'] ?? 0) > 0,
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
              _buildFooterRow(quantityFormat, theme),
            ],
          ),
        ),
      ],
    );
  }

  // Cellule de données du tableau (plus compacte pour tablette)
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
              fontSize: 14,
            ),
          ),
          if (secondaryText != null)
            Text(
              secondaryText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: textColor?.withOpacity(0.7) ?? Colors.grey[600],
              ),
            ),
        ],
      ),
    );
  }

  // Ligne de pied avec les totaux (version simplifiée pour tablette)
  Widget _buildFooterRow(NumberFormat quantityFormat, ThemeData theme) {
    // Calculer les totaux
    num totalEntrees = 0;
    num totalVentes = 0;
    num totalAjustements = 0;
    num totalTransfertsSortants = 0;
    num totalTransfertsEntrants = 0;

    // Stock initial (premier jour) et final (dernier jour)
    num stockInitial =
        mouvements.isNotEmpty ? mouvements.first['stockDebut'] ?? 0 : 0;
    num stockFinal =
        mouvements.isNotEmpty ? mouvements.last['stockFin'] ?? 0 : 0;

    for (var mouvement in mouvements) {
      totalEntrees += mouvement['entrees'] ?? 0;
      totalVentes += mouvement['ventes'] ?? 0;
      totalAjustements += mouvement['ajustements'] ?? 0;
      totalTransfertsSortants += mouvement['transfertsSortants'] ?? 0;
      totalTransfertsEntrants += mouvement['transfertsEntrants'] ?? 0;
    }

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF5F7FA),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              'TOTAUX',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
                fontSize: 14,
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
            quantityFormat.format(totalVentes),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
            negative: totalVentes > 0,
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
            quantityFormat.format(totalTransfertsSortants),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
            negative: totalTransfertsSortants > 0,
          ),
          _buildDataCell(
            quantityFormat.format(totalTransfertsEntrants),
            secondaryText: infosProduit['unite'],
            flex: 2,
            fontWeight: FontWeight.bold,
            positive: totalTransfertsEntrants > 0,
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
