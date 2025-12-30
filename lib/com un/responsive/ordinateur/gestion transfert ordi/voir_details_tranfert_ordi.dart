import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class VoirDetailsTranfertOrdi extends StatefulWidget {
  final Map<String, dynamic>? transfertSelectionne;
  final VoidCallback? onClose;

  const VoirDetailsTranfertOrdi({
    super.key,
    this.transfertSelectionne,
    this.onClose,
  });

  @override
  State<VoirDetailsTranfertOrdi> createState() => _VoirDetailsTranfertOrdiState();
}

class _VoirDetailsTranfertOrdiState extends State<VoirDetailsTranfertOrdi>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    // Animation de glissement depuis la droite
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInOut,
    ));

    // Animation de fade
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    // Démarrer les animations
    _slideController.forward();
    _fadeController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _fermerDetails() {
    _slideController.reverse().then((_) {
      widget.onClose?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.transfertSelectionne == null) {
      return _buildEmptyState();
    }

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(-5, 5),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 40,
                spreadRadius: 5,
                offset: const Offset(-10, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _buildContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade300,
          style: BorderStyle.solid,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Sélectionnez un transfert',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'pour voir les détails',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final transfert = widget.transfertSelectionne!;
    final status = transfert['status'] ?? transfert['typeAffichage'] ?? 'pending';
    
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            statusColor,
            statusColor.withOpacity(0.8),
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    statusIcon,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    statusText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: _fermerDetails,
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                splashRadius: 18,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Détails du transfert',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'ID: ${transfert['id'] ?? 'N/A'}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final transfert = widget.transfertSelectionne!;
    final dateTransfert = transfert['dateTransfert'] as Timestamp?;
    final List<dynamic> produits = transfert['produits'] ?? [];
    final double totalTransfert = (transfert['totalTransfert'] ?? 0).toDouble();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Informations générales
          _buildSection(
            title: 'Informations générales',
            icon: Icons.info_outline,
            child: Column(
              children: [
                _buildInfoRow('Date de création', 
                  dateTransfert != null 
                    ? DateFormat('dd/MM/yyyy à HH:mm').format(dateTransfert.toDate())
                    : 'N/A'
                ),
                _buildInfoRow('Magasin source', transfert['magasinSourceNom'] ?? 'N/A'),
                _buildInfoRow('Magasin destination', transfert['magasinDestinationNom'] ?? 'N/A'),
                if (transfert['utilisateurNom'] != null)
                  _buildInfoRow('Créé par', transfert['utilisateurNom']),
                if (transfert['validePar'] != null)
                  _buildInfoRow('Validé par', transfert['nomValidateur'] ?? transfert['validePar']),
                if (transfert['dateValidation'] != null)
                  _buildInfoRow('Date validation', 
                    DateFormat('dd/MM/yyyy à HH:mm').format(
                      (transfert['dateValidation'] as Timestamp).toDate()
                    )
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Résumé des quantités
          _buildSection(
            title: 'Résumé',
            icon: Icons.summarize_outlined,
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    label: 'Produits',
                    value: '${produits.length}',
                    icon: Icons.inventory_2_outlined,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    label: 'Montant total',
                    value: '${totalTransfert.toStringAsFixed(0)} CFA',
                    icon: Icons.account_balance_wallet,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Liste des produits
          _buildSection(
            title: 'Produits (${produits.length})',
            icon: Icons.list_alt,
            child: Column(
              children: produits.asMap().entries.map((entry) {
                final index = entry.key;
                final produit = entry.value;
                return _buildProduitCard(produit, index);
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),

          // Commentaires et notes
          if (transfert['commentaireValidation'] != null || 
              transfert['motifAnnulation'] != null ||
              transfert['commentaireEmetteur'] != null)
            _buildSection(
              title: 'Commentaires',
              icon: Icons.comment_outlined,
              child: Column(
                children: [
                  if (transfert['commentaireEmetteur'] != null)
                    _buildCommentCard(
                      'Message de l\'émetteur',
                      transfert['commentaireEmetteur'],
                      Colors.blue,
                      Icons.send,
                    ),
                  if (transfert['commentaireValidation'] != null)
                    _buildCommentCard(
                      'Commentaire de validation',
                      transfert['commentaireValidation'],
                      Colors.green,
                      Icons.check_circle,
                    ),
                  if (transfert['motifAnnulation'] != null)
                    _buildCommentCard(
                      'Motif d\'annulation',
                      transfert['motifAnnulation'],
                      Colors.red,
                      Icons.cancel,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: Colors.grey.shade600,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 20,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProduitCard(Map<String, dynamic> produit, int index) {
    final quantite = (produit['quantite'] ?? 0).toDouble();
    final prixAchat = (produit['prixAchat'] ?? 0).toDouble();
    final prixVente = (produit['prixVente'] ?? 0).toDouble();
    final totalAchat = (produit['totalAchat'] ?? 0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  produit['produitNom'] ?? 'Produit ${index + 1}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildProduitInfo('Quantité', '${quantite.toStringAsFixed(0)} ${produit['unite'] ?? ''}'),
              ),
              Expanded(
                child: _buildProduitInfo('Prix achat', '${prixAchat.toStringAsFixed(0)} CFA'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _buildProduitInfo('Prix vente', '${prixVente.toStringAsFixed(0)} CFA'),
              ),
              Expanded(
                child: _buildProduitInfo('Total', '${totalAchat.toStringAsFixed(0)} CFA'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProduitInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildCommentCard(String title, String comment, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 6),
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
          const SizedBox(height: 6),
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
}
