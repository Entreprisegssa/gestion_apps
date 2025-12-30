import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:intl/intl.dart';

class WidgetSortiesEntrepriseYedie extends StatefulWidget {
  final SortieStockYedie sortie;
  final String? logoUrl;
  final Color primaryColor;
  final Color backgroundColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final EdgeInsetsGeometry padding;
  final bool showGlow;
  final bool isActif;

  WidgetSortiesEntrepriseYedie({
    Key? key,
    required this.sortie,
    this.logoUrl,
    Color? primaryColor,
    this.backgroundColor = Colors.white,
    this.borderRadius = 12.0,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.padding = const EdgeInsets.all(16.0),
    this.showGlow = false,
    this.isActif = true,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<WidgetSortiesEntrepriseYedie> createState() =>
      _WidgetSortiesEntrepriseYedieState();
}

class _WidgetSortiesEntrepriseYedieState
    extends State<WidgetSortiesEntrepriseYedie>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _shadowAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.01).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _shadowAnimation = Tween<double>(begin: 4.0, end: 8.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onHover(bool hovering) {
    setState(() {
      _isHovered = hovering;
    });
    if (hovering) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }

  String get _dateFormatee {
    return DateFormat('dd/MM/yyyy à HH:mm')
        .format(widget.sortie.dateSortie.toDate());
  }

  String get _dateCreationFormatee {
    return DateFormat('dd/MM/yyyy').format(widget.sortie.dateCreation.toDate());
  }

  Color get _statutColor {
    return widget.isActif ? Colors.green : Colors.red;
  }

  String get _statutLabel {
    return widget.isActif ? 'VALIDE' : 'ANNULÉE';
  }

  Color get _borderColor {
    if (_isHovered) {
      return widget.primaryColor.withOpacity(0.3);
    } else {
      return Colors.grey.withOpacity(0.2);
    }
  }

  String get _typeSortieLabel {
    return 'SORTIE PRODUITS';
  }

  IconData get _typeSortieIcon {
    return Icons.outbox_outlined;
  }

  Color get _typeSortieColor {
    return AppColors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _onHover(true),
      onExit: (_) => _onHover(false),
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: GestureDetector(
              onTap: widget.isActif ? widget.onTap : null,
              child: Container(
                width: double.infinity,
                height: 120,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  color: widget.backgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: _shadowAnimation.value,
                      spreadRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                    if (_isHovered || widget.showGlow)
                      BoxShadow(
                        color: widget.primaryColor.withOpacity(0.15),
                        blurRadius: 12,
                        spreadRadius: 1,
                        offset: const Offset(0, 4),
                      ),
                  ],
                  border: Border.all(
                    color: _borderColor,
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  child: Stack(
                    children: [
                      // Overlay d'inactivité
                      if (!widget.isActif)
                        Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                          ),
                        ),

                      // Contenu principal
                      Padding(
                        padding: widget.padding,
                        child: Row(
                          children: [
                            // Logo de l'entreprise
                            _buildEntrepriseLogo(),

                            const SizedBox(width: 16),

                            // Informations principales
                            Expanded(
                              child: _buildMainContent(),
                            ),

                            const SizedBox(width: 12),

                            // Statistiques et actions
                            _buildStatsAndActions(),
                          ],
                        ),
                      ),

                      // Badge de statut
                      _buildStatusBadge(),

                      // Badge de type de sortie
                      _buildTypeBadge(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEntrepriseLogo() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: widget.primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: widget.primaryColor.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: widget.logoUrl != null && widget.logoUrl!.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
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
                      valueColor:
                          AlwaysStoppedAnimation<Color>(widget.primaryColor),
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
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.primaryColor.withOpacity(0.2),
            widget.primaryColor.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.business_outlined,
        color: widget.primaryColor,
        size: 32,
      ),
    );
  }

  Widget _buildMainContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // En-tête avec code de sortie
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.qr_code_2,
                  size: 16,
                  color: widget.primaryColor,
                ),
                const SizedBox(width: 6),
                Text(
                  'Code: ${widget.sortie.codeSortie}',
                  style: TextStyle(
                    color: widget.primaryColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              widget.sortie.nomEntreprise,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),

        // Informations secondaires
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.sortie.destinataire != null &&
                widget.sortie.destinataire!.isNotEmpty)
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 12,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Contact: ${widget.sortie.destinataire}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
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
            if (widget.sortie.saisiePar != null &&
                widget.sortie.saisiePar!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    Icons.person_add_outlined,
                    size: 12,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Par: ${widget.sortie.saisiePar}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildStatsAndActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Menu d'actions
        if (widget.showMenu) _buildMenu(),

        // Statistiques
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Nombre de produits
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: Colors.blue.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 14,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.sortie.nombreProduits}',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    'types',
                    style: TextStyle(
                      color: Colors.blue.shade600,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // Quantité totale
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: widget.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: widget.primaryColor.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.straighten,
                    size: 14,
                    color: widget.primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    NumberFormat("#,##0", "fr_FR")
                        .format(widget.sortie.quantiteTotale),
                    style: TextStyle(
                      color: widget.primaryColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    'items',
                    style: TextStyle(
                      color: widget.primaryColor.withOpacity(0.8),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Montant total supprimé car pas pertinent pour les sorties simples
          ],
        ),
      ],
    );
  }

  Widget _buildStatusBadge() {
    return Positioned(
      top: 8,
      left: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: _statutColor,
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(
              color: _statutColor.withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.isActif ? Icons.check_circle : Icons.cancel,
              color: Colors.white,
              size: 10,
            ),
            const SizedBox(width: 4),
            Text(
              _statutLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeBadge() {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: _typeSortieColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: _typeSortieColor.withOpacity(0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _typeSortieIcon,
              color: _typeSortieColor,
              size: 10,
            ),
            const SizedBox(width: 4),
            Text(
              _typeSortieLabel,
              style: TextStyle(
                color: _typeSortieColor,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Options de la sortie',
      icon: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.grey.withOpacity(0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          Icons.more_vert_rounded,
          size: 16,
          color: widget.primaryColor,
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
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.visibility_outlined,
                    size: 16, color: Colors.blue),
              ),
              const SizedBox(width: 8),
              const Text('Voir produits sortis',
                  style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'imprimer',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.print, size: 16, color: Colors.green),
              ),
              const SizedBox(width: 8),
              const Text('Imprimer', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        // PopupMenuItem(
        //   value: 'modifier',
        //   child: Row(
        //     children: [
        //       Container(
        //         padding: const EdgeInsets.all(6),
        //         decoration: BoxDecoration(
        //           color: AppColors.orange.withOpacity(0.1),
        //           borderRadius: BorderRadius.circular(6),
        //         ),
        //         child: Icon(Icons.edit_outlined, size: 16, color: AppColors.orange),
        //       ),
        //       const SizedBox(width: 8),
        //       const Text('Modifier', style: TextStyle(fontSize: 13)),
        //     ],
        //   ),
        // ),
        // const PopupMenuDivider(),
        PopupMenuItem(
          value: 'annuler',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.cancel_outlined,
                    size: 16, color: Colors.red),
              ),
              const SizedBox(width: 8),
              const Text('Annuler', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}
