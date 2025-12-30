import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Widget de tableau pour afficher les mouvements quotidiens de stock - Version Mobile
class MouvementsStockTableMobile extends StatelessWidget {
  final List<Map<String, dynamic>> mouvements;
  final Map<String, dynamic> infosProduit;
  final DateTimeRange periode;
  final Function(DateTime)? onJourSelectionne;

  const MouvementsStockTableMobile({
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // En-tête produit compacte pour mobile
        _buildHeaderInfos(theme),

        const SizedBox(height: 16),

        // Résumé des totaux en haut pour mobile
        _buildTotalsCard(theme, quantityFormat, moneyFormat),

        const SizedBox(height: 16),

        // Liste des jours avec entrées expansibles pour une meilleure lisibilité sur mobile
        if (mouvements.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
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
            child: Center(
              child: Text(
                'Aucun mouvement pour la période sélectionnée',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: mouvements.length,
            itemBuilder: (context, index) {
              final mouvement = mouvements[index];
              final date = mouvement['date'] as DateTime;

              return _buildDayExpansionCard(
                  date, mouvement, theme, quantityFormat, moneyFormat);
            },
          ),
      ],
    );
  }

  // En-tête mobile avec informations essentielles du produit
  Widget _buildHeaderInfos(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.inventory_2, color: theme.colorScheme.onPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  infosProduit['nom'] ?? 'Produit',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoCard(
            'Période',
            '${DateFormat('dd/MM/yy').format(periode.start)} - ${DateFormat('dd/MM/yy').format(periode.end)}',
            Icons.date_range,
            theme,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  'Stock Actuel',
                  '${infosProduit['stockActuel']} ${infosProduit['unite']}',
                  Icons.assessment,
                  theme,
                  warning: (infosProduit['stockActuel'] ?? 0) <=
                      (infosProduit['seuilAlerte'] ?? 0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildInfoCard(
                  'Seuil d\'Alerte',
                  '${infosProduit['seuilAlerte']} ${infosProduit['unite']}',
                  Icons.warning_amber,
                  theme,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Card d'information pour l'en-tête
  Widget _buildInfoCard(
      String title, String value, IconData icon, ThemeData theme,
      {bool warning = false}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: warning
                ? Colors.amber[700]
                : theme.colorScheme.onPrimary.withOpacity(0.8),
            size: 18,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimary.withOpacity(0.8),
                    fontSize: 11,
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Carte résumé des totaux (spécifique à la version mobile)
  Widget _buildTotalsCard(
      ThemeData theme, NumberFormat quantityFormat, NumberFormat moneyFormat) {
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

    // Dernier prix de vente connu
    num dernierPrixVente =
        mouvements.isNotEmpty ? mouvements.last['prixVente'] ?? 0 : 0;

    for (var mouvement in mouvements) {
      totalEntrees += mouvement['entrees'] ?? 0;
      totalVentes += mouvement['ventes'] ?? 0;
      totalAjustements += mouvement['ajustements'] ?? 0;
      totalTransfertsSortants += mouvement['transfertsSortants'] ?? 0;
      totalTransfertsEntrants += mouvement['transfertsEntrants'] ?? 0;
    }

    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Résumé de la période',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
          ),
          const SizedBox(height: 12),

          // Grille 2x3 des informations totales
          Row(
            children: [
              Expanded(
                child: _buildTotalItem(
                  'Initial',
                  quantityFormat.format(stockInitial),
                  infosProduit['unite'],
                  theme,
                ),
              ),
              Expanded(
                child: _buildTotalItem(
                  'Final',
                  quantityFormat.format(stockFinal),
                  infosProduit['unite'],
                  theme,
                  warning: stockFinal <= (infosProduit['seuilAlerte'] ?? 0),
                ),
              ),
              Expanded(
                child: _buildTotalItem(
                  'Prix',
                  moneyFormat.format(dernierPrixVente),
                  '',
                  theme,
                ),
              ),
            ],
          ),

          const Divider(height: 24),

          Row(
            children: [
              Expanded(
                child: _buildTotalItem(
                  'Entrées',
                  '+${quantityFormat.format(totalEntrees)}',
                  infosProduit['unite'],
                  theme,
                  positive: totalEntrees > 0,
                ),
              ),
              Expanded(
                child: _buildTotalItem(
                  'Ventes',
                  '-${quantityFormat.format(totalVentes)}',
                  infosProduit['unite'],
                  theme,
                  negative: totalVentes > 0,
                ),
              ),
              Expanded(
                child: _buildTotalItem(
                  'Ajustements',
                  (totalAjustements >= 0 ? '+' : '') +
                      quantityFormat.format(totalAjustements),
                  infosProduit['unite'],
                  theme,
                  positive: totalAjustements > 0,
                  negative: totalAjustements < 0,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _buildTotalItem(
                  'Trans. Sortants',
                  '-${quantityFormat.format(totalTransfertsSortants)}',
                  infosProduit['unite'],
                  theme,
                  negative: totalTransfertsSortants > 0,
                ),
              ),
              Expanded(
                child: _buildTotalItem(
                  'Trans. Entrants',
                  '+${quantityFormat.format(totalTransfertsEntrants)}',
                  infosProduit['unite'],
                  theme,
                  positive: totalTransfertsEntrants > 0,
                ),
              ),
              Expanded(
                child: _buildTotalItem(
                  'Mouvement Net',
                  (totalEntrees -
                                  totalVentes +
                                  totalTransfertsEntrants -
                                  totalTransfertsSortants +
                                  totalAjustements >=
                              0
                          ? '+'
                          : '') +
                      quantityFormat.format(totalEntrees -
                          totalVentes +
                          totalTransfertsEntrants -
                          totalTransfertsSortants +
                          totalAjustements),
                  infosProduit['unite'],
                  theme,
                  positive: (totalEntrees -
                          totalVentes +
                          totalTransfertsEntrants -
                          totalTransfertsSortants +
                          totalAjustements) >
                      0,
                  negative: (totalEntrees -
                          totalVentes +
                          totalTransfertsEntrants -
                          totalTransfertsSortants +
                          totalAjustements) <
                      0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Item pour la carte des totaux
  Widget _buildTotalItem(
    String label,
    String value,
    String unit,
    ThemeData theme, {
    bool positive = false,
    bool negative = false,
    bool warning = false,
  }) {
    Color valueColor = Colors.black87;

    if (positive) {
      valueColor = Colors.green[700]!;
    } else if (negative) {
      valueColor = Colors.red[700]!;
    } else if (warning) {
      valueColor = Colors.amber[800]!;
    }

    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        if (unit.isNotEmpty)
          Text(
            unit,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey[500],
              fontSize: 10,
            ),
          ),
      ],
    );
  }

  // Carte expansible pour chaque jour (optimisée pour mobile avec bordures stylisées)
  Widget _buildDayExpansionCard(
    DateTime date,
    Map<String, dynamic> mouvement,
    ThemeData theme,
    NumberFormat quantityFormat,
    NumberFormat moneyFormat,
  ) {
    final isToday = DateUtils.isSameDay(date, DateTime.now());
    final isWeekend =
        date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
    final hasMovements = (mouvement['entrees'] ?? 0) > 0 ||
        (mouvement['ventes'] ?? 0) > 0 ||
        (mouvement['ajustements'] ?? 0) != 0 ||
        (mouvement['transfertsSortants'] ?? 0) > 0 ||
        (mouvement['transfertsEntrants'] ?? 0) > 0;

    // Stock en dessous du seuil d'alerte?
    final bool stockAlert =
        (mouvement['stockFin'] ?? 0) <= (infosProduit['seuilAlerte'] ?? 0);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isToday ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isToday
              ? Colors.orange
              : stockAlert
                  ? Colors.amber.shade800
                  : Colors.grey.shade300,
          width: isToday ? 2 : 1,
        ),
      ),
      color: isToday
          ? Colors.orange.withOpacity(0.15)
          : isWeekend
              ? Colors.grey[50]
              : Colors.white,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Theme(
          // Surcharger le thème pour personnaliser l'ExpansionTile
          data: theme.copyWith(
            dividerColor: Colors.transparent,
            colorScheme: theme.colorScheme.copyWith(
              primary: Colors.orange,
            ),
          ),
          child: ExpansionTile(
            initiallyExpanded: isToday || hasMovements,
            backgroundColor: Colors.transparent,
            collapsedBackgroundColor: Colors.transparent,
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Indicateur de jour spécial (aujourd'hui ou weekend)
                    if (isToday)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Aujourd\'hui',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    Expanded(
                      child: Text(
                        DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(date),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight:
                              isToday ? FontWeight.bold : FontWeight.normal,
                          color: isToday ? Colors.white : null,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    // Affichage du stock avec flèche stylisée
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            'Stock: ',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            quantityFormat.format(mouvement['stockDebut']),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              Icons.arrow_forward,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            quantityFormat.format(mouvement['stockFin']),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: stockAlert
                                  ? Colors.amber[800]
                                  : Colors.white,
                            ),
                          ),
                          Text(
                            ' ${infosProduit['unite']}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Badge pour indiquer qu'il y a des mouvements
                    if (hasMovements)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Colors.orange.withOpacity(0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sync,
                              size: 12,
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Mouvements',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.orange,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            children: [
              // Contenu du jour avec une bordure sur le côté gauche
              Container(
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: Colors.orange.withOpacity(0.5),
                      width: 2,
                    ),
                  ),
                ),
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Prix de vente pour le jour
                    _buildInfoRow(
                      'Prix de vente',
                      moneyFormat.format(mouvement['prixVente'] ?? 0),
                      theme,
                    ),

                    const Divider(height: 24),

                    // Mouvements du jour
                    _buildInfoRow(
                      'Entrées en stock',
                      '${quantityFormat.format(mouvement['entrees'] ?? 0)} ${infosProduit['unite']}',
                      theme,
                      positive: (mouvement['entrees'] ?? 0) > 0,
                      icon: Icons.add_circle_outline,
                    ),

                    _buildInfoRow(
                      'Ventes',
                      '${quantityFormat.format(mouvement['ventes'] ?? 0)} ${infosProduit['unite']}',
                      theme,
                      negative: (mouvement['ventes'] ?? 0) > 0,
                      icon: Icons.shopping_cart_outlined,
                    ),

                    _buildInfoRow(
                      'Ajustements',
                      '${(mouvement['ajustements'] ?? 0) >= 0 ? '+' : ''}${quantityFormat.format(mouvement['ajustements'] ?? 0)} ${infosProduit['unite']}',
                      theme,
                      positive: (mouvement['ajustements'] ?? 0) > 0,
                      negative: (mouvement['ajustements'] ?? 0) < 0,
                      icon: Icons.build_outlined,
                    ),

                    _buildInfoRow(
                      'Transferts sortants',
                      '${quantityFormat.format(mouvement['transfertsSortants'] ?? 0)} ${infosProduit['unite']}',
                      theme,
                      negative: (mouvement['transfertsSortants'] ?? 0) > 0,
                      icon: Icons.arrow_outward,
                    ),

                    _buildInfoRow(
                      'Transferts entrants',
                      '${quantityFormat.format(mouvement['transfertsEntrants'] ?? 0)} ${infosProduit['unite']}',
                      theme,
                      positive: (mouvement['transfertsEntrants'] ?? 0) > 0,
                      icon: Icons.arrow_downward,
                    ),

                    const Divider(height: 24),

                    // Mouvement net du jour avec fond coloré pour le mettre en évidence
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: ((mouvement['entrees'] ?? 0) -
                                    (mouvement['ventes'] ?? 0) +
                                    (mouvement['transfertsEntrants'] ?? 0) -
                                    (mouvement['transfertsSortants'] ?? 0) +
                                    (mouvement['ajustements'] ?? 0)) >
                                0
                            ? Colors.green.withOpacity(0.1)
                            : ((mouvement['entrees'] ?? 0) -
                                        (mouvement['ventes'] ?? 0) +
                                        (mouvement['transfertsEntrants'] ?? 0) -
                                        (mouvement['transfertsSortants'] ?? 0) +
                                        (mouvement['ajustements'] ?? 0)) <
                                    0
                                ? Colors.red.withOpacity(0.1)
                                : Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _buildInfoRow(
                        'Mouvement net',
                        '${((mouvement['entrees'] ?? 0) - (mouvement['ventes'] ?? 0) + (mouvement['transfertsEntrants'] ?? 0) - (mouvement['transfertsSortants'] ?? 0) + (mouvement['ajustements'] ?? 0)) >= 0 ? '+' : ''}${quantityFormat.format((mouvement['entrees'] ?? 0) - (mouvement['ventes'] ?? 0) + (mouvement['transfertsEntrants'] ?? 0) - (mouvement['transfertsSortants'] ?? 0) + (mouvement['ajustements'] ?? 0))} ${infosProduit['unite']}',
                        theme,
                        positive: ((mouvement['entrees'] ?? 0) -
                                (mouvement['ventes'] ?? 0) +
                                (mouvement['transfertsEntrants'] ?? 0) -
                                (mouvement['transfertsSortants'] ?? 0) +
                                (mouvement['ajustements'] ?? 0)) >
                            0,
                        negative: ((mouvement['entrees'] ?? 0) -
                                (mouvement['ventes'] ?? 0) +
                                (mouvement['transfertsEntrants'] ?? 0) -
                                (mouvement['transfertsSortants'] ?? 0) +
                                (mouvement['ajustements'] ?? 0)) <
                            0,
                        bold: true,
                        icon: Icons.calculate_outlined,
                      ),
                    ),
                  ],
                ),
              ),

              // Bouton pour plus de détails ou pour sélectionner le jour
              if (onJourSelectionne != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextButton.icon(
                    onPressed: () => onJourSelectionne!(date),
                    icon: Icon(Icons.search, size: 18, color: Colors.white),
                    label: Text(
                      'Voir détails complets',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

// Ligne d'information pour la carte expansible
  Widget _buildInfoRow(
    String label,
    String value,
    ThemeData theme, {
    bool positive = false,
    bool negative = false,
    bool warning = false,
    bool bold = false,
    IconData? icon,
  }) {
    Color valueColor = Colors.black87;

    if (positive) {
      valueColor = Colors.green[700]!;
    } else if (negative) {
      valueColor = Colors.red[700]!;
    } else if (warning) {
      valueColor = Colors.amber[800]!;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 16,
              color: positive
                  ? Colors.green[700]
                  : negative
                      ? Colors.red[700]
                      : Colors.grey[600],
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.grey[700],
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
  // Ligne d'information pour la carte expansible
}
