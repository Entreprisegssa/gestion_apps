import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:intl/intl.dart';

class WidgetSortiesEntrepriseYediePhone extends StatefulWidget {
  final SortieStockYedie sortie;
  final String? logoUrl;
  final Color? primaryColor;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final bool isActif;

  const WidgetSortiesEntrepriseYediePhone({
    Key? key,
    required this.sortie,
    this.logoUrl,
    this.primaryColor,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.isActif = true,
  }) : super(key: key);

  @override
  State<WidgetSortiesEntrepriseYediePhone> createState() => 
      _WidgetSortiesEntrepriseYediePhoneState();
}

class _WidgetSortiesEntrepriseYediePhoneState 
    extends State<WidgetSortiesEntrepriseYediePhone> {

  Color get _primaryColor => widget.primaryColor ?? AppColors.orange;

  String get _dateFormatee {
    return DateFormat('dd/MM/yy HH:mm').format(widget.sortie.dateSortie.toDate());
  }

  Color get _statutColor {
    return widget.sortie.isValide ? Colors.green : Colors.red;
  }

  String get _statutLabel {
    return widget.sortie.isValide ? 'VALIDE' : 'ANNULÉE';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.isActif ? widget.onTap : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: widget.sortie.isValide 
                ? Colors.grey.shade200 
                : Colors.red.shade200,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Overlay d'inactivité pour les sorties annulées
            if (!widget.sortie.isValide)
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),

            // Contenu principal
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // Ligne 1: Logo, Code + Entreprise, Menu
                  Row(
                    children: [
                      // Logo compact
                      _buildCompactLogo(),
                      
                      const SizedBox(width: 12),
                      
                      // Informations principales
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Code de la sortie
                            Row(
                              children: [
                                Icon(
                                  Icons.qr_code_2,
                                  size: 14,
                                  color: _primaryColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.sortie.codeSortie,
                                  style: TextStyle(
                                    color: _primaryColor,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            
                            const SizedBox(height: 2),
                            
                            // Nom de l'entreprise
                            Text(
                              widget.sortie.nomEntreprise,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      
                      // Menu d'actions
                      if (widget.showMenu) _buildCompactMenu(),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Ligne 2: Statistiques et informations
                  Row(
                    children: [
                      // Statistiques
                      Expanded(
                        child: Row(
                          children: [
                            // Nombre de produits
                            _buildStatChip(
                              icon: Icons.inventory_2_outlined,
                              value: '${widget.sortie.nombreProduits}',
                              label: 'types',
                              color: Colors.blue,
                            ),
                            
                            const SizedBox(width: 8),
                            
                            // Quantité totale
                            _buildStatChip(
                              icon: Icons.straighten,
                              value: NumberFormat("#,##0", "fr_FR")
                                  .format(widget.sortie.quantiteTotale),
                              label: 'items',
                              color: _primaryColor,
                            ),
                          ],
                        ),
                      ),
                      
                      // Date
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 12,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _dateFormatee,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          
                          // Contact si disponible
                          if (widget.sortie.destinataire != null && 
                              widget.sortie.destinataire!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  size: 12,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.sortie.destinataire!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Badge de statut
            _buildStatusBadge(),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactLogo() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: _primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _primaryColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: widget.logoUrl != null && widget.logoUrl!.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.network(
                widget.logoUrl!,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return _buildDefaultLogo();
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
                      strokeWidth: 2,
                    ),
                  );
                },
              ),
            )
          : _buildDefaultLogo(),
    );
  }

  Widget _buildDefaultLogo() {
    return Icon(
      Icons.business_outlined,
      color: widget.primaryColor,
      size: 24,
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            ' $label',
            style: TextStyle(
              color: color.withOpacity(0.8),
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge() {
    return Positioned(
      top: 6,
      right: 6,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: _statutColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          _statutLabel,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildCompactMenu() {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      tooltip: 'Actions',
      icon: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.grey.shade300,
            width: 0.5,
          ),
        ),
        child: Icon(
          Icons.more_vert,
          size: 14,
          color: Colors.grey[700],
        ),
      ),
      onSelected: (String action) {
        if (widget.onMenuTap != null) {
          widget.onMenuTap!(action);
        }
      },
      itemBuilder: (BuildContext context) => [
        PopupMenuItem(
          value: 'details',
          height: 40,
          child: Row(
            children: [
              Icon(Icons.visibility_outlined, size: 16, color: Colors.blue),
              const SizedBox(width: 8),
              const Text('Détails', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'imprimer',
          height: 40,
          child: Row(
            children: [
              Icon(Icons.print, size: 16, color: Colors.green),
              const SizedBox(width: 8),
              const Text('Imprimer', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        if (widget.sortie.isValide)
          PopupMenuItem(
            value: 'modifier',
            height: 40,
            child: Row(
              children: [
                Icon(Icons.edit_outlined, size: 16, color: AppColors.orange),
                const SizedBox(width: 8),
                const Text('Modifier', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        if (widget.sortie.isValide)
          PopupMenuItem(
            value: 'annuler',
            height: 40,
            child: Row(
              children: [
                Icon(Icons.cancel_outlined, size: 16, color: Colors.red),
                const SizedBox(width: 8),
                const Text('Annuler', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
      ],
    );
  }
}