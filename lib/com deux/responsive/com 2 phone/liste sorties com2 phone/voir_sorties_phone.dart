import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_sorties.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/liste%20sorties%20com2%20ordi/imprimer_sorties.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class VoirSortiesPhoneCom2 extends StatefulWidget {
  final SortieStockcom2 sortie;
  final VoidCallback? onScreenOpen;
  final VoidCallback? onScreenClose;
  
  const VoirSortiesPhoneCom2({
    super.key,
    required this.sortie,
    this.onScreenOpen,
    this.onScreenClose,
  });

  @override
  State<VoirSortiesPhoneCom2> createState() => _VoirSortiesPhoneCom2State();
}

class _VoirSortiesPhoneCom2State extends State<VoirSortiesPhoneCom2>
    with SingleTickerProviderStateMixin {
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
    
    // Appeler le callback d'ouverture
    if (widget.onScreenOpen != null) {
      widget.onScreenOpen!();
    }
    
    print('📱 VoirSortiesPhoneCom2 initialisé pour sortie: ${widget.sortie.codeSortie}');
    print('🏪 Magasin: ${widget.sortie.nomMagasin} (${widget.sortie.idMagasin})');
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    // Appeler le callback de fermeture
    if (widget.onScreenClose != null) {
      widget.onScreenClose!();
    }
    
    _animationController.dispose();
    super.dispose();
  }

  // ===== HEADER MOBILE COM2 =====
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
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barre de navigation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white, size: 20),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      // Indicateur de statut
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: widget.sortie.isValide 
                              ? Colors.green.withOpacity(0.2)
                              : Colors.red.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.sortie.isValide ? Colors.green : Colors.red,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          widget.sortie.isValide ? 'VALIDE' : 'ANNULÉE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: widget.sortie.isValide ? Colors.green : Colors.red,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => _imprimerSortie(),
                        icon: const Icon(Icons.print, color: Colors.white, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Informations principales
              Text(
                'SORTIE COM2',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.sortie.codeSortie,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              
              // Nom du magasin
              Text(
                widget.sortie.nomMagasin,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
              
              const SizedBox(height: 12),

              // Badges d'information
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildHeaderBadge(
                    Icons.calendar_today,
                    DateFormat('dd/MM/yyyy').format(widget.sortie.dateSortie.toDate()),
                  ),
                  _buildHeaderBadge(
                    Icons.inventory_2,
                    '${widget.sortie.nombreProduits} produits',
                  ),
                  _buildHeaderBadge(
                    Icons.straighten,
                    '${NumberFormat("#,##0", "fr_FR").format(widget.sortie.quantiteTotale)} items',
                  ),
                  _buildHeaderBadge(
                    Icons.category,
                    widget.sortie.typeSortie,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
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

  // ===== PANNEAU DE STATISTIQUES COM2 =====
  Widget _buildStatsPanel() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Icon(Icons.analytics_outlined, color: AppColors.orange, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Résumé de la sortie',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Grille de statistiques
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  Icons.inventory_2,
                  '${widget.sortie.nombreProduits}',
                  'Types produits',
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  Icons.straighten,
                  NumberFormat("#,##0", "fr_FR").format(widget.sortie.quantiteTotale),
                  'Unités sorties',
                  Colors.green,
                ),
              ),
            ],
          ),

          if (widget.sortie.montantTotal != null && widget.sortie.montantTotal! > 0) ...[
            const SizedBox(height: 12),
            _buildStatCard(
              Icons.account_balance_wallet,
              '${NumberFormat("#,##0", "fr_FR").format(widget.sortie.montantTotal!)} FCFA',
              'Montant total estimé',
              AppColors.orange,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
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

  // ===== PANNEAU D'INFORMATIONS COM2 =====
  Widget _buildInfoPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Icon(Icons.info_outline, color: Colors.blue, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Informations détaillées',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildInfoItem('Magasin', widget.sortie.nomMagasin),
          _buildInfoItem('Type de sortie', widget.sortie.typeSortie.toUpperCase()),
          _buildInfoItem('Saisi par', widget.sortie.saisiePar ?? 'Non spécifié'),
          _buildInfoItem(
            'Date de sortie',
            DateFormat('dd/MM/yyyy à HH:mm').format(widget.sortie.dateSortie.toDate()),
          ),
          _buildInfoItem(
            'Date de création',
            DateFormat('dd/MM/yyyy à HH:mm').format(widget.sortie.dateCreation.toDate()),
          ),

          if (widget.sortie.destinataire != null && widget.sortie.destinataire!.isNotEmpty)
            _buildInfoItem('Destinataire', widget.sortie.destinataire!),

          if (widget.sortie.numeroCommande != null && widget.sortie.numeroCommande!.isNotEmpty)
            _buildInfoItem('N° Commande', widget.sortie.numeroCommande!),

          // Statut de validation
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.sortie.isValide 
                  ? Colors.green.withOpacity(0.05)
                  : Colors.red.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: widget.sortie.isValide 
                    ? Colors.green.withOpacity(0.2)
                    : Colors.red.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.sortie.isValide ? Icons.check_circle : Icons.cancel,
                  color: widget.sortie.isValide ? Colors.green : Colors.red,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  'Statut: ${widget.sortie.isValide ? "Validée" : "Annulée"}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: widget.sortie.isValide ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ),

          // Commentaire si présent
          if (widget.sortie.commentaire != null && widget.sortie.commentaire!.isNotEmpty) ...[
            const SizedBox(height: 12),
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
                      Icon(Icons.comment_outlined, color: Colors.purple, size: 16),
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
                    widget.sortie.commentaire!,
                    style: const TextStyle(
                      fontSize: 12,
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

  Widget _buildInfoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== PANNEAU DES PRODUITS COM2 =====
  Widget _buildProduitsPanel() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Icon(Icons.inventory_2_outlined, color: AppColors.orange, size: 18),
              const SizedBox(width: 8),
              const Text(
                'Produits sortis du stock',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.sortie.nombreProduits}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Liste des produits
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.sortie.produits.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final produit = widget.sortie.produits[index];
              return _buildProduitCard(produit, index + 1);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProduitCard(Map<String, dynamic> produit, int numero) {
    return Container(
      padding: const EdgeInsets.all(12),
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
              // Numéro
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$numero',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Nom du produit
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produit['nomProduit'] ?? 'Produit sans nom',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    if (produit['marque'] != null && produit['marque'].toString().isNotEmpty)
                      Text(
                        'Marque: ${produit['marque']}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    if (produit['categorieNom'] != null)
                      Text(
                        'Catégorie: ${produit['categorieNom']}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    Text(
                      'Réf: ${produit['idProduit'] ?? 'N/A'}',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Quantités avec design amélioré
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.05),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.red.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.remove_circle_outline, color: Colors.red, size: 14),
                const SizedBox(width: 6),
                Text(
                  'Sortie: ${NumberFormat("#,##0", "fr_FR").format(produit['quantite'] ?? 0)} ${produit['unite'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: _buildQuantityBadge(
                  'Stock avant: ${NumberFormat("#,##0", "fr_FR").format(produit['quantiteAvant'] ?? 0)}',
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuantityBadge(
                  'Stock après: ${NumberFormat("#,##0", "fr_FR").format(produit['quantiteApres'] ?? 0)}',
                  Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: color,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  // ===== MÉTHODE POUR IMPRIMER COM2 =====
  void _imprimerSortie() {
    print('🖨️ Impression sortie Com2 mobile: ${widget.sortie.codeSortie}');
    
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImprimerPdfSortiescom2(
            sortie: widget.sortie,
            title: 'Impression de la sortie ${widget.sortie.codeSortie}',
            logoPath: 'assets/images/ilhami.png',
          ),
        ),
      ).then((_) {
        print('🔙 Retour de l\'impression Com2 mobile');
        
        // Feedback utilisateur
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impression de la sortie ${widget.sortie.codeSortie} terminée'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }).catchError((error) {
        print('❌ Erreur impression Com2 mobile: $error');
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'impression: $error'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      });
    } catch (e) {
      print('❌ Erreur ouverture impression Com2 mobile: $e');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d\'ouvrir l\'impression: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  // ===== BUILD PRINCIPAL =====
  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: Column(
          children: [
            _buildMobileHeader(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildStatsPanel(),
                    const SizedBox(height: 8),
                    _buildInfoPanel(),
                    const SizedBox(height: 8),
                    _buildProduitsPanel(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===== EXTENSION POUR NAVIGATION COM2 =====
extension VoirSortiesPhoneCom2Navigation on VoirSortiesPhoneCom2 {
  static Future<void> navigateTo(
    BuildContext context, 
    SortieStockcom2 sortie, {
    VoidCallback? onScreenOpen,
    VoidCallback? onScreenClose,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => VoirSortiesPhoneCom2(
          sortie: sortie,
          onScreenOpen: onScreenOpen,
          onScreenClose: onScreenClose,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }
}