import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';
// Import du widget fourni et de son enum
import 'package:gestion_apps/com un/models/widget_produit_tranfert_en_attente.dart';

class RevoirTransfertTablette extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final String nomUtilisateur;
  final Function(Map<String, dynamic>) onValidated;
  final VoidCallback? onScreenOpen;
  final VoidCallback? onScreenClose;

  const RevoirTransfertTablette({
    super.key,
    required this.transfert,
    required this.nomUtilisateur,
    required this.onValidated,
    this.onScreenOpen,
    this.onScreenClose,
  });

  @override
  State<RevoirTransfertTablette> createState() => _RevoirTransfertTabletteState();
}

class _RevoirTransfertTabletteState extends State<RevoirTransfertTablette>
    with SingleTickerProviderStateMixin {
  
  // ===== CONTRÔLEURS ET SERVICES =====
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _commentaireGlobalController = TextEditingController();

  // ===== VARIABLES D'ÉTAT =====
  List<Map<String, dynamic>> _produitsModifies = [];
  Map<String, TextEditingController> _quantiteControllers = {};
  Map<String, TextEditingController> _motifControllers = {};
  Map<String, TypeActionTransfert> _typesAction = {};
  Map<String, bool> _showAdjustments = {};
  Map<String, bool> _produitsValides = {};
  Map<String, bool> _produitsRejetes = {};

  bool _hasModifications = false;
  bool _isProcessing = false;
  double _progressValue = 0.0;
  String _progressMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
    _initializeProduits();
    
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

  void _initializeProduits() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];
    _produitsModifies = produits.map((p) => Map<String, dynamic>.from(p)).toList();

    for (int i = 0; i < _produitsModifies.length; i++) {
      final produitId = _produitsModifies[i]['produitId'] ?? i.toString();
      _quantiteControllers[produitId] = TextEditingController();
      _motifControllers[produitId] = TextEditingController();
      _typesAction[produitId] = TypeActionTransfert.ajout;
      _showAdjustments[produitId] = false;
      _produitsValides[produitId] = false;
      _produitsRejetes[produitId] = false;
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.dispose();
    _commentaireGlobalController.dispose();
    _quantiteControllers.values.forEach((controller) => controller.dispose());
    _motifControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  // ===== FERMETURE CORRIGÉE =====
  void _fermerEcran() {
    // Appeler le callback de fermeture AVANT la navigation
    if (widget.onScreenClose != null) {
      widget.onScreenClose!();
    }
    
    // Navigation immédiate sans animation
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  void _checkForModifications() {
    bool hasChanges = false;

    for (String produitId in _quantiteControllers.keys) {
      if (_showAdjustments[produitId] == true &&
          _quantiteControllers[produitId]!.text.isNotEmpty) {
        hasChanges = true;
        break;
      }
    }

    if (_commentaireGlobalController.text.trim().isNotEmpty) {
      hasChanges = true;
    }

    setState(() {
      _hasModifications = hasChanges;
    });
  }

  void _toggleAdjustment(String produitId) {
    setState(() {
      _showAdjustments[produitId] = !_showAdjustments[produitId]!;
      if (!_showAdjustments[produitId]!) {
        _quantiteControllers[produitId]!.clear();
        _motifControllers[produitId]!.clear();
      }
    });
    _checkForModifications();
  }

  void _onTypeChanged(String produitId, TypeActionTransfert newType) {
    setState(() {
      _typesAction[produitId] = newType;
    });
    _checkForModifications();
  }Map<String, dynamic> _buildModificationsQuantites() {
    Map<String, dynamic> modifications = {};

    for (String produitId in _quantiteControllers.keys) {
      if (_showAdjustments[produitId] == true &&
          _quantiteControllers[produitId]!.text.isNotEmpty) {
        final quantiteAjustement =
            double.tryParse(_quantiteControllers[produitId]!.text) ?? 0;

        if (quantiteAjustement <= 0) continue;

        final produit = _produitsModifies
            .firstWhere((p) => (p['produitId'] ?? '') == produitId);
        final quantiteOriginale = (produit['quantite'] ?? 0).toDouble();

        double nouvelleQuantite;
        if (_typesAction[produitId] == TypeActionTransfert.ajout) {
          nouvelleQuantite = quantiteOriginale + quantiteAjustement;
        } else {
          nouvelleQuantite = quantiteOriginale - quantiteAjustement;
        }

        if (nouvelleQuantite >= 0) {
          modifications[produitId] = {
            'quantite': nouvelleQuantite,
            'commentaire': _motifControllers[produitId]!.text.trim(),
            'typeAjustement': _typesAction[produitId]!.nom,
            'quantiteAjustement': quantiteAjustement,
            'quantiteOriginale': quantiteOriginale,
          };
        }
      }
    }

    return modifications;
  }

  bool _canValidateTransfert() {
    for (String produitId in _showAdjustments.keys) {
      if (_showAdjustments[produitId] == true) {
        final quantiteText = _quantiteControllers[produitId]!.text.trim();
        final motifText = _motifControllers[produitId]!.text.trim();

        if (quantiteText.isEmpty || motifText.isEmpty) {
          return false;
        }

        final quantiteAjustement = double.tryParse(quantiteText) ?? 0;
        if (quantiteAjustement <= 0) {
          return false;
        }

        final produit = _produitsModifies
            .firstWhere((p) => (p['produitId'] ?? '') == produitId);
        final quantiteOriginale = (produit['quantite'] ?? 0).toDouble();

        double nouvelleQuantite;
        if (_typesAction[produitId] == TypeActionTransfert.ajout) {
          nouvelleQuantite = quantiteOriginale + quantiteAjustement;
        } else {
          nouvelleQuantite = quantiteOriginale - quantiteAjustement;
        }

        if (nouvelleQuantite < 0) {
          return false;
        }
      }
    }

    return true;
  }

  Future<void> _validerTransfertComplet() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      _updateProgress('Préparation des données...', 0.2);

      final modifications = _buildModificationsQuantites();

      _updateProgress('Validation en cours...', 0.8);

      await Future.delayed(const Duration(seconds: 1));

      _updateProgress('Finalisation...', 1.0);

      final result = {
        'confirmed': true,
        'commentaireValidation': _commentaireGlobalController.text.trim(),
        'validePar': widget.nomUtilisateur,
        'modificationsQuantites': modifications.isNotEmpty ? modifications : null,
        'hasModifications': modifications.isNotEmpty,
        'nombreProduitsModifies': modifications.length,
        'dateValidation': DateTime.now().toIso8601String(),
      };

      widget.onValidated(result);
      _showSuccessMessage('Transfert validé avec succès');

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerEcran();
        }
      });
    } catch (e) {
      _showErrorMessage('Erreur lors de la validation: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _progressValue = 0.0;
          _progressMessage = '';
        });
      }
    }
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        ),
      );
    }
  }

  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        ),
      );
    }
  }

  // ===== HEADER ADAPTÉ POUR TABLET =====
  Widget _buildTabletHeader() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;
    
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.vert,
            AppColors.vert.withOpacity(0.85),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.vert.withOpacity(0.3),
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
              _isProcessing
                  ? Icons.hourglass_empty
                  : Icons.fact_check_outlined,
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
                  _isProcessing
                      ? 'VALIDATION EN COURS...'
                      : 'RÉVISION TRANSFERT #${widget.transfert['id'] ?? 'N/A'}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isProcessing
                      ? _progressMessage
                      : dateTransfert != null
                          ? 'Transfert du ${DateFormat('dd/MM/yyyy à HH:mm').format(dateTransfert.toDate())}'
                          : 'Gestion optimisée pour tablette - Interface étendue',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          
          Container(
            margin: const EdgeInsets.only(left: 16),
            child: IconButton(
              onPressed: _isProcessing ? null : _fermerEcran,
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              tooltip: 'Fermer',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

  Widget _buildSummarySection() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];
    final double totalTransfert = (widget.transfert['totalTransfert'] ?? 0).toDouble();
    final int validatedCount = _produitsValides.values.where((v) => v).length;
    final int rejectedCount = _produitsRejetes.values.where((v) => v).length;
    final int adjustedCount = _showAdjustments.values.where((v) => v).length;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryItem(
                'Total produits',
                '${produits.length}',
                Icons.inventory_2_outlined,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryItem(
                'Montant total',
                '${totalTransfert.toStringAsFixed(0)} CFA',
                Icons.account_balance_wallet,
                AppColors.vert,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildSummaryItem(
                'Avec ajustements',
                '$adjustedCount',
                Icons.tune,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryItem(
                'Statut',
                widget.transfert['status'] ?? 'En attente',
                Icons.info_outline,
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
            child: Icon(icon, color: color, size: 20),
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
                    fontSize: 16,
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

  Widget _buildTransferInfo() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                'Magasin source',
                widget.transfert['magasinSourceNom'] ?? 'N/A',
                Icons.store_outlined,
                Colors.blue,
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
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                'Date du transfert',
                dateTransfert != null
                    ? DateFormat('dd/MM/yyyy à HH:mm').format(dateTransfert.toDate())
                    : 'N/A',
                Icons.calendar_today,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoItem(
                'Émis par',
                widget.transfert['creerPar'] ?? 'N/A',
                Icons.person,
                Colors.purple,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon, Color color) {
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

  Widget _buildGlobalCommentSection() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
      ),
      child: TextField(
        controller: _commentaireGlobalController,
        maxLines: 4,
        decoration: InputDecoration(
          hintText: 'Ajouter un commentaire global sur cette validation...',
          hintStyle: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 16,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(20),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(20),
            child: Icon(
              Icons.comment_outlined,
              color: AppColors.vert,
              size: 24,
            ),
          ),
        ),
        style: const TextStyle(
          fontSize: 16,
          height: 1.4,
        ),
        onChanged: (_) => _checkForModifications(),
      ),
    );
  }

  // ===== NOUVELLE SECTION PRODUITS EXTENSIBLE POUR TABLETTE =====
  Widget _buildProduitsSection() {
    if (_produitsModifies.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(48),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'Aucun produit à réviser',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _produitsModifies.asMap().entries.map((entry) {
        final index = entry.key;
        final produit = entry.value;
        final produitId = produit['produitId'] ?? index.toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          child: ModelProduitTransfertAttente(
            nomProduit: produit['produitNom'] ?? 'Produit ${index + 1}',
            quantiteOriginale: (produit['quantite'] ?? 0).toDouble(),
            unite: produit['unite'] ?? 'Pièce',
            prixVente: (produit['prixVente'] ?? 0).toDouble(),
            commentaireEmetteur: produit['commentaireEmetteur'],
            hasModification: _showAdjustments[produitId] ?? false,
            quantiteController: _quantiteControllers[produitId]!,
            motifController: _motifControllers[produitId]!,
            typeAction: _typesAction[produitId] ?? TypeActionTransfert.ajout,
            showAdjustmentSection: _showAdjustments[produitId] ?? false,
            primaryColor: AppColors.vert,
            onToggleAdjustment: () => _toggleAdjustment(produitId),
            onTypeChanged: (type) => _onTypeChanged(produitId, type),
            onChanged: _checkForModifications,
          ),
        );
      }).toList(),
    );
  }
  Widget _buildTabletActionButtons() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300, width: 2),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _isProcessing ? null : _fermerEcran,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.close,
                        color: _isProcessing ? Colors.grey : Colors.grey.shade700,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ANNULER',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _isProcessing ? Colors.grey : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        
        const SizedBox(width: 16),
        
        Expanded(
          flex: 2,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: _isProcessing
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.vert,
                        AppColors.vert.withOpacity(0.8),
                      ],
                    ),
              color: _isProcessing ? Colors.grey.shade400 : null,
              boxShadow: _isProcessing
                  ? null
                  : [
                      BoxShadow(
                        color: AppColors.vert.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _canValidateTransfert() && !_isProcessing ? _validerTransfertComplet : null,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isProcessing) ...[
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ] else ...[
                        const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 16),
                      ],
                      Text(
                        _isProcessing ? 'VALIDATION...' : 'VALIDER TRANSFERT',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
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

                    // ===== BARRE DE PROGRESSION =====
                    if (_isProcessing)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        color: Colors.white,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _progressValue,
                                backgroundColor: Colors.grey.shade300,
                                valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(_progressValue * 100).toInt()}% - $_progressMessage',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.vert,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // ===== CONTENU SCROLLABLE AVEC PRODUITS EXTENSIBLES =====
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Bloc 1: Résumé du transfert
                            _buildTabletSection(
                              title: 'Résumé du transfert',
                              icon: Icons.summarize_outlined,
                              children: [_buildSummarySection()],
                            ),

                            // Bloc 2: Informations du transfert
                            _buildTabletSection(
                              title: 'Informations du transfert',
                              icon: Icons.info_outlined,
                              children: [_buildTransferInfo()],
                            ),

                            // Bloc 3: Produits à réviser (EXTENSIBLE)
                            _buildTabletSection(
                              title: 'Produits à réviser (${_produitsModifies.length})',
                              icon: Icons.list_alt,
                              children: [_buildProduitsSection()],
                            ),

                            // Bloc 4: Commentaire de validation
                            _buildTabletSection(
                              title: 'Commentaire de validation',
                              icon: Icons.comment_outlined,
                              children: [_buildGlobalCommentSection()],
                            ),

                            const SizedBox(height: 32),

                            // ===== BOUTONS D'ACTION =====
                            _buildTabletActionButtons(),

                            const SizedBox(height: 24),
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

  // ===== MÉTHODE STATIQUE POUR AFFICHER L'ÉCRAN =====
  static Future<T?> show<T>({
    required BuildContext context,
    required Map<String, dynamic> transfert,
    required String nomUtilisateur,
    required Function(Map<String, dynamic>) onValidated,
    VoidCallback? onScreenOpen,
    VoidCallback? onScreenClose,
  }) {
    return Navigator.of(context).push<T>(
      PageRouteBuilder<T>(
        pageBuilder: (context, animation, secondaryAnimation) => RevoirTransfertTablette(
          transfert: transfert,
          nomUtilisateur: nomUtilisateur,
          onValidated: onValidated,
          onScreenOpen: onScreenOpen,
          onScreenClose: onScreenClose,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(
                begin: 0.9,
                end: 1.0,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              )),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 200),
      ),
    );
  }
}