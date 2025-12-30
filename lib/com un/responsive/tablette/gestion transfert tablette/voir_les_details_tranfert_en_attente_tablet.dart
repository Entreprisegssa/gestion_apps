import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';

class VoirLesDetailsTranfertEnAttenteTablet extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final VoidCallback? onScreenOpen;
  final VoidCallback? onScreenClose;

  const VoirLesDetailsTranfertEnAttenteTablet({
    super.key,
    required this.transfert,
    this.onScreenOpen,
    this.onScreenClose,
  });

  @override
  State<VoirLesDetailsTranfertEnAttenteTablet> createState() =>
      _VoirLesDetailsTranfertEnAttenteTabletState();
}

class _VoirLesDetailsTranfertEnAttenteTabletState
    extends State<VoirLesDetailsTranfertEnAttenteTablet>
    with SingleTickerProviderStateMixin {
  // ===== CONTRÔLEURS ET SERVICES =====
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initializeAnimation();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onScreenOpen != null) {
        widget.onScreenOpen!();
      }
    });
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ===== FERMETURE AVEC CALLBACK =====
  void _fermerEcran() {
    _animationController.reverse().then((_) {
      if (widget.onScreenClose != null) {
        widget.onScreenClose!();
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  // ===== HEADER ADAPTÉ POUR TABLET =====
  Widget _buildTabletHeader() {
    final status = widget.transfert['status'] ??
        widget.transfert['typeAffichage'] ??
        'pending';

    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case 'pending':
      case 'entrant_attente':
      case 'sortant_attente':
        statusColor = Colors.orange;
        statusText = 'EN ATTENTE';
        statusIcon = Icons.pending_actions;
        break;
      case 'validated':
      case 'entrant_valide':
      case 'sortant_valide':
        statusColor = Colors.green;
        statusText = 'VALIDÉ';
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
      case 'entrant_rejete':
      case 'sortant_rejete':
        statusColor = Colors.red;
        statusText = 'REJETÉ';
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = Colors.grey;
        statusText = 'TERMINÉ';
        statusIcon = Icons.done;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            statusColor,
            statusColor.withOpacity(0.85),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              statusIcon,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DÉTAILS DU TRANSFERT',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        statusText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'ID: ${widget.transfert['id'] ?? 'N/A'}',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 16),
            child: IconButton(
              onPressed: _fermerEcran,
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              tooltip: 'Fermer',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== SECTION AVEC DESIGN AMÉLIORÉ =====
  Widget _buildTabletSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.grey.shade50,
                  Colors.grey.shade100,
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationsGenerales() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                'Date de création',
                dateTransfert != null
                    ? DateFormat('dd/MM/yyyy à HH:mm')
                        .format(dateTransfert.toDate())
                    : 'N/A',
                Icons.calendar_today,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoItem(
                'Créé par',
                widget.transfert['utilisateurNom'] ?? 'N/A',
                Icons.person,
                Colors.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                'Magasin source',
                widget.transfert['magasinSourceNom'] ?? 'N/A',
                Icons.store_outlined,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoItem(
                'Magasin destination',
                widget.transfert['magasinDestinationNom'] ?? 'N/A',
                Icons.store,
                AppColors.vert,
              ),
            ),
          ],
        ),
        if (widget.transfert['validePar'] != null ||
            widget.transfert['dateValidation'] != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              if (widget.transfert['validePar'] != null)
                Expanded(
                  child: _buildInfoItem(
                    'Validé par',
                    widget.transfert['nomValidateur'] ??
                        widget.transfert['validePar'],
                    Icons.verified_user,
                    Colors.green,
                  ),
                ),
              if (widget.transfert['validePar'] != null &&
                  widget.transfert['dateValidation'] != null)
                const SizedBox(width: 16),
              if (widget.transfert['dateValidation'] != null)
                Expanded(
                  child: _buildInfoItem(
                    'Date validation',
                    DateFormat('dd/MM/yyyy à HH:mm').format(
                        (widget.transfert['dateValidation'] as Timestamp)
                            .toDate()),
                    Icons.event_available,
                    Colors.green,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildInfoItem(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumeSection() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];
    final double totalTransfert =
        (widget.transfert['totalTransfert'] ?? 0).toDouble();

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Total produits',
            '${produits.length}',
            Icons.inventory_2_outlined,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Montant total',
            '${totalTransfert.toStringAsFixed(0)} CFA',
            Icons.account_balance_wallet,
            AppColors.vert,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Statut',
            _getStatusText(),
            _getStatusIcon(),
            _getStatusColor(),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProduitsSection() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];

    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: produits.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucun produit dans ce transfert',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: produits.length,
              itemBuilder: (context, index) {
                final produit = produits[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: _buildProduitCard(produit, index),
                );
              },
            ),
    );
  }

  Widget _buildProduitCard(Map<String, dynamic> produit, int index) {
    final quantite = (produit['quantite'] ?? 0).toDouble();
    final prixAchat = (produit['prixAchat'] ?? 0).toDouble();
    final prixVente = (produit['prixVente'] ?? 0).toDouble();
    final totalAchat = (produit['totalAchat'] ?? 0).toDouble();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  produit['produitNom'] ?? 'Produit ${index + 1}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildProduitDetailItem(
                  'Quantité',
                  '${quantite.toStringAsFixed(0)} ${produit['unite'] ?? ''}',
                  Icons.straighten,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildProduitDetailItem(
                  'Prix achat',
                  '${prixAchat.toStringAsFixed(0)} CFA',
                  Icons.attach_money,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildProduitDetailItem(
                  'Prix vente',
                  '${prixVente.toStringAsFixed(0)} CFA',
                  Icons.sell,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildProduitDetailItem(
                  'Total',
                  '${totalAchat.toStringAsFixed(0)} CFA',
                  Icons.calculate,
                  Colors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProduitDetailItem(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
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
          ),
        ],
      ),
    );
  }

  Widget _buildCommentairesSection() {
    final List<Widget> commentaires = [];

    if (widget.transfert['commentaireEmetteur'] != null) {
      commentaires.add(_buildCommentCard(
        'Message de l\'émetteur',
        widget.transfert['commentaireEmetteur'],
        Colors.blue,
        Icons.send,
      ));
    }

    if (widget.transfert['commentaireValidation'] != null) {
      commentaires.add(_buildCommentCard(
        'Commentaire de validation',
        widget.transfert['commentaireValidation'],
        Colors.green,
        Icons.check_circle,
      ));
    }

    if (widget.transfert['motifAnnulation'] != null) {
      commentaires.add(_buildCommentCard(
        'Motif d\'annulation',
        widget.transfert['motifAnnulation'],
        Colors.red,
        Icons.cancel,
      ));
    }

    if (widget.transfert['motifRejet'] != null) {
      commentaires.add(_buildCommentCard(
        'Motif de rejet',
        widget.transfert['motifRejet'],
        Colors.red,
        Icons.block,
      ));
    }

    return Column(children: commentaires);
  }

  Widget _buildCommentCard(
      String title, String comment, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            comment,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor() {
    final status = widget.transfert['status'] ??
        widget.transfert['typeAffichage'] ??
        'pending';
    switch (status) {
      case 'pending':
      case 'entrant_attente':
      case 'sortant_attente':
        return Colors.orange;
      case 'validated':
      case 'entrant_valide':
      case 'sortant_valide':
        return Colors.green;
      case 'rejected':
      case 'entrant_rejete':
      case 'sortant_rejete':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText() {
    final status = widget.transfert['status'] ??
        widget.transfert['typeAffichage'] ??
        'pending';
    switch (status) {
      case 'pending':
      case 'entrant_attente':
      case 'sortant_attente':
        return 'EN ATTENTE';
      case 'validated':
      case 'entrant_valide':
      case 'sortant_valide':
        return 'VALIDÉ';
      case 'rejected':
      case 'entrant_rejete':
      case 'sortant_rejete':
        return 'REJETÉ';
      default:
        return 'TERMINÉ';
    }
  }

  IconData _getStatusIcon() {
    final status = widget.transfert['status'] ??
        widget.transfert['typeAffichage'] ??
        'pending';
    switch (status) {
      case 'pending':
      case 'entrant_attente':
      case 'sortant_attente':
        return Icons.pending_actions;
      case 'validated':
      case 'entrant_valide':
      case 'sortant_valide':
        return Icons.check_circle;
      case 'rejected':
      case 'entrant_rejete':
      case 'sortant_rejete':
        return Icons.cancel;
      default:
        return Icons.done;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Scaffold(
              backgroundColor: Colors.grey.shade100,
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey.shade100, Colors.white],
                  ),
                ),
                child: Column(
                  children: [
                    // ===== HEADER FIXE TABLET =====
                    _buildTabletHeader(),

                    // ===== CONTENU SCROLLABLE =====
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Bloc 1: Résumé
                            _buildTabletSection(
                              title: 'Résumé du transfert',
                              icon: Icons.summarize_outlined,
                              children: [_buildResumeSection()],
                            ),

                            // Bloc 2: Informations générales
                            _buildTabletSection(
                              title: 'Informations générales',
                              icon: Icons.info_outlined,
                              children: [_buildInformationsGenerales()],
                            ),

                            // Bloc 3: Produits
                            _buildTabletSection(
                              title:
                                  'Produits (${(widget.transfert['produits'] ?? []).length})',
                              icon: Icons.list_alt,
                              children: [_buildProduitsSection()],
                            ),

                            // Bloc 4: Commentaires (si existants)
                            if (widget.transfert['commentaireValidation'] !=
                                    null ||
                                widget.transfert['motifAnnulation'] != null ||
                                widget.transfert['motifRejet'] != null ||
                                widget.transfert['commentaireEmetteur'] != null)
                              _buildTabletSection(
                                title: 'Commentaires et notes',
                                icon: Icons.comment_outlined,
                                children: [_buildCommentairesSection()],
                              ),

                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
