import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum TypeTransfertMessage { entrant, sortant }

class MessageTransfertAttente extends StatelessWidget {
  // Informations du transfert
  final String transfertId;
  final String nomMagasinSource;
  final String nomMagasinDestination;
  final DateTime dateTransfert;
  final int nombreProduits;
  final double montantTotal;
  final String? commentaire;
  final String? utilisateurNom;
  final String status;

  // Type de message
  final TypeTransfertMessage typeMessage;

  // Actions disponibles
  final VoidCallback onVoirDetails;
  final VoidCallback? onValider;
  final VoidCallback? onAnnuler;
  final VoidCallback? onModifier;
  final VoidCallback? onDupliquer;
  final VoidCallback? onImprimer;
  final VoidCallback? onPartager;
  final VoidCallback? onRevoir;
  final Function(String action)? onMenuTap;

  // Configuration
  final bool isUrgent;
  final Duration? tempsRestant;
  final bool showAdvancedActions;
  final bool showMenu;

  const MessageTransfertAttente({
    Key? key,
    required this.transfertId,
    required this.nomMagasinSource,
    required this.nomMagasinDestination,
    required this.dateTransfert,
    required this.nombreProduits,
    required this.montantTotal,
    this.commentaire,
    this.utilisateurNom,
    this.status = 'pending',
    required this.typeMessage,
    required this.onVoirDetails,
    this.onValider,
    this.onAnnuler,
    this.onModifier,
    this.onDupliquer,
    this.onImprimer,
    this.onPartager,
    this.onRevoir,
    this.onMenuTap,
    this.isUrgent = false,
    this.tempsRestant,
    this.showAdvancedActions = true,
    this.showMenu = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60, // HAUTEUR FIXE ULTRA-COMPACTE
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getThemeColor().withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _getThemeColor().withOpacity(0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            // Icône + Badge statut
            Stack(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _getThemeColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _getThemeColor().withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    _getTypeIcon(),
                    color: _getThemeColor(),
                    size: 16,
                  ),
                ),
                // Badge de statut minuscule
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _getStatusColor(),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 8),

            // Informations principales en colonne compacte
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Ligne 1: Titre + Statut + Urgence
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _getTitle(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _getThemeColor(),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Badge statut textuel ultra-compact
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: _getStatusColor().withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _getStatusText(),
                          style: TextStyle(
                            fontSize: 7,
                            fontWeight: FontWeight.w600,
                            color: _getStatusColor(),
                          ),
                        ),
                      ),
                      if (isUrgent) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 3, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Text(
                            'URGENT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 6,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 2),

                  // Ligne 2: Direction + Produits + Montant + Date sur une seule ligne
                  Row(
                    children: [
                      // Direction
                      Icon(Icons.store_outlined,
                          size: 10, color: _getThemeColor()),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: 3,
                        child: Text(
                          typeMessage == TypeTransfertMessage.entrant
                              ? 'De: $nomMagasinSource'
                              : 'Vers: $nomMagasinDestination',
                          style: TextStyle(
                            fontSize: 9,
                            color: _getThemeColor(),
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      // Séparateur
                      Container(
                        width: 1,
                        height: 10,
                        color: Colors.grey.shade300,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                      ),

                      // Produits
                      Icon(Icons.inventory_2_outlined,
                          size: 10, color: Colors.blue.shade600),
                      const SizedBox(width: 2),
                      Text(
                        '$nombreProduits',
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.blue.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      // Séparateur
                      Container(
                        width: 1,
                        height: 10,
                        color: Colors.grey.shade300,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                      ),

                      // Montant
                      Icon(Icons.account_balance_wallet_outlined,
                          size: 10, color: Colors.green.shade600),
                      const SizedBox(width: 2),
                      Text(
                        '${NumberFormat.compact(locale: 'fr').format(montantTotal)}',
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.green.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      // Séparateur
                      Container(
                        width: 1,
                        height: 10,
                        color: Colors.grey.shade300,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                      ),

                      // Date
                      Icon(Icons.schedule_outlined,
                          size: 10, color: Colors.grey.shade600),
                      const SizedBox(width: 2),
                      Text(
                        _formatDateCompact(),
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Menu contextuel ultra-compact
            if (showMenu) _buildUltraCompactMenu(context),
          ],
        ),
      ),
    );
  }

  Widget _buildUltraCompactMenu(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          elevation: 6,
          shadowColor: Colors.black.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      child: PopupMenuButton<String>(
        tooltip: 'Options',
        padding: EdgeInsets.zero,
        icon: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: _getThemeColor().withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Icon(
            Icons.more_vert_rounded,
            size: 14,
            color: _getThemeColor(),
          ),
        ),
        offset: const Offset(0, 30),
        onSelected: (String action) {
          if (onMenuTap != null) {
            onMenuTap!(action);
          } else {
            _handleMenuAction(action);
          }
        },
        itemBuilder: (BuildContext context) => _buildCompactMenuItems(),
      ),
    );
  }

  List<PopupMenuEntry<String>> _buildCompactMenuItems() {
    List<PopupMenuEntry<String>> items = [];

    // TOUJOURS VISIBLE : Voir détails
    items.add(_buildCompactMenuItem(
      'voir_details',
      'Détails',
      Icons.visibility_outlined,
      Colors.blue,
    ));

    // RESTRICTION : Bouton "Valider" - uniquement pour transferts entrants en attente
    if (onValider != null &&
        status == 'pending' &&
        typeMessage == TypeTransfertMessage.entrant) {
      items.add(_buildCompactMenuItem(
        'valider',
        'Valider',
        Icons.check_circle_outline,
        Colors.green,
      ));
    }

    // RESTRICTION : Bouton "Revoir" - UNIQUEMENT pour le magasin destinataire ET quand PAS validé
    if (onRevoir != null &&
        typeMessage == TypeTransfertMessage.entrant &&
        status != 'validated' &&
        status != 'completed') {
      items.add(_buildCompactMenuItem(
        'revoir',
        'Revoir',
        Icons.rate_review_outlined,
        Colors.purple,
      ));
    }

    // RESTRICTION : Bouton "Annuler" - uniquement pour transferts en attente
    if (onAnnuler != null && status == 'pending') {
      items.add(_buildCompactMenuItem(
        'annuler',
        'Annuler',
        Icons.cancel_outlined,
        Colors.red,
      ));
    }

    return items;
  }

  PopupMenuItem<String> _buildCompactMenuItem(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      height: 35, // Hauteur réduite des items
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              icon,
              color: color,
              size: 14,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFF2D3748),
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'voir_details':
        onVoirDetails();
        break;
      case 'valider':
        if (onValider != null) onValider!();
        break;
      case 'revoir':
        if (onRevoir != null) onRevoir!();
        break;
      case 'annuler':
        if (onAnnuler != null) onAnnuler!();
        break;
    }
  }

  // ===== MÉTHODES UTILITAIRES =====

  Color _getThemeColor() {
    return typeMessage == TypeTransfertMessage.entrant
        ? Colors.orange
        : Colors.blue;
  }

  Color _getStatusColor() {
    switch (status) {
      case 'pending':
        return Colors.amber;
      case 'validated':
      case 'completed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText() {
    switch (status) {
      case 'pending':
        return 'ATTENTE';
      case 'validated':
        return 'VALIDÉ';
      case 'completed':
        return 'TERMINÉ';
      case 'rejected':
        return 'REJETÉ';
      default:
        return 'INCONNU';
    }
  }

  IconData _getTypeIcon() {
    return typeMessage == TypeTransfertMessage.entrant
        ? Icons.call_received_rounded
        : Icons.call_made_rounded;
  }

  String _getTitle() {
    return typeMessage == TypeTransfertMessage.entrant
        ? 'Transfert reçu'
        : 'Transfert envoyé';
  }

  String _formatDateCompact() {
    final now = DateTime.now();
    final difference = now.difference(dateTransfert);

    if (difference.inDays > 0) {
      return '${difference.inDays}j';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}min';
    } else {
      return 'maintenant';
    }
  }

  String _formatTempsRestant() {
    if (tempsRestant == null) return '';

    if (tempsRestant!.inDays > 0) {
      return '${tempsRestant!.inDays}j';
    } else if (tempsRestant!.inHours > 0) {
      return '${tempsRestant!.inHours}h';
    } else {
      return '${tempsRestant!.inMinutes}min';
    }
  }
}
