import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/liste%20sorties%20yedie%20ordi/imprimer_sorties.dart';
import 'package:intl/intl.dart';

class VoirSortiesPhone extends StatefulWidget {
  final SortieStockYedie sortie;
  
  const VoirSortiesPhone({
    super.key,
    required this.sortie,
  });

  @override
  State<VoirSortiesPhone> createState() => _VoirSortiesPhoneState();
}

class _VoirSortiesPhoneState extends State<VoirSortiesPhone>
    with TickerProviderStateMixin {
  
  // ===== ANIMATIONS =====
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // ===== DONNÉES CALCULÉES =====
  late Map<String, dynamic> _statistiques;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _calculerStatistiques();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  // ===== FORMATAGE DES DONNÉES =====
  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy à HH:mm').format(date);
  }

  String _formatDateCourt(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  // ===== CALCUL DES STATISTIQUES =====
  void _calculerStatistiques() {
    _statistiques = {
      'totalProduits': widget.sortie.nombreProduits,
      'totalQuantite': widget.sortie.quantiteTotale,
      'montantTotal': widget.sortie.montantTotal ?? 0,
      'typeSortie': widget.sortie.typeSortie,
      'hasCommentaire': widget.sortie.commentaire?.isNotEmpty ?? false,
    };
  }

  // ===== HEADER MOBILE =====
  Widget _buildMobileHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.orange,
            AppColors.orange.withOpacity(0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ligne du haut : bouton retour + bouton imprimer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white, size: 18),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      onPressed: () => _imprimerSortie(context),
                      icon: const Icon(Icons.print,
                          color: Colors.white, size: 18),
                      tooltip: 'Imprimer',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Titre principal
              Text(
                'Sortie de stock',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.sortie.nomEntreprise,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 12),

              // Badges d'information
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildMobileHeaderBadge(
                    icon: Icons.qr_code_2,
                    text: widget.sortie.codeSortie,
                  ),
                  _buildMobileHeaderBadge(
                    icon: Icons.calendar_today,
                    text: _formatDateCourt(widget.sortie.dateSortie.toDate()),
                  ),
                  _buildMobileHeaderBadge(
                    icon: Icons.inventory_2,
                    text: '${widget.sortie.nombreProduits} produits',
                  ),
                  _buildMobileHeaderBadge(
                    icon: Icons.category,
                    text: widget.sortie.typeSortie.toUpperCase(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileHeaderBadge({
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ===== PANNEAU STATISTIQUES MOBILE =====
  Widget _buildMobileStatsPanel() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.analytics_outlined,
                    color: Colors.indigo, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Résumé',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Grille 2x2 pour mobile
          Row(
            children: [
              Expanded(
                child: _buildMobileStatCard(
                  icon: Icons.inventory_2,
                  value: '${_statistiques['totalProduits']}',
                  label: 'Produits',
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMobileStatCard(
                  icon: Icons.straighten,
                  value: NumberFormat("#,##0", "fr_FR").format(_statistiques['totalQuantite']),
                  label: 'Unités',
                  color: Colors.green,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: _buildMobileStatCard(
                  icon: Icons.account_balance_wallet,
                  value: _statistiques['montantTotal'] > 0 
                      ? '${NumberFormat("#,##0", "fr_FR").format(_statistiques['montantTotal'])} CFA'
                      : 'N/A',
                  label: 'Montant',
                  color: _statistiques['montantTotal'] > 0 
                      ? AppColors.orange 
                      : Colors.grey,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMobileStatCard(
                  icon: Icons.calendar_today,
                  value: _formatDateCourt(widget.sortie.dateSortie.toDate()),
                  label: 'Date',
                  color: Colors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  // ===== PANNEAU INFORMATIONS MOBILE =====
  Widget _buildMobileInfoPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.info_outline,
                    color: Colors.blue, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Informations',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Liste verticale d'informations
          _buildMobileInfoRow(
              Icons.business, 'Entreprise', widget.sortie.nomEntreprise),
          _buildMobileInfoRow(
              Icons.qr_code_2, 'Code', widget.sortie.codeSortie),
          _buildMobileInfoRow(
              Icons.category, 'Type', widget.sortie.typeSortie.toUpperCase()),
          _buildMobileInfoRow(Icons.person, 'Saisi par',
              widget.sortie.saisiePar ?? 'Non spécifié'),

          if (widget.sortie.destinataire != null)
            _buildMobileInfoRow(
                Icons.person_outline, 'Destinataire', widget.sortie.destinataire!),

          if (widget.sortie.numeroCommande != null)
            _buildMobileInfoRow(
                Icons.receipt_long, 'N° Commande', widget.sortie.numeroCommande!),

          // Timeline dates
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildMobileTimelineItem(
                    Icons.output,
                    'Sortie',
                    _formatDateCourt(widget.sortie.dateSortie.toDate()),
                    Colors.red,
                  ),
                ),
                Container(width: 1, height: 20, color: Colors.grey.shade300),
                Expanded(
                  child: _buildMobileTimelineItem(
                    Icons.save,
                    'Enregistré',
                    _formatDateCourt(widget.sortie.dateCreation.toDate()),
                    Colors.blue,
                  ),
                ),
              ],
            ),
          ),

          // Commentaire
          if (widget.sortie.commentaire != null &&
              widget.sortie.commentaire!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.purple.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.comment_outlined,
                          color: Colors.purple, size: 14),
                      const SizedBox(width: 4),
                      const Text(
                        'Commentaire',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.sortie.commentaire!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                      height: 1.3,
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

  Widget _buildMobileInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.orange, size: 14),
          const SizedBox(width: 8),
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileTimelineItem(
      IconData icon, String title, String subtitle, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 12),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 8,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  // ===== PANNEAU PRODUITS MOBILE =====
  Widget _buildMobileProduitsPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(Icons.inventory_2_outlined,
                    color: AppColors.orange, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Produits sortis',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.orange.withOpacity(0.3)),
                ),
                child: Text(
                  '${widget.sortie.nombreProduits}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Liste des produits
          ...widget.sortie.produits.asMap().entries.map((entry) {
            final index = entry.key;
            final produit = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              child: _buildMobileProduitCard(produit, index),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildMobileProduitCard(Map<String, dynamic> produit, int index) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Numéro + nom
              Stack(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(Icons.inventory_2_outlined,
                        color: AppColors.orange, size: 14),
                  ),
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          fontSize: 7,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 10),

              // Nom produit
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produit['nomProduit'] ?? 'Produit sans nom',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (produit['marque'] != null &&
                        produit['marque'].isNotEmpty)
                      Text(
                        produit['marque'],
                        style: TextStyle(
                          fontSize: 9,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Quantités et stocks
          Row(
            children: [
              _buildMobileQuantityBadge(
                'Sortie: ${NumberFormat("#,##0", "fr_FR").format(produit['quantite'] ?? 0)} ${produit['unite'] ?? ''}',
                Colors.red,
                Icons.remove_circle,
              ),
            ],
          ),

          const SizedBox(height: 4),

          Row(
            children: [
              _buildMobileQuantityBadge(
                'Avant: ${NumberFormat("#,##0", "fr_FR").format(produit['quantiteAvant'] ?? 0)}',
                Colors.blue,
                Icons.trending_down,
              ),
              const SizedBox(width: 6),
              _buildMobileQuantityBadge(
                'Après: ${NumberFormat("#,##0", "fr_FR").format(produit['quantiteApres'] ?? 0)}',
                Colors.green,
                Icons.inventory,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileQuantityBadge(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 9),
          const SizedBox(width: 2),
          Text(
            text,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ===== LAYOUT PRINCIPAL MOBILE =====
  Widget _buildMobileLayout() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Bloc 1: Statistiques résumées
          _buildMobileStatsPanel(),

          const SizedBox(height: 16),

          // Bloc 2: Informations détaillées
          _buildMobileInfoPanel(),

          const SizedBox(height: 16),

          // Bloc 3: Liste des produits
          _buildMobileProduitsPanel(),

          // Espacement final pour navigation
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ===== BOTTOM SHEET POUR PLUS DE DÉTAILS =====
  void _showDetailsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.3,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle pour drag
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Titre
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Colors.blue, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Détails complets',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),

              // Contenu scrollable
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    // Informations techniques
                    _buildDetailSection(
                      'Données techniques',
                      [
                        'Code sortie: ${widget.sortie.codeSortie}',
                        'Type de sortie: ${widget.sortie.typeSortie}',
                        'Date de sortie: ${_formatDate(widget.sortie.dateSortie.toDate())}',
                        'Date de création: ${_formatDate(widget.sortie.dateCreation.toDate())}',
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Statistiques détaillées
                    _buildDetailSection(
                      'Statistiques détaillées',
                      [
                        'Nombre de produits: ${widget.sortie.nombreProduits}',
                        'Quantité totale sortie: ${NumberFormat("#,##0", "fr_FR").format(widget.sortie.quantiteTotale)} unités',
                        if (widget.sortie.montantTotal != null && widget.sortie.montantTotal! > 0)
                          'Montant total: ${NumberFormat("#,##0", "fr_FR").format(widget.sortie.montantTotal!)} CFA',
                        'Entreprise: ${widget.sortie.nomEntreprise}',
                        'Saisi par: ${widget.sortie.saisiePar ?? 'Non spécifié'}',
                      ],
                    ),

                    const SizedBox(height: 100), // Espace pour navigation
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, List<String> items) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          ...items
              .map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.orange,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black87,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ))
              .toList(),
        ],
      ),
    );
  }

  // ===== FLOATING ACTION BUTTON =====
  Widget _buildFloatingActionButton() {
    return FloatingActionButton.extended(
      onPressed: _showDetailsBottomSheet,
      backgroundColor: AppColors.orange,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.info_outline, size: 18),
      label: const Text(
        'Plus de détails',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ===== MÉTHODE POUR IMPRIMER LA SORTIE =====
  void _imprimerSortie(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImprimerPdfSortiesYedie(
          sortie: widget.sortie,
          title: 'Impression de la sortie ${widget.sortie.codeSortie}',
          logoPath: 'assets/images/ilhami.png',
        ),
      ),
    );
  }

  // ===== BUILD PRINCIPAL =====
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildMobileHeader(),
              Expanded(
                child: _buildMobileLayout(),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFloatingActionButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

// ===== EXTENSION POUR NAVIGATION =====
extension VoirSortiesPhoneNavigation on VoirSortiesPhone {
  static Future<void> navigateTo(
      BuildContext context, SortieStockYedie sortie) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            VoirSortiesPhone(sortie: sortie),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }
}