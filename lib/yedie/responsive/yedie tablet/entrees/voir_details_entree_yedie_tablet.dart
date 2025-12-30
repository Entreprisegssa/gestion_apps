import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_ajustement_yedie.dart' as AjustementClasses;
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:intl/intl.dart';

class VoirDetailsEntreeYedieTablet extends StatefulWidget {
  final EntreeStockYedie entree;
  const VoirDetailsEntreeYedieTablet({super.key, required this.entree});

  @override
  State<VoirDetailsEntreeYedieTablet> createState() =>
      _VoirDetailsEntreeYedieTabletState();
}

class _VoirDetailsEntreeYedieTabletState
    extends State<VoirDetailsEntreeYedieTablet> with TickerProviderStateMixin {
  // ===== ANIMATIONS =====
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // ===== VARIABLES D'ÉTAT =====
  List<AjustementClasses.AjustementStockYedie> _ajustementsLies = [];
  bool _isLoadingAjustements = false;

  // ===== DONNÉES CALCULÉES =====
  late Map<String, dynamic> _statistiques;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _calculerStatistiques();
    _chargerAjustementsLies();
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

  // ===== HEADER COMPACT STYLE TABLET =====
  Widget _buildCompactHeader() {
    return Container(
      height: 100,
      width: double.infinity,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              // Bouton retour
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new,
                      color: Colors.white, size: 18),
                ),
              ),

              const SizedBox(width: 16),

              // Infos principales
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Entrée en stock',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.entree.nomEntreprise,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Badges d'information
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      _buildHeaderBadge(
                        icon: Icons.qr_code_2,
                        text: widget.entree.codeEntree,
                      ),
                      const SizedBox(width: 8),
                      _buildHeaderBadge(
                        icon: Icons.calendar_today,
                        text: _formatDateCourt(widget.entree.dateEntree.toDate()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _buildHeaderBadge(
                    icon: _ajustementsLies.isNotEmpty
                        ? Icons.tune
                        : Icons.check_circle,
                    text: _ajustementsLies.isNotEmpty ? 'Modifié' : 'Intact',
                    color: _ajustementsLies.isNotEmpty
                        ? Colors.orange
                        : Colors.green,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBadge({
    required IconData icon,
    required String text,
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (color ?? Colors.white).withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (color ?? Colors.white).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color ?? Colors.white, size: 14),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color ?? Colors.white,
            ),
          ),
        ],
      ),
    );
  }// ===== CHARGEMENT DES AJUSTEMENTS LIÉS =====
  Future<void> _chargerAjustementsLies() async {
    setState(() {
      _isLoadingAjustements = true;
    });

    try {
      List<AjustementClasses.AjustementStockYedie> ajustements = [];

      // Rechercher les ajustements liés à cette entrée
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .doc(widget.entree.idEntreprise)
          .collection('ajustements')
          .where('idBonEntree', isEqualTo: widget.entree.idEntree)
          .orderBy('dateAjustement', descending: true)
          .get();

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        ajustements.add(AjustementClasses.AjustementStockYedie.fromMap({
          'idAjustement': doc.id,
          ...data,
        }));
      }

      // Rechercher aussi les ajustements manuels sur les produits de cette entrée
      for (var produit in widget.entree.produits) {
        final idProduit = produit['idProduit'] as String;

        final QuerySnapshot manualSnapshot = await FirebaseFirestore.instance
            .collection('entreprises_yedie')
            .doc(widget.entree.idEntreprise)
            .collection('ajustements')
            .where('originAjustement', isEqualTo: 'manuel')
            .where('dateAjustement', isGreaterThan: widget.entree.dateEntree)
            .orderBy('dateAjustement', descending: true)
            .get();

        for (var doc in manualSnapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final ajustement = AjustementClasses.AjustementStockYedie.fromMap({
            'idAjustement': doc.id,
            ...data,
          });

          final produitsConcernes = ajustement.produitsAjustes
              .where((p) => p['idProduit'] == idProduit)
              .toList();

          if (produitsConcernes.isNotEmpty &&
              !ajustements
                  .any((a) => a.idAjustement == ajustement.idAjustement)) {
            ajustements.add(ajustement);
          }
        }
      }

      setState(() {
        _ajustementsLies = ajustements;
      });

      _calculerStatistiques();
    } catch (e) {
      print('Erreur lors du chargement des ajustements: $e');
    } finally {
      setState(() {
        _isLoadingAjustements = false;
      });
    }
  }

  // ===== CALCUL DES STATISTIQUES =====
  void _calculerStatistiques() {
    Set<String> produitsAvecAjustements = {};
    int totalAjouts = 0;
    int totalRetraits = 0;
    int nombreAjustementsTotal = 0;

    for (var ajustement in _ajustementsLies) {
      for (var produitAjuste in ajustement.produitsAjustes) {
        final produitDansEntree = widget.entree.produits
            .any((p) => p['idProduit'] == produitAjuste['idProduit']);

        if (produitDansEntree) {
          produitsAvecAjustements.add(produitAjuste['idProduit']);
          nombreAjustementsTotal++;

          final quantiteAjustee = produitAjuste['quantiteAjustee'] as num;
          final typeAjustement = produitAjuste['typeAjustement'] as String;

          if (typeAjustement == 'ajout') {
            totalAjouts += quantiteAjustee.toInt();
          } else {
            totalRetraits += quantiteAjustee.toInt();
          }
        }
      }
    }

    _statistiques = {
      'totalProduits': widget.entree.nombreProduits,
      'totalQuantite': widget.entree.quantiteTotale,
      'nombreAjustements': nombreAjustementsTotal,
      'nombreAjustementsConsolides': _ajustementsLies.length,
      'produitsAjustes': produitsAvecAjustements.length,
      'pourcentageAjuste': widget.entree.nombreProduits > 0
          ? (produitsAvecAjustements.length /
                  widget.entree.nombreProduits *
                  100)
              .round()
          : 0,
      'totalAjouts': totalAjouts,
      'totalRetraits': totalRetraits,
      'bilanNet': totalAjouts - totalRetraits,
    };
  }

  // ===== PANNEAU D'INFORMATIONS COMPACT =====
  Widget _buildInfoPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre avec icône
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.info_outline, color: Colors.blue, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Informations générales',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Grille d'informations compacte
          _buildCompactInfoGrid([
            {
              'icon': Icons.business,
              'label': 'Entreprise',
              'value': widget.entree.nomEntreprise
            },
            {
              'icon': Icons.qr_code_2,
              'label': 'Code d\'entrée',
              'value': widget.entree.codeEntree
            },
            {
              'icon': Icons.category,
              'label': 'Type',
              'value': widget.entree.typeEntree.toUpperCase()
            },
            {
              'icon': Icons.person,
              'label': 'Saisi par',
              'value': widget.entree.saisiePar ?? 'Non spécifié'
            },
            if (widget.entree.numeroFacture != null)
              {
                'icon': Icons.receipt,
                'label': 'N° Facture',
                'value': widget.entree.numeroFacture!
              },
            if (widget.entree.fournisseur != null)
              {
                'icon': Icons.store,
                'label': 'Fournisseur',
                'value': widget.entree.fournisseur!
              },
          ]),

          // Timeline des dates
          const SizedBox(height: 16),
          _buildDateTimeline(),

          // Commentaires si présents
          if (widget.entree.commentaire != null &&
              widget.entree.commentaire!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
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
                      Icon(Icons.comment_outlined,
                          color: Colors.purple, size: 16),
                      const SizedBox(width: 6),
                      const Text(
                        'Commentaire',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.entree.commentaire!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                      height: 1.4,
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

  Widget _buildCompactInfoGrid(List<Map<String, dynamic>> items) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: items
          .map((item) => _buildCompactInfoChip(
                icon: item['icon'],
                label: item['label'],
                value: item['value'],
              ))
          .toList(),
    );
  }

  Widget _buildCompactInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 250),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.orange, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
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

  Widget _buildDateTimeline() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTimelineItem(
              icon: Icons.input,
              title: 'Entrée',
              subtitle: _formatDateCourt(widget.entree.dateEntree.toDate()),
              color: Colors.green,
            ),
          ),
          Container(width: 2, height: 25, color: Colors.grey.shade300),
          Expanded(
            child: _buildTimelineItem(
              icon: Icons.save,
              title: 'Enregistré',
              subtitle: _formatDateCourt(widget.entree.dateCreation.toDate()),
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 10,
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
  }// ===== PANNEAU STATISTIQUES GLOBAL =====
  Widget _buildStatsPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.analytics_outlined,
                    color: Colors.indigo, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Vue d\'ensemble',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Grille de statistiques 2x2
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.inventory_2,
                  value: '${_statistiques['totalProduits']}',
                  label: 'Produits',
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.add_box,
                  value:
                      '${_statistiques['totalQuantite'].toStringAsFixed(0)}',
                  label: 'Unités',
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.tune,
                  value: '${_statistiques['pourcentageAjuste']}%',
                  label: 'Modifiés',
                  color: _statistiques['pourcentageAjuste'] > 0
                      ? Colors.orange
                      : Colors.grey,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.calendar_today,
                  value:
                      _formatDateCourt(widget.entree.dateEntree.toDate()),
                  label: 'Entrée',
                  color: Colors.purple,
                ),
              ),
            ],
          ),

          // Indicateur de statut global
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _ajustementsLies.isNotEmpty
                  ? Colors.orange.withOpacity(0.1)
                  : Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _ajustementsLies.isNotEmpty
                    ? Colors.orange.withOpacity(0.3)
                    : Colors.green.withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _ajustementsLies.isNotEmpty ? Icons.tune : Icons.check_circle,
                  color: _ajustementsLies.isNotEmpty
                      ? Colors.orange
                      : Colors.green,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _ajustementsLies.isNotEmpty
                        ? 'Stocks modifiés (${_statistiques['nombreAjustementsConsolides']} ajustements détectés)'
                        : 'Stocks intacts - Aucune modification',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _ajustementsLies.isNotEmpty
                          ? Colors.orange
                          : Colors.green,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ===== PANNEAU PRODUITS COMPACT =====
  Widget _buildProduitsPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre avec statistiques
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.inventory_2_outlined,
                    color: AppColors.orange, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Produits en stock',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.numbers, color: AppColors.orange, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.entree.nombreProduits}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Liste des produits
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: widget.entree.produits.length,
              itemBuilder: (context, index) {
                final produit = widget.entree.produits[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: _buildCompactProduitCard(produit, index),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactProduitCard(Map<String, dynamic> produit, int index) {
    final hasAjustements = _ajustementsLies.any((adj) =>
        adj.produitsAjustes.any((p) => p['idProduit'] == produit['idProduit']));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasAjustements
            ? Colors.orange.withOpacity(0.05)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasAjustements
              ? Colors.orange.withOpacity(0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          // Numéro + Image
          Stack(
            children: [Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: produit['imageUrl'] != null &&
                        produit['imageUrl'].isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          produit['imageUrl'],
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(Icons.inventory_2_outlined,
                                color: AppColors.orange, size: 16);
                          },
                        ),
                      )
                    : Icon(Icons.inventory_2_outlined,
                        color: AppColors.orange, size: 16),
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
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(width: 12),

          // Informations produit
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        produit['nomProduit'] ?? 'Produit sans nom',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasAjustements)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Ajusté',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                if (produit['marque'] != null && produit['marque'].isNotEmpty)
                  Text(
                    produit['marque'],
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildCompactQuantityBadge(
                      '+${produit['quantite'].toStringAsFixed(0)} ${produit['unite']}',
                      Colors.green,
                      Icons.add,
                    ),
                    const SizedBox(width: 8),
                    _buildCompactQuantityBadge(
                      '${produit['quantiteAvant']} → ${produit['quantiteApres']}',
                      Colors.blue,
                      Icons.trending_flat,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactQuantityBadge(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 10),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ===== PANNEAU AJUSTEMENTS COMPACT =====
  Widget _buildAjustementsPanel() {
    if (_isLoadingAjustements) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
              ),
              const SizedBox(height: 12),
              const Text('Chargement des ajustements...'),
            ],
          ),
        ),
      );
    }

    if (_ajustementsLies.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  size: 32,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Ajustements détectés',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Aucun ajustement détecté sur cette entrée',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre avec résumé
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.tune, color: Colors.orange, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Ajustements détectés',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning, color: Colors.red, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      '${_statistiques['nombreAjustementsConsolides']}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Résumé des modifications
          _buildAjustementsSummary(),

          const SizedBox(height: 12),

          // Liste des ajustements
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 250),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _ajustementsLies.length,
              itemBuilder: (context, index) {
                final ajustement = _ajustementsLies[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: _buildCompactAjustementCard(ajustement),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAjustementsSummary() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.purple.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.purple.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSummaryItem(
              icon: Icons.add_circle,
              value: '${_statistiques['totalAjouts']}',
              label: 'Ajouts',
              color: Colors.green,
            ),
          ),
          Container(width: 1, height: 30, color: Colors.grey.shade300),
          Expanded(
            child: _buildSummaryItem(
              icon: Icons.remove_circle,
              value: '${_statistiques['totalRetraits']}',
              label: 'Retraits',
              color: Colors.red,
            ),
          ),
          Container(width: 1, height: 30, color: Colors.grey.shade300),
          Expanded(
            child: _buildSummaryItem(
              icon: Icons.balance,
              value:
                  '${_statistiques['bilanNet'] >= 0 ? '+' : ''}${_statistiques['bilanNet']}',
              label: 'Bilan',
              color: _statistiques['bilanNet'] >= 0 ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(height: 4),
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
            fontSize: 9,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactAjustementCard(
      AjustementClasses.AjustementStockYedie ajustement) {
    final isFromEntree = ajustement.idBonEntree == widget.entree.idEntree;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (isFromEntree ? Colors.blue : Colors.orange).withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: (isFromEntree ? Colors.blue : Colors.orange).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color:
                  (isFromEntree ? Colors.blue : Colors.orange).withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              isFromEntree ? Icons.receipt_long : Icons.tune,
              color: isFromEntree ? Colors.blue : Colors.orange,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      ajustement.codeAjustement,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: isFromEntree ? Colors.blue : Colors.orange,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isFromEntree ? 'Entrée' : 'Manuel',
                        style: const TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  _formatDateCourt(ajustement.dateAjustement.toDate()),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${ajustement.nombreProduitsAjustes} produits',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== LAYOUT PRINCIPAL EN FORMAT TABLET VERTICAL =====
  Widget _buildTabletLayout() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          // Bloc 1: Informations générales
          _buildInfoPanel(),
          
          const SizedBox(height: 20),
          
          // Bloc 2: Vue d'ensemble (Statistiques)
          _buildStatsPanel(),
          
          const SizedBox(height: 20),
          
          // Bloc 3: Produits en stock
          _buildProduitsPanel(),
          
          const SizedBox(height: 20),
          
          // Bloc 4: Ajustements détectés
          _buildAjustementsPanel(),
          
          // Espacement final
          const SizedBox(height: 20),
        ],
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
              _buildCompactHeader(),
              Expanded(
                child: _buildTabletLayout(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===== EXTENSION POUR NAVIGATION =====
extension VoirDetailsEntreeYedieNavigation on VoirDetailsEntreeYedieTablet {
  static Future<void> navigateTo(
      BuildContext context, EntreeStockYedie entree) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            VoirDetailsEntreeYedieTablet(entree: entree),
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