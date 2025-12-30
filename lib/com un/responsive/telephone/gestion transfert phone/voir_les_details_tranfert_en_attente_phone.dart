import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';

class VoirLesDetailsTranfertEnAttentePhone extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;

  const VoirLesDetailsTranfertEnAttentePhone({
    super.key,
    required this.transfert,
    this.onSheetOpen,
    this.onSheetClose,
  });

  @override
  State<VoirLesDetailsTranfertEnAttentePhone> createState() => _VoirLesDetailsTranfertEnAttentePhoneState();
}

class _VoirLesDetailsTranfertEnAttentePhoneState extends State<VoirLesDetailsTranfertEnAttentePhone> {
  @override
  void initState() {
    super.initState();
    print('📱 BottomSheet détails transfert - initState()');
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
  }

  // ===== FERMETURE =====
  void _fermerBottomSheet() {
    if (widget.onSheetClose != null) {
      widget.onSheetClose!();
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  // ===== SECTION AVEC DESIGN MOBILE OPTIMISÉ =====
  Widget _buildMobileSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Color? backgroundColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _getStatusColor().withOpacity(0.08),
                  _getStatusColor().withOpacity(0.12),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getStatusColor().withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: _getStatusColor(), size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumeSection() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];
    final double totalTransfert = (widget.transfert['totalTransfert'] ?? 0).toDouble();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryItem(
                'Produits',
                '${produits.length}',
                Icons.inventory_2_outlined,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryItem(
                'Montant',
                '${totalTransfert.toStringAsFixed(0)} CFA',
                Icons.account_balance_wallet,
                AppColors.vert,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryItem(
                'Statut',
                _getStatusText(),
                _getStatusIcon(),
                _getStatusColor(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryItem(
                'ID',
                '${widget.transfert['id'] ?? 'N/A'}',
                Icons.tag,
                Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInformationsGenerales() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;
    
    return Column(
      children: [
        _buildInfoItem(
          'Date de création',
          dateTransfert != null 
              ? DateFormat('dd/MM/yyyy HH:mm').format(dateTransfert.toDate())
              : 'N/A',
          Icons.calendar_today,
          Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildInfoItem(
          'Créé par',
          widget.transfert['utilisateurNom'] ?? 'N/A',
          Icons.person,
          Colors.purple,
        ),
        const SizedBox(height: 12),
        _buildInfoItem(
          'Source',
          widget.transfert['magasinSourceNom'] ?? 'N/A',
          Icons.store_outlined,
          Colors.orange,
        ),
        const SizedBox(height: 12),
        _buildInfoItem(
          'Destination',
          widget.transfert['magasinDestinationNom'] ?? 'N/A',
          Icons.store,
          AppColors.vert,
        ),
        if (widget.transfert['validePar'] != null) ...[
          const SizedBox(height: 12),
          _buildInfoItem(
            'Validé par',
            widget.transfert['nomValidateur'] ?? widget.transfert['validePar'],
            Icons.verified_user,
            Colors.green,
          ),
        ],
        if (widget.transfert['dateValidation'] != null) ...[
          const SizedBox(height: 12),
          _buildInfoItem(
            'Date validation',
            DateFormat('dd/MM/yyyy HH:mm').format(
              (widget.transfert['dateValidation'] as Timestamp).toDate()
            ),
            Icons.event_available,
            Colors.green,
          ),
        ],
      ],
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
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

  Widget _buildProduitsSection() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];

    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: produits.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aucun produit',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: produits.length,
              itemBuilder: (context, index) {
                final produit = produits[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  produit['produitNom'] ?? 'Produit ${index + 1}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildProduitDetailItem(
                  'Qté',
                  '${quantite.toStringAsFixed(0)} ${produit['unite'] ?? ''}',
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildProduitDetailItem(
                  'Prix A.',
                  '${prixAchat.toStringAsFixed(0)}',
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _buildProduitDetailItem(
                  'Prix V.',
                  '${prixVente.toStringAsFixed(0)}',
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildProduitDetailItem(
                  'Total',
                  '${totalAchat.toStringAsFixed(0)} CFA',
                  Colors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProduitDetailItem(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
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
        'Message émetteur',
        widget.transfert['commentaireEmetteur'],
        Colors.blue,
        Icons.send,
      ));
    }

    if (widget.transfert['commentaireValidation'] != null) {
      commentaires.add(_buildCommentCard(
        'Validation',
        widget.transfert['commentaireValidation'],
        Colors.green,
        Icons.check_circle,
      ));
    }

    if (widget.transfert['motifAnnulation'] != null) {
      commentaires.add(_buildCommentCard(
        'Annulation',
        widget.transfert['motifAnnulation'],
        Colors.red,
        Icons.cancel,
      ));
    }

    if (widget.transfert['motifRejet'] != null) {
      commentaires.add(_buildCommentCard(
        'Rejet',
        widget.transfert['motifRejet'],
        Colors.red,
        Icons.block,
      ));
    }

    return Column(children: commentaires);
  }

  Widget _buildCommentCard(String title, String comment, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 14,
                  color: color,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade700,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor() {
    final status = widget.transfert['status'] ?? widget.transfert['typeAffichage'] ?? 'pending';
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
    final status = widget.transfert['status'] ?? widget.transfert['typeAffichage'] ?? 'pending';
    switch (status) {
      case 'pending':
      case 'entrant_attente':
      case 'sortant_attente':
        return 'ATTENTE';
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
    final status = widget.transfert['status'] ?? widget.transfert['typeAffichage'] ?? 'pending';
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
    print('📱 BottomSheet détails transfert - build()');

    return DraggableScrollableSheet(
      initialChildSize: 0.95,
      minChildSize: 0.6,
      maxChildSize: 0.98,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== POIGNÉE DU BOTTOM SHEET =====
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // ===== HEADER =====
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _getStatusColor().withOpacity(0.1),
                    _getStatusColor().withOpacity(0.05),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _getStatusColor(),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: _getStatusColor().withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      _getStatusIcon(),
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Détails du transfert',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getStatusColor().withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _getStatusText(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _getStatusColor(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'ID: ${widget.transfert['id'] ?? 'N/A'}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _fermerBottomSheet,
                    icon: const Icon(Icons.close, color: Colors.grey),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),

            // ===== CONTENU DU FORMULAIRE =====
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey.shade50, Colors.white],
                  ),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ===== RÉSUMÉ =====
                      _buildMobileSection(
                        title: 'Résumé',
                        icon: Icons.summarize_outlined,
                        children: [_buildResumeSection()],
                      ),

                      // ===== INFORMATIONS =====
                      _buildMobileSection(
                        title: 'Informations',
                        icon: Icons.info_outlined,
                        children: [_buildInformationsGenerales()],
                      ),

                      // ===== PRODUITS =====
                      _buildMobileSection(
                        title: 'Produits (${(widget.transfert['produits'] ?? []).length})',
                        icon: Icons.list_alt,
                        children: [_buildProduitsSection()],
                      ),

                      // ===== COMMENTAIRES =====
                      if (widget.transfert['commentaireValidation'] != null || 
                          widget.transfert['motifAnnulation'] != null ||
                          widget.transfert['motifRejet'] != null ||
                          widget.transfert['commentaireEmetteur'] != null)
                        _buildMobileSection(
                          title: 'Commentaires',
                          icon: Icons.comment_outlined,
                          children: [_buildCommentairesSection()],
                        ),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== MÉTHODE STATIQUE POUR AFFICHER LE BOTTOMSHEET =====
  static Future<T?> show<T>({
    required BuildContext context,
    required Map<String, dynamic> transfert,
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    print('📱 VoirLesDetailsTranfertEnAttentePhone.show() appelée');

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        print('📱 Builder du BottomSheet détails appelé');
        return VoirLesDetailsTranfertEnAttentePhone(
          transfert: transfert,
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
        );
      },
    );
  }
}