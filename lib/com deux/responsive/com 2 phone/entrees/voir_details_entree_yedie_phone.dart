import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_ajustement_com2.dart' as AjustementClasses;
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';



class VoirDetailsEntreecom2Phone extends StatefulWidget {
  final EntreeStockcom2 entree;
  const VoirDetailsEntreecom2Phone({super.key, required this.entree});

  @override
  State<VoirDetailsEntreecom2Phone> createState() =>
      _VoirDetailsEntreecom2PhoneState();
}

class _VoirDetailsEntreecom2PhoneState
    extends State<VoirDetailsEntreecom2Phone> with TickerProviderStateMixin {
  // ===== ANIMATIONS =====
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // ===== VARIABLES D'ÉTAT =====
  List<AjustementClasses.AjustementStockcom2> _ajustementsLies = [];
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
              // Ligne du haut : bouton retour + statut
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: (_ajustementsLies.isNotEmpty
                              ? Colors.orange
                              : Colors.green)
                          .withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (_ajustementsLies.isNotEmpty
                                ? Colors.orange
                                : Colors.green)
                            .withOpacity(0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _ajustementsLies.isNotEmpty
                              ? Icons.tune
                              : Icons.check_circle,
                          color: _ajustementsLies.isNotEmpty
                              ? Colors.orange
                              : Colors.green,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _ajustementsLies.isNotEmpty ? 'Modifié' : 'Intact',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _ajustementsLies.isNotEmpty
                                ? Colors.orange
                                : Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Titre principal
              Text(
                'Entrée en stock',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.entree.nomMagasin, // CHANGÉ: affiche le nom du magasin au lieu de l'entreprise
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
                    text: widget.entree.codeEntree,
                  ),
                  _buildMobileHeaderBadge(
                    icon: Icons.calendar_today,
                    text: _formatDateCourt(widget.entree.dateEntree.toDate()),
                  ),
                  _buildMobileHeaderBadge(
                    icon: Icons.inventory_2,
                    text: '${widget.entree.nombreProduits} produits',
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

  // ===== CHARGEMENT DES AJUSTEMENTS LIÉS =====
  Future<void> _chargerAjustementsLies() async {
    setState(() {
      _isLoadingAjustements = true;
    });

    try {
      List<AjustementClasses.AjustementStockcom2> ajustements = [];

      // Rechercher les ajustements liés à cette entrée dans le magasin
      final QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.entree.idMagasin) // CHANGÉ: utilise l'ID du magasin
          .collection('ajustements')
          .where('idBonEntree', isEqualTo: widget.entree.idEntree)
          .orderBy('dateAjustement', descending: true)
          .get();

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        ajustements.add(AjustementClasses.AjustementStockcom2.fromMap({
          'idAjustement': doc.id,
          ...data,
        }));
      }

      // Rechercher aussi les ajustements manuels sur les produits de cette entrée
      for (var produit in widget.entree.produits) {
        final idProduit = produit['idProduit'] as String;

        final QuerySnapshot manualSnapshot = await FirebaseFirestore.instance
            .collection('magasins')
            .doc(widget.entree.idMagasin) // CHANGÉ: utilise l'ID du magasin
            .collection('ajustements')
            .where('originAjustement', isEqualTo: 'manuel')
            .where('dateAjustement', isGreaterThan: widget.entree.dateEntree)
            .orderBy('dateAjustement', descending: true)
            .get();

        for (var doc in manualSnapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final ajustement = AjustementClasses.AjustementStockcom2.fromMap({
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
                  icon: Icons.add_box,
                  value: '${_statistiques['totalQuantite'].toStringAsFixed(0)}',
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
                  icon: Icons.tune,
                  value: '${_statistiques['pourcentageAjuste']}%',
                  label: 'Modifiés',
                  color: _statistiques['pourcentageAjuste'] > 0
                      ? Colors.orange
                      : Colors.grey,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMobileStatCard(
                  icon: Icons.calendar_today,
                  value: _formatDateCourt(widget.entree.dateEntree.toDate()),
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
              Icons.store, 'Magasin', widget.entree.nomMagasin), // CHANGÉ: affiche le magasin
          _buildMobileInfoRow(
              Icons.qr_code_2, 'Code', widget.entree.codeEntree),
          _buildMobileInfoRow(
              Icons.category, 'Type', widget.entree.typeEntree.toUpperCase()),
          _buildMobileInfoRow(Icons.person, 'Saisi par',
              widget.entree.saisiePar ?? 'Non spécifié'),

          if (widget.entree.numeroFacture != null)
            _buildMobileInfoRow(
                Icons.receipt, 'N° Facture', widget.entree.numeroFacture!),

          if (widget.entree.fournisseur != null)
            _buildMobileInfoRow(
                Icons.local_shipping, 'Fournisseur', widget.entree.fournisseur!), // CHANGÉ: icône fournisseur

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
                    Icons.input,
                    'Entrée',
                    _formatDateCourt(widget.entree.dateEntree.toDate()),
                    Colors.green,
                  ),
                ),
                Container(width: 1, height: 20, color: Colors.grey.shade300),
                Expanded(
                  child: _buildMobileTimelineItem(
                    Icons.save,
                    'Enregistré',
                    _formatDateCourt(widget.entree.dateCreation.toDate()),
                    Colors.blue,
                  ),
                ),
              ],
            ),
          ),

          // Commentaires
          if (widget.entree.commentaire != null &&
              widget.entree.commentaire!.isNotEmpty) ...[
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
                    widget.entree.commentaire!,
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
                'Produits',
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
                  '${widget.entree.nombreProduits}',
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
          ...widget.entree.produits.asMap().entries.map((entry) {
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
    final hasAjustements = _ajustementsLies.any((adj) =>
        adj.produitsAjustes.any((p) => p['idProduit'] == produit['idProduit']));

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: hasAjustements
            ? Colors.orange.withOpacity(0.05)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasAjustements
              ? Colors.orange.withOpacity(0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Image + numéro
              Stack(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: produit['imageUrl'] != null &&
                            produit['imageUrl'].isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.network(
                              produit['imageUrl'],
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(Icons.inventory_2_outlined,
                                    color: AppColors.orange, size: 14);
                              },
                            ),
                          )
                        : Icon(Icons.inventory_2_outlined,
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

              // Nom + badge ajusté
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
                              fontSize: 12,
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
                                horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Ajusté',
                              style: TextStyle(
                                fontSize: 7,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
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

          // Quantités
          Row(
            children: [
              _buildMobileQuantityBadge(
                '+${produit['quantite'].toStringAsFixed(0)} ${produit['unite']}',
                Colors.green,
                Icons.add,
              ),
              const SizedBox(width: 6),
              _buildMobileQuantityBadge(
                '${produit['quantiteAvant']} → ${produit['quantiteApres']}',
                Colors.blue,
                Icons.trending_flat,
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

  // ===== PANNEAU AJUSTEMENTS MOBILE =====
  Widget _buildMobileAjustementsPanel() {
    if (_isLoadingAjustements) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(30),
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
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
              ),
              const SizedBox(height: 8),
              const Text(
                'Chargement...',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    if (_ajustementsLies.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(20),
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
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  size: 24,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ajustements',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Aucun ajustement détecté',
                style: TextStyle(
                  fontSize: 11,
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
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.tune, color: Colors.orange, size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Ajustements',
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
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Text(
                  '${_statistiques['nombreAjustementsConsolides']}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Résumé compact
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.purple.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildMobileSummaryItem(
                    icon: Icons.add_circle,
                    value: '${_statistiques['totalAjouts']}',
                    label: 'Ajouts',
                    color: Colors.green,
                  ),
                ),
                Container(width: 1, height: 25, color: Colors.grey.shade300),
                Expanded(
                  child: _buildMobileSummaryItem(
                    icon: Icons.remove_circle,
                    value: '${_statistiques['totalRetraits']}',
                    label: 'Retraits',
                    color: Colors.red,
                  ),
                ),
                Container(width: 1, height: 25, color: Colors.grey.shade300),
                Expanded(
                  child: _buildMobileSummaryItem(
                    icon: Icons.balance,
                    value:
                        '${_statistiques['bilanNet'] >= 0 ? '+' : ''}${_statistiques['bilanNet']}',
                    label: 'Bilan',
                    color: _statistiques['bilanNet'] >= 0
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Liste des ajustements
          ..._ajustementsLies
              .map((ajustement) => Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: _buildMobileAjustementCard(ajustement),
                  ))
              .toList(),
        ],
      ),
    );
  }

  Widget _buildMobileSummaryItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 8,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileAjustementCard(
      AjustementClasses.AjustementStockcom2 ajustement) {
    final isFromEntree = ajustement.idBonEntree == widget.entree.idEntree;

    return Container(
      padding: const EdgeInsets.all(10),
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
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color:
                  (isFromEntree ? Colors.blue : Colors.orange).withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              isFromEntree ? Icons.receipt_long : Icons.tune,
              color: isFromEntree ? Colors.blue : Colors.orange,
              size: 12,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      ajustement.codeAjustement,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 3, vertical: 1),
                      decoration: BoxDecoration(
                        color: isFromEntree ? Colors.blue : Colors.orange,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isFromEntree ? 'Entrée' : 'Manuel',
                        style: const TextStyle(
                          fontSize: 7,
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
                    fontSize: 9,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${ajustement.nombreProduitsAjustes}',
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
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

          const SizedBox(height: 16),

          // Bloc 4: Ajustements (si présents)
          _buildMobileAjustementsPanel(),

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
                        'ID Entrée: ${widget.entree.idEntree}',
                        'ID Magasin: ${widget.entree.idMagasin}', // CHANGÉ: affiche l'ID du magasin
                        'Date de création: ${_formatDate(widget.entree.dateCreation.toDate())}',
                        'Date d\'entrée: ${_formatDate(widget.entree.dateEntree.toDate())}',
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Statistiques détaillées
                    _buildDetailSection(
                      'Statistiques avancées',
                      [
                        'Nombre total de produits: ${_statistiques['totalProduits']}',
                        'Quantité totale ajoutée: ${_statistiques['totalQuantite'].toStringAsFixed(0)}',
                        'Produits modifiés: ${_statistiques['produitsAjustes']}/${_statistiques['totalProduits']}',
                        'Pourcentage modifié: ${_statistiques['pourcentageAjuste']}%',
                        if (_ajustementsLies.isNotEmpty) ...[
                          'Total ajouts: +${_statistiques['totalAjouts']}',
                          'Total retraits: -${_statistiques['totalRetraits']}',
                          'Bilan net: ${_statistiques['bilanNet'] >= 0 ? '+' : ''}${_statistiques['bilanNet']}',
                        ],
                      ],
                    ),

                    if (_ajustementsLies.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _buildDetailSection(
                        'Historique des ajustements',
                        _ajustementsLies
                            .map((adj) =>
                                '${adj.codeAjustement} - ${_formatDate(adj.dateAjustement.toDate())} (${adj.nombreProduitsAjustes} produits)')
                            .toList(),
                      ),
                    ],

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
extension VoirDetailsEntreecom2PhoneNavigation on VoirDetailsEntreecom2Phone {
  static Future<void> navigateTo(
      BuildContext context, EntreeStockcom2 entree) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            VoirDetailsEntreecom2Phone(entree: entree),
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