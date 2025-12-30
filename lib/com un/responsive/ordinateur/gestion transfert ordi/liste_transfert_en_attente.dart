import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

// Widget message transfert avec menu tooltip
enum TypeTransfertMessage { entrant, sortant }

class MessageTransfertAttente extends StatelessWidget {
  final String transfertId;
  final String nomMagasinSource;
  final String nomMagasinDestination;
  final DateTime dateTransfert;
  final int nombreProduits;
  final double montantTotal;
  final String? commentaire;
  final TypeTransfertMessage typeMessage;
  final VoidCallback onVoirDetails;
  final VoidCallback? onValider;
  final VoidCallback? onAnnuler;
  final VoidCallback? onRevoir;
  final VoidCallback? onModifier;
  final VoidCallback? onDupliquer;
  final VoidCallback? onImprimer;
  final VoidCallback? onPartager;
  final Function(String action)? onMenuTap;
  final bool isUrgent;
  final Duration? tempsRestant;
  final String badgeText;
  final Color badgeColor;
  final String status;

  const MessageTransfertAttente({
    Key? key,
    required this.transfertId,
    required this.nomMagasinSource,
    required this.nomMagasinDestination,
    required this.dateTransfert,
    required this.nombreProduits,
    required this.montantTotal,
    this.commentaire,
    required this.typeMessage,
    required this.onVoirDetails,
    this.onValider,
    this.onAnnuler,
    this.onRevoir,
    this.onModifier,
    this.onDupliquer,
    this.onImprimer,
    this.onPartager,
    this.onMenuTap,
    this.isUrgent = false,
    this.tempsRestant,
    required this.badgeText,
    required this.badgeColor,
    this.status = 'pending',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: badgeColor.withOpacity(0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: badgeColor.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          _buildEnhancedHeader(context),
          _buildEnhancedContent(),
          _buildEnhancedActions(),
        ],
      ),
    );
  }

  Widget _buildEnhancedHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            badgeColor.withOpacity(0.08),
            badgeColor.withOpacity(0.15),
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: badgeColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: badgeColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Icon(
              _getTypeIcon(),
              color: badgeColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _getSubtitle(),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Section droite avec badges et menu
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Badges urgence et temps
              if (isUrgent || tempsRestant != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (isUrgent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.priority_high,
                                color: Colors.white, size: 12),
                            const SizedBox(width: 4),
                            const Text(
                              'URGENT',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (tempsRestant != null) ...[
                      if (isUrgent) const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: Colors.amber.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.schedule,
                                color: Colors.amber.shade700, size: 12),
                            const SizedBox(width: 4),
                            Text(
                              _formatTempsRestant(),
                              style: TextStyle(
                                color: Colors.amber.shade700,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

              // Menu contextuel avec tooltip
              const SizedBox(width: 8),
              _buildMenu(context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          elevation: 12,
          shadowColor: Colors.black.withOpacity(0.15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      child: PopupMenuButton<String>(
        tooltip: 'Options',
        icon: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                spreadRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            Icons.more_vert_rounded,
            size: 18,
            color: badgeColor,
          ),
        ),
        offset: const Offset(0, 40),
        onSelected: (String action) {
          if (onMenuTap != null) {
            onMenuTap!(action);
          } else {
            _handleMenuAction(action);
          }
        },
        itemBuilder: (BuildContext context) => _buildMenuItems(),
      ),
    );
  }

  List<PopupMenuEntry<String>> _buildMenuItems() {
    List<PopupMenuEntry<String>> items = [];

    // Option "Revoir" - toujours disponible
    // RESTRICTION : Bouton "Revoir" - UNIQUEMENT pour le magasin destinataire ET quand PAS validé
    if (onRevoir != null &&
        typeMessage == TypeTransfertMessage.entrant &&
        status != 'validated' &&
        status != 'completed') {
      items.add(_buildMenuItem(
        'revoir',
        'Revoir',
        Icons.rate_review_outlined,
        Colors.purple,
        'Revoir les détails du transfert',
      ));
    }

    // Option "Voir détails" - toujours disponible
    items.add(_buildMenuItem(
      'voir_details',
      'Détails',
      Icons.info_outlined,
      Colors.indigo,
      'Voir les détails complets du transfert',
    ));

    // Option "Valider" - seulement pour entrants en attente
    if (onValider != null &&
        status == 'pending' &&
        typeMessage == TypeTransfertMessage.entrant) {
      items.add(_buildMenuItem(
        'valider',
        'Valider',
        Icons.check_circle_outline,
        Colors.green,
        'Valider et accepter ce transfert',
      ));
    }

    // Option "Annuler" - seulement si en attente
    if (onAnnuler != null && status == 'pending') {
      items.add(_buildMenuItem(
        'annuler',
        'Annuler',
        Icons.cancel_outlined,
        Colors.red,
        'Annuler ce transfert',
      ));
    }

    return items;
  }

  PopupMenuItem<String> _buildMenuItem(
    String value,
    String label,
    IconData icon,
    Color color,
    String tooltipText,
  ) {
    return PopupMenuItem(
      value: value,
      child: Tooltip(
        message: tooltipText,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: const Color(0xFF2D3748),
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuDivider _buildMenuDivider() {
    return PopupMenuDivider(height: 1);
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'revoir':
        if (onRevoir != null) onRevoir!();
        break;
      case 'voir_details':
        onVoirDetails();
        break;
      case 'valider':
        if (onValider != null) onValider!();
        break;
      case 'annuler':
        if (onAnnuler != null) onAnnuler!();
        break;
    }
  }

  Widget _buildEnhancedContent() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Ligne principale : Source/Destination + Date
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildEnhancedInfoCard(
                  Icons.store_outlined,
                  'Direction',
                  typeMessage == TypeTransfertMessage.entrant
                      ? 'De: $nomMagasinSource'
                      : 'Vers: $nomMagasinDestination',
                  badgeColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildEnhancedInfoCard(
                  Icons.schedule_outlined,
                  'Quand',
                  _formatDate(),
                  Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ligne secondaire : Produits + Montant
          Row(
            children: [
              Expanded(
                child: _buildEnhancedInfoCard(
                  Icons.inventory_2_outlined,
                  'Produits',
                  '$nombreProduits article${nombreProduits > 1 ? 's' : ''}',
                  Colors.blue.shade600,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildEnhancedInfoCard(
                  Icons.account_balance_wallet_outlined,
                  'Montant',
                  '${NumberFormat("#,##0", "fr_FR").format(montantTotal)} CFA',
                  Colors.green.shade600,
                ),
              ),
            ],
          ),

          // Commentaire si présent
          if (commentaire != null && commentaire!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.blue.shade50,
                    Colors.blue.shade100.withOpacity(0.3),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.comment_outlined,
                      size: 16,
                      color: Colors.blue.shade600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Commentaire',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue.shade700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          commentaire!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue.shade700,
                            height: 1.3,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEnhancedInfoCard(
      IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color.withOpacity(0.7),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedActions() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Utilisez le menu (⋮) pour accéder aux options',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  // ===== MÉTHODES UTILITAIRES =====

  IconData _getTypeIcon() {
    return typeMessage == TypeTransfertMessage.entrant
        ? Icons.call_received_rounded
        : Icons.call_made_rounded;
  }

  String _getSubtitle() {
    return 'ID: ${transfertId.length > 12 ? '...${transfertId.substring(transfertId.length - 8)}' : transfertId}';
  }

  String _formatDate() {
    final now = DateTime.now();
    final difference = now.difference(dateTransfert);

    if (difference.inDays > 0) {
      return '${difference.inDays}j';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}min';
    } else {
      return 'Maintenant';
    }
  }

  String _formatTempsRestant() {
    if (tempsRestant == null) return '';

    if (tempsRestant!.inDays > 0) {
      return '${tempsRestant!.inDays}j restants';
    } else if (tempsRestant!.inHours > 0) {
      return '${tempsRestant!.inHours}h';
    } else {
      return '${tempsRestant!.inMinutes}min';
    }
  }
}

// Widget principal ListeTransfertComplete
class ListeTransfertComplete extends StatefulWidget {
  final String magasinCourantId;
  final String magasinCourantNom;
  final List<TransfertData> transferts;
  final Function(TransfertData) onVoirDetails;
  final Function(TransfertData) onValider;
  final Function(TransfertData) onAnnuler;
  final Function(TransfertData)? onRevoir;
  final VoidCallback onRefresh;
  final bool isLoading;

  const ListeTransfertComplete({
    super.key,
    required this.magasinCourantId,
    required this.magasinCourantNom,
    required this.transferts,
    required this.onVoirDetails,
    required this.onValider,
    required this.onAnnuler,
    this.onRevoir,
    required this.onRefresh,
    this.isLoading = false,
  });

  @override
  State<ListeTransfertComplete> createState() => _ListeTransfertCompleteState();
}

class _ListeTransfertCompleteState extends State<ListeTransfertComplete> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Déterminer le type de transfert selon le magasin courant
  TypeTransfertMessage _getTypeTransfert(TransfertData transfert) {
    return transfert.magasinDestinationId == widget.magasinCourantId
        ? TypeTransfertMessage.entrant
        : TypeTransfertMessage.sortant;
  }

  // Obtenir les transferts entrants (on est le destinataire)
  List<TransfertData> get _transfertsEntrants {
    return widget.transferts
        .where((t) => t.magasinDestinationId == widget.magasinCourantId)
        .toList();
  }

  // Obtenir les transferts sortants (on est l'expéditeur)
  List<TransfertData> get _transfertsSortants {
    return widget.transferts
        .where((t) => t.magasinSourceId == widget.magasinCourantId)
        .toList();
  }

  // Filtrer les transferts selon recherche et filtre
  List<TransfertData> _getFilteredTransferts() {
    List<TransfertData> filtered = widget.transferts;

    // Filtrer par type si spécifié
    if (_selectedFilter == 'Entrants') {
      filtered = _transfertsEntrants;
    } else if (_selectedFilter == 'Sortants') {
      filtered = _transfertsSortants;
    }

    // Filtrer par statut
    if (_selectedFilter == 'En attente') {
      filtered = filtered.where((t) => t.status == 'pending').toList();
    } else if (_selectedFilter == 'Validés') {
      filtered = filtered.where((t) => t.status == 'validated').toList();
    } else if (_selectedFilter == 'Rejetés') {
      filtered = filtered.where((t) => t.status == 'rejected').toList();
    }

    // Nouveaux filtres pour les différents types
    if (_selectedFilter == 'Entrants en attente') {
      filtered = filtered
          .where((t) =>
              t.magasinDestinationId == widget.magasinCourantId &&
              t.status == 'pending')
          .toList();
    } else if (_selectedFilter == 'Sortants en attente') {
      filtered = filtered
          .where((t) =>
              t.magasinSourceId == widget.magasinCourantId &&
              t.status == 'pending')
          .toList();
    } else if (_selectedFilter == 'Réalisés') {
      filtered =
          filtered.where((t) => t.typeAffichage.contains('realise')).toList();
    }

    // Filtrer par date
    final now = DateTime.now();
    if (_selectedFilter == 'Aujourd\'hui') {
      final today = DateTime(now.year, now.month, now.day);
      filtered = filtered.where((t) => t.dateTransfert.isAfter(today)).toList();
    } else if (_selectedFilter == 'Cette semaine') {
      final weekStart = now.subtract(Duration(days: now.weekday - 1));
      filtered =
          filtered.where((t) => t.dateTransfert.isAfter(weekStart)).toList();
    }

    // Filtrer par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((transfert) {
        final searchLower = _searchQuery.toLowerCase();
        return transfert.id.toLowerCase().contains(searchLower) ||
            transfert.magasinSourceNom.toLowerCase().contains(searchLower) ||
            transfert.magasinDestinationNom
                .toLowerCase()
                .contains(searchLower) ||
            transfert.utilisateurNom.toLowerCase().contains(searchLower);
      }).toList();
    }

    return filtered;
  }

  // Options de filtre étendues
  List<String> _getFilterOptions() {
    return [
      'Tous',
      'Entrants en attente',
      'Sortants en attente',
      'Entrants',
      'Sortants',
      'En attente',
      'Validés',
      'Rejetés',
      'Réalisés',
      'Aujourd\'hui',
      'Cette semaine',
    ];
  }

  // Calculer les statistiques améliorées
  Map<String, dynamic> _getStatistiques() {
    final stats = {
      'total': widget.transferts.length,
      'entrants': _transfertsEntrants.length,
      'sortants': _transfertsSortants.length,
      'enAttente': widget.transferts.where((t) => t.status == 'pending').length,
      'entrantsEnAttente': widget.transferts
          .where((t) =>
              t.magasinDestinationId == widget.magasinCourantId &&
              t.status == 'pending')
          .length,
      'sortantsEnAttente': widget.transferts
          .where((t) =>
              t.magasinSourceId == widget.magasinCourantId &&
              t.status == 'pending')
          .length,
      'valides': widget.transferts.where((t) => t.status == 'validated').length,
      'rejetes': widget.transferts.where((t) => t.status == 'rejected').length,
    };

    // Calcul du montant total
    stats['montantTotal'] = widget.transferts
        .fold<double>(0.0, (sum, t) => sum + t.montantTotal)
        .toInt();

    // Calcul du taux de validation
    stats['tauxValidation'] = widget.transferts.isNotEmpty
        ? ((stats['valides'] as int) / widget.transferts.length * 100).round()
        : 0;

    return stats;
  }

  // Convertir badgeColor string en Color
  Color _getBadgeColor(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'orange':
        return Colors.orange;
      case 'blue':
        return Colors.blue;
      case 'green':
        return Colors.green;
      case 'red':
        return Colors.red;
      case 'grey':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return WidgetChargementYedie.elegante(
        message: 'Chargement des transferts...',
        couleurPrimaire: AppColors.orange,
        couleurFond: Colors.white,
      );
    }

    final filteredTransferts = _getFilteredTransferts();
    final stats = _getStatistiques();

    return Column(
      children: [
        // En-tête amélioré avec métriques clés
        _buildEnhancedHeader(stats),

        // Barre de recherche et filtres optimisée
        _buildSearchAndFilterBar(),

        // Indicateurs de performance
        _buildPerformanceIndicators(stats),

        // Liste principale
        Expanded(
          child: _buildMainContent(filteredTransferts),
        ),
      ],
    );
  }

  Widget _buildEnhancedHeader(Map<String, dynamic> stats) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 2),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Titre du magasin
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.orange.withOpacity(0.1),
                  AppColors.orange.withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.orange.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.store_rounded, color: AppColors.orange, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Transferts - ${widget.magasinCourantNom}',
                  style: TextStyle(
                    color: AppColors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Métriques principales
          Row(
            children: [
              _buildMetricBadge(
                icon: Icons.call_received_rounded,
                value: '${stats['entrantsEnAttente']}',
                label: 'Entrants en attente',
                color: Colors.orange,
              ),
              const SizedBox(width: 12),

              _buildMetricBadge(
                icon: Icons.call_made_rounded,
                value: '${stats['sortantsEnAttente']}',
                label: 'Sortants en attente',
                color: Colors.blue,
              ),
              const SizedBox(width: 12),

              _buildMetricBadge(
                icon: Icons.check_circle_outline,
                value: '${stats['tauxValidation']}%',
                label: 'Taux validation',
                color: Colors.green,
              ),
              const SizedBox(width: 12),

              _buildMetricBadge(
                icon: Icons.account_balance_wallet_outlined,
                value:
                    '${NumberFormat.compact(locale: 'fr').format(stats['montantTotal'])}',
                label: 'Montant total',
                color: Colors.purple,
              ),

              const Spacer(),

              // Bouton refresh amélioré
              Container(
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: IconButton(
                  icon: Icon(Icons.refresh_rounded, color: AppColors.orange),
                  tooltip: 'Actualiser les données',
                  onPressed: widget.onRefresh,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBadge({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: color.withOpacity(0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          // Champ de recherche avec icône améliorée
          Expanded(
            flex: 3,
            child: Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: ModelChampsDeRecherche(
                controller: _searchController,
                hintText: 'Recherche rapide : ID, magasin, utilisateur...',
                onChanged: _onSearchChanged,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Filtre amélioré
          Expanded(
            flex: 1,
            child: FiltreSimple(
              options: _getFilterOptions(),
              selectedOption: _selectedFilter,
              onOptionSelected: _onFilterChanged,
              iconColor: AppColors.orange,
              selectedColor: AppColors.orange,
              iconSize: 24.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceIndicators(Map<String, dynamic> stats) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          // Indicateurs de statut avec légende
          _buildStatusIndicator(Colors.green, '${stats['valides']} validés'),
          const SizedBox(width: 8),
          _buildStatusIndicator(Colors.red, '${stats['rejetes']} rejetés'),
          const SizedBox(width: 8),
          _buildStatusIndicator(
              Colors.amber, '${stats['enAttente']} en attente'),

          const Spacer(),

          // Indicateur de plateforme amélioré
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.orange.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.swap_horiz, size: 14, color: AppColors.orange),
                const SizedBox(width: 4),
                Text(
                  'Transferts',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildMainContent(List<TransfertData> filteredTransferts) {
    return Column(
      children: [
        // Compteur de résultats amélioré
        if (filteredTransferts.length != widget.transferts.length)
          _buildFilterResults(filteredTransferts),

        // Liste principale
        Expanded(
          child: filteredTransferts.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredTransferts.length,
                  itemBuilder: (context, index) {
                    final transfert = filteredTransferts[index];
                    final typeMessage = _getTypeTransfert(transfert);
                    final badgeColor = _getBadgeColor(transfert.badgeColor);

                    // Déterminer si le transfert est urgent
                    final isUrgent = transfert.status == 'pending' &&
                        DateTime.now()
                                .difference(transfert.dateTransfert)
                                .inHours >
                            48;

                    return MessageTransfertAttente(
                      transfertId: transfert.id,
                      nomMagasinSource: transfert.magasinSourceNom,
                      nomMagasinDestination: transfert.magasinDestinationNom,
                      dateTransfert: transfert.dateTransfert,
                      nombreProduits: transfert.nombreProduits,
                      montantTotal: transfert.montantTotal,
                      commentaire: transfert.commentaire,
                      typeMessage: typeMessage,
                      badgeText: transfert.badgeText,
                      badgeColor: badgeColor,
                      status: transfert.status,
                      isUrgent: isUrgent,
                      onVoirDetails: () => widget.onVoirDetails(transfert),
                      onValider: typeMessage == TypeTransfertMessage.entrant &&
                              transfert.status == 'pending'
                          ? () => widget.onValider(transfert)
                          : null,
                      onAnnuler: transfert.status == 'pending'
                          ? () => widget.onAnnuler(transfert)
                          : null,
                      onRevoir: widget.onRevoir != null
                          ? () => widget.onRevoir!(transfert)
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterResults(List<TransfertData> filteredTransferts) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.filter_list_rounded, color: Colors.blue, size: 18),
          const SizedBox(width: 8),
          Text(
            '${filteredTransferts.length} résultat(s) sur ${widget.transferts.length}',
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),

          if (filteredTransferts.isNotEmpty) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${NumberFormat("#,##0", "fr_FR").format(filteredTransferts.fold<double>(0.0, (sum, t) => sum + t.montantTotal))} CFA',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
          ],

          const Spacer(),

          // Boutons d'action
          if (_selectedFilter != 'Tous' || _searchQuery.isNotEmpty) ...[
            TextButton.icon(
              onPressed: () {
                _onFilterChanged('Tous');
                _onSearchChanged('');
                _searchController.clear();
              },
              icon: const Icon(Icons.clear_all, size: 16),
              label: const Text('Tout effacer'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.orange,
                textStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.gris.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _searchQuery.isNotEmpty || _selectedFilter != 'Tous'
                  ? Icons.search_off_rounded
                  : Icons.swap_horiz_rounded,
              size: 64,
              color: AppColors.gris.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _searchQuery.isNotEmpty || _selectedFilter != 'Tous'
                ? 'Aucun transfert trouvé'
                : 'Aucun transfert enregistré',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.gris.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Text(
              _searchQuery.isNotEmpty
                  ? 'Essayez avec des termes différents ou vérifiez l\'orthographe'
                  : _selectedFilter != 'Tous'
                      ? 'Aucun transfert ne correspond au filtre "$_selectedFilter"'
                      : 'Les transferts entre magasins apparaîtront ici une fois initiés',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.gris.withOpacity(0.6),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),

          // Actions contextuelles
          OutlinedButton.icon(
            onPressed: widget.onRefresh,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Actualiser'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.orange,
              side: BorderSide(color: AppColors.orange),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
