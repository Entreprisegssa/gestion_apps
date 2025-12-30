import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/models/chargement_widget.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

// Widget carte transfert pour mobile
enum TypeTransfertMobile { entrant, sortant }

class CarteTransfertMobile extends StatelessWidget {
  final String transfertId;
  final String nomMagasinSource;
  final String nomMagasinDestination;
  final DateTime dateTransfert;
  final int nombreProduits;
  final double montantTotal;
  final String? commentaire;
  final TypeTransfertMobile typeMessage;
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

  const CarteTransfertMobile({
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
    items.add(_buildMenuItem(
      'revoir',
      'Revoir',
      Icons.visibility_outlined,
      Colors.blue,
      'Revoir les détails du transfert',
    ));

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
        typeMessage == TypeTransfertMobile.entrant) {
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
                  typeMessage == TypeTransfertMobile.entrant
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
    return typeMessage == TypeTransfertMobile.entrant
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


// Widget principal ListeTransfertMobile
class ListeTransfertMobile extends StatefulWidget {
  final String magasinCourantId;
  final String magasinCourantNom;
  final List<TransfertData> transferts;
  final Function(TransfertData) onVoirDetails;
  final Function(TransfertData) onValider;
  final Function(TransfertData) onAnnuler;
  final Function(TransfertData)? onRevoir;
  final VoidCallback onRefresh;
  final bool isLoading;

  const ListeTransfertMobile({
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
  State<ListeTransfertMobile> createState() => _ListeTransfertMobileState();
}

class _ListeTransfertMobileState extends State<ListeTransfertMobile> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Déterminer le type de transfert selon le magasin courant
  TypeTransfertMobile _getTypeTransfert(TransfertData transfert) {
    return transfert.magasinDestinationId == widget.magasinCourantId
        ? TypeTransfertMobile.entrant
        : TypeTransfertMobile.sortant;
  }

  // Obtenir les transferts entrants
  List<TransfertData> get _transfertsEntrants {
    return widget.transferts
        .where((t) => t.magasinDestinationId == widget.magasinCourantId)
        .toList();
  }

  // Obtenir les transferts sortants
  List<TransfertData> get _transfertsSortants {
    return widget.transferts
        .where((t) => t.magasinSourceId == widget.magasinCourantId)
        .toList();
  }

  // Filtrer les transferts
  List<TransfertData> _getFilteredTransferts() {
    List<TransfertData> filtered = widget.transferts;

    // Filtres simplifiés pour mobile
    switch (_selectedFilter) {
      case 'Entrants':
        filtered = _transfertsEntrants;
        break;
      case 'Sortants':
        filtered = _transfertsSortants;
        break;
      case 'En attente':
        filtered = filtered.where((t) => t.status == 'pending').toList();
        break;
      case 'Validés':
        filtered = filtered.where((t) => t.status == 'validated').toList();
        break;
      case 'Récents':
        final yesterday = DateTime.now().subtract(const Duration(days: 1));
        filtered = filtered.where((t) => t.dateTransfert.isAfter(yesterday)).toList();
        break;
    }

    // Filtrer par recherche
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((transfert) {
        final searchLower = _searchQuery.toLowerCase();
        return transfert.id.toLowerCase().contains(searchLower) ||
            transfert.magasinSourceNom.toLowerCase().contains(searchLower) ||
            transfert.magasinDestinationNom.toLowerCase().contains(searchLower);
      }).toList();
    }

    return filtered;
  }

  // Options de filtre simplifiées pour mobile
  List<String> _getFilterOptions() {
    return ['Tous', 'En attente', 'Entrants', 'Sortants', 'Validés', 'Récents'];
  }

  // Calculer les statistiques mobiles
  Map<String, dynamic> _getStatistiquesMobile() {
    final entrantsEnAttente = widget.transferts
        .where((t) =>
            t.magasinDestinationId == widget.magasinCourantId &&
            t.status == 'pending')
        .length;
    
    final sortantsEnAttente = widget.transferts
        .where((t) =>
            t.magasinSourceId == widget.magasinCourantId &&
            t.status == 'pending')
        .length;

    return {
      'entrantsEnAttente': entrantsEnAttente,
      'sortantsEnAttente': sortantsEnAttente,
      'total': widget.transferts.length,
    };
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
        message: 'Chargement...',
        couleurPrimaire: AppColors.vert,
        couleurFond: Colors.white,
      );
    }

    final filteredTransferts = _getFilteredTransferts();
    final stats = _getStatistiquesMobile();

    return Column(
      children: [
        // Header mobile compact
        _buildMobileHeader(stats),

        // Barre de recherche et filtres mobiles
        _buildMobileSearchAndFilter(),

        // Liste principale
        Expanded(
          child: _buildMobileContent(filteredTransferts),
        ),
      ],
    );
  }

  Widget _buildMobileHeader(Map<String, dynamic> stats) {
    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Titre avec refresh
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(Icons.swap_horiz, color: AppColors.vert, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.magasinCourantNom,
                  style: TextStyle(
                    color: AppColors.vert,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: Icon(Icons.refresh, color: AppColors.vert, size: 18),
                onPressed: widget.onRefresh,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(4),
              ),
            ],
          ),
          
          const SizedBox(height: 8),
          
          // Stats compactes
          Row(
            children: [
              Expanded(
                child: _buildStatBadgeMobile(
                  '${stats['entrantsEnAttente']}',
                  'Entrants',
                  Colors.orange,
                  Icons.call_received,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatBadgeMobile(
                  '${stats['sortantsEnAttente']}',
                  'Sortants',
                  Colors.blue,
                  Icons.call_made,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatBadgeMobile(
                  '${stats['total']}',
                  'Total',
                  AppColors.vert,
                  Icons.all_inclusive,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatBadgeMobile(String value, String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              color: color.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileSearchAndFilter() {

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          // Champ de recherche avec icône améliorée
          Expanded(
            flex: 6,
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

  Widget _buildMobileContent(List<TransfertData> filteredTransferts) {
    if (filteredTransferts.isEmpty) {
      return _buildEmptyStateMobile();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: filteredTransferts.length,
      itemBuilder: (context, index) {
        final transfert = filteredTransferts[index];
        final typeMessage = _getTypeTransfert(transfert);
        final badgeColor = _getBadgeColor(transfert.badgeColor);

        // Déterminer si urgent
        final isUrgent = transfert.status == 'pending' &&
            DateTime.now().difference(transfert.dateTransfert).inHours > 48;

        return CarteTransfertMobile(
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
                      onValider: typeMessage == TypeTransfertMobile.entrant &&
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
    );
  }

  Widget _buildEmptyStateMobile() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.gris.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _searchQuery.isNotEmpty || _selectedFilter != 'Tous'
                  ? Icons.search_off
                  : Icons.swap_horiz,
              size: 48,
              color: AppColors.gris.withOpacity(0.5),
            ),
          ),
          
          const SizedBox(height: 16),
          
          Text(
            _searchQuery.isNotEmpty || _selectedFilter != 'Tous'
                ? 'Aucun résultat'
                : 'Aucun transfert',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.gris.withOpacity(0.7),
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
            _searchQuery.isNotEmpty
                ? 'Essayez un autre terme'
                : 'Les transferts apparaîtront ici',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.gris.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          OutlinedButton.icon(
            onPressed: widget.onRefresh,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Actualiser'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.vert,
              side: BorderSide(color: AppColors.vert),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }
}