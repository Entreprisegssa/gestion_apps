import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';
// Import du widget fourni et de son enum
import 'package:gestion_apps/com un/models/widget_produit_tranfert_en_attente.dart';

class RevoirTransfertPhone extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final String nomUtilisateur;
  final Function(Map<String, dynamic>) onValidated;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;

  const RevoirTransfertPhone({
    super.key,
    required this.transfert,
    required this.nomUtilisateur,
    required this.onValidated,
    this.onSheetOpen,
    this.onSheetClose,
  });

  @override
  State<RevoirTransfertPhone> createState() => _RevoirTransfertPhoneState();
}

class _RevoirTransfertPhoneState extends State<RevoirTransfertPhone> {
  // ===== CONTRÔLEURS ET SERVICES =====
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
    print('📱 BottomSheet révision transfert - initState()');
    _initializeProduits();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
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
    _scrollController.dispose();
    _commentaireGlobalController.dispose();
    _quantiteControllers.values.forEach((controller) => controller.dispose());
    _motifControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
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
  }
  Map<String, dynamic> _buildModificationsQuantites() {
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
          _fermerBottomSheet();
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
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(message, style: const TextStyle(fontSize: 14))),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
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
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(message, style: const TextStyle(fontSize: 14))),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 2),
        ),
      );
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
                  AppColors.vert.withOpacity(0.08),
                  AppColors.vert.withOpacity(0.12),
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
                    color: AppColors.vert.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 20),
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

  Widget _buildSummarySection() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];
    final double totalTransfert = (widget.transfert['totalTransfert'] ?? 0).toDouble();
    final int adjustedCount = _showAdjustments.values.where((v) => v).length;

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
                'Ajustements',
                '$adjustedCount',
                Icons.tune,
                Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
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
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade600,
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
        _buildInfoItem(
          'Source',
          widget.transfert['magasinSourceNom'] ?? 'N/A',
          Icons.store_outlined,
          Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildInfoItem(
          'Destination',
          widget.transfert['magasinDestinationNom'] ?? 'N/A',
          Icons.store,
          AppColors.vert,
        ),
        const SizedBox(height: 12),
        _buildInfoItem(
          'Date',
          dateTransfert != null
              ? DateFormat('dd/MM/yyyy HH:mm').format(dateTransfert.toDate())
              : 'N/A',
          Icons.calendar_today,
          Colors.orange,
        ),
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

  Widget _buildGlobalCommentSection() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
      child: TextField(
        controller: _commentaireGlobalController,
        maxLines: 3,
        decoration: InputDecoration(
          hintText: 'Commentaire de validation...',
          hintStyle: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 14,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(16),
            child: Icon(
              Icons.comment_outlined,
              color: AppColors.vert,
              size: 20,
            ),
          ),
        ),
        style: const TextStyle(fontSize: 14, height: 1.4),
        onChanged: (_) => _checkForModifications(),
      ),
    );
  }

  // ===== NOUVELLE SECTION PRODUITS EXTENSIBLE =====
  Widget _buildProduitsSection() {
    if (_produitsModifies.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                'Aucun produit',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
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
          margin: const EdgeInsets.only(bottom: 16),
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
  }@override
  Widget build(BuildContext context) {
    print('📱 BottomSheet révision transfert - build()');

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
                    AppColors.vert.withOpacity(0.1),
                    AppColors.vert.withOpacity(0.05),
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
                      color: AppColors.vert,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.vert.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      _isProcessing ? Icons.hourglass_empty : Icons.fact_check_outlined,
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
                          _isProcessing
                              ? 'Validation...'
                              : 'Révision transfert',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isProcessing
                              ? _progressMessage
                              : '#${widget.transfert['id'] ?? 'N/A'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isProcessing ? null : _fermerBottomSheet,
                    icon: const Icon(Icons.close, color: Colors.grey),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),

            // ===== BARRE DE PROGRESSION =====
            if (_isProcessing)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                color: Colors.white,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _progressValue,
                        backgroundColor: Colors.grey.shade300,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(_progressValue * 100).toInt()}% - $_progressMessage',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.vert,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

            // ===== CONTENU DU FORMULAIRE AVEC SCROLL GLOBAL =====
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
                        children: [_buildSummarySection()],
                      ),

                      // ===== INFORMATIONS =====
                      _buildMobileSection(
                        title: 'Informations',
                        icon: Icons.info_outlined,
                        children: [_buildTransferInfo()],
                      ),

                      // ===== PRODUITS EXTENSIBLES =====
                      _buildMobileSection(
                        title: 'Produits (${_produitsModifies.length})',
                        icon: Icons.list_alt,
                        children: [_buildProduitsSection()],
                      ),

                      // ===== COMMENTAIRE =====
                      _buildMobileSection(
                        title: 'Commentaire',
                        icon: Icons.comment_outlined,
                        children: [_buildGlobalCommentSection()],
                      ),

                      const SizedBox(height: 100), // Espace pour les boutons
                    ],
                  ),
                ),
              ),
            ),

            // ===== BOUTONS D'ACTION FIXES EN BAS =====
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 16,
                    spreadRadius: 1,
                    offset: const Offset(0, -4),
                  ),
                ],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _isProcessing ? Colors.grey.shade300 : Colors.grey.shade400,
                          width: 1.5,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _isProcessing ? null : _fermerBottomSheet,
                          child: Center(
                            child: Text(
                              'ANNULER',
                              style: TextStyle(
                                color: _isProcessing ? Colors.grey.shade400 : Colors.grey.shade700,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: _isProcessing
                            ? null
                            : LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [AppColors.vert, AppColors.vert.withOpacity(0.8)],
                              ),
                        color: _isProcessing ? Colors.grey.shade400 : null,
                        boxShadow: _isProcessing
                            ? null
                            : [
                                BoxShadow(
                                  color: AppColors.vert.withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _canValidateTransfert() && !_isProcessing ? _validerTransfertComplet : null,
                          child: Center(
                            child: _isProcessing
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.check_circle, color: Colors.white, size: 22),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'VALIDER',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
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
    required String nomUtilisateur,
    required Function(Map<String, dynamic>) onValidated,
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    print('📱 RevoirTransfertPhone.show() appelée');

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        print('📱 Builder du BottomSheet révision appelé');
        return RevoirTransfertPhone(
          transfert: transfert,
          nomUtilisateur: nomUtilisateur,
          onValidated: onValidated,
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
        );
      },
    );
  }
}