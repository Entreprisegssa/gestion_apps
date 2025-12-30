import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:gestion_apps/variable/couleur.dart';
// Import du widget fourni et de son enum
import 'package:gestion_apps/com un/models/widget_produit_tranfert_en_attente.dart';

class RevoirTransfert extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final String nomUtilisateur;
  final Function(Map<String, dynamic>) onValidated;
  final VoidCallback onClose;

  const RevoirTransfert({
    Key? key,
    required this.transfert,
    required this.nomUtilisateur,
    required this.onValidated,
    required this.onClose,
  }) : super(key: key);

  @override
  State<RevoirTransfert> createState() => _RevoirTransfertState();
}

class _RevoirTransfertState extends State<RevoirTransfert>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _commentaireGlobalController =
      TextEditingController();

  // État des produits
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
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    _animationController.forward();
  }

  void _initializeProduits() {
    final List<dynamic> produits = widget.transfert['produits'] ?? [];
    _produitsModifies =
        produits.map((p) => Map<String, dynamic>.from(p)).toList();

    for (int i = 0; i < _produitsModifies.length; i++) {
      final produitId = _produitsModifies[i]['produitId'] ?? i.toString();
      _quantiteControllers[produitId] = TextEditingController();
      _motifControllers[produitId] = TextEditingController();
      _typesAction[produitId] = TypeActionTransfert.ajout;
      _showAdjustments[produitId] = false;

      // Ces variables ne sont plus nécessaires mais on les garde pour compatibilité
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

  void _validateProduit(String produitId) {
    setState(() {
      _produitsValides[produitId] = true;
      _produitsRejetes[produitId] = false;
    });
    _checkForModifications();
  }

  void _rejectProduit(String produitId) {
    setState(() {
      _produitsRejetes[produitId] = true;
      _produitsValides[produitId] = false;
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

        if (quantiteAjustement <= 0)
          continue; // Ignorer les ajustements invalides

        final produit = _produitsModifies
            .firstWhere((p) => (p['produitId'] ?? '') == produitId);
        final quantiteOriginale = (produit['quantite'] ?? 0).toDouble();

        double nouvelleQuantite;
        if (_typesAction[produitId] == TypeActionTransfert.ajout) {
          nouvelleQuantite = quantiteOriginale + quantiteAjustement;
        } else {
          nouvelleQuantite = quantiteOriginale - quantiteAjustement;
        }

        // Ne pas inclure les modifications qui résultent en quantité négative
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
    // Vérifier uniquement que les ajustements en cours sont complets
    for (String produitId in _showAdjustments.keys) {
      if (_showAdjustments[produitId] == true) {
        final quantiteText = _quantiteControllers[produitId]!.text.trim();
        final motifText = _motifControllers[produitId]!.text.trim();

        // Si un ajustement est en cours, il doit être complet
        if (quantiteText.isEmpty || motifText.isEmpty) {
          return false;
        }

        final quantiteAjustement = double.tryParse(quantiteText) ?? 0;
        if (quantiteAjustement <= 0) {
          return false;
        }

        // Vérifier qu'on n'a pas de quantité négative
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

    // Le bouton est activé par défaut
    // Il ne se désactive que si des ajustements sont incomplets
    return true;
  }

  void _closePanel() {
    _animationController.reverse().then((_) {
      widget.onClose();
    });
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
        'modificationsQuantites':
            modifications.isNotEmpty ? modifications : null,
        'hasModifications': modifications.isNotEmpty,
        'nombreProduitsModifies': modifications.length,
        'dateValidation': DateTime.now().toIso8601String(),
      };

      widget.onValidated(result);
      _showSuccessMessage('Transfert validé avec succès');
      _closePanel();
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
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 4),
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
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildFixedHeader() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;

    return Container(
      color: AppColors.vert,
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Révision du transfert ${widget.transfert['id'] ?? 'N/A'}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: _closePanel,
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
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
    final double totalTransfert =
        (widget.transfert['totalTransfert'] ?? 0).toDouble();
    final int validatedCount = _produitsValides.values.where((v) => v).length;
    final int rejectedCount = _produitsRejetes.values.where((v) => v).length;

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
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSummaryItem(
                'Validés',
                '$validatedCount',
                Icons.check_circle,
                Colors.green,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryItem(
                'Rejetés',
                '$rejectedCount',
                Icons.cancel,
                Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryItem(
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
          Icon(icon, color: color, size: 20),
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
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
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

  Widget _buildGlobalCommentSection() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: _commentaireGlobalController,
        maxLines: 3,
        decoration: InputDecoration(
          hintText: 'Ajouter un commentaire global sur cette validation...',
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
              color: Colors.grey.shade600,
              size: 20,
            ),
          ),
        ),
        style: const TextStyle(
          fontSize: 14,
          height: 1.4,
        ),
        onChanged: (_) => _checkForModifications(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.5,
          child: Transform.translate(
            offset: Offset(
                MediaQuery.of(context).size.width * 0.5 * _animation.value, 0),
            child: Material(
              elevation: 16,
              child: Container(
                color: Colors.white,
                child: child,
              ),
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec titre et bouton de fermeture
          _buildFixedHeader(),

          // Contenu du formulaire
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section résumé
                  _buildSection(
                    title: 'Résumé du transfert',
                    icon: Icons.summarize_outlined,
                    children: [_buildSummarySection()],
                  ),

                  // Section informations du transfert
                  _buildSection(
                    title: 'Informations du transfert',
                    icon: Icons.info_outlined,
                    children: [
                      _buildTransferInfo(),
                    ],
                  ),

                  // Section produits
                  _buildSection(
                    title: 'Produits à réviser (${_produitsModifies.length})',
                    icon: Icons.list_alt,
                    children: [
                      Container(
                        height: 400,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _produitsModifies.length,
                          itemBuilder: (context, index) {
                            final produit = _produitsModifies[index];
                            final produitId =
                                produit['produitId'] ?? index.toString();

                            return ModelProduitTransfertAttente(
                              nomProduit: produit['produitNom'] ??
                                  'Produit ${index + 1}',
                              quantiteOriginale:
                                  (produit['quantite'] ?? 0).toDouble(),
                              unite: produit['unite'] ?? 'Pièce',
                              prixVente: (produit['prixVente'] ?? 0).toDouble(),
                              commentaireEmetteur:
                                  produit['commentaireEmetteur'],
                              hasModification:
                                  _showAdjustments[produitId] ?? false,
                              quantiteController:
                                  _quantiteControllers[produitId]!,
                              motifController: _motifControllers[produitId]!,
                              typeAction: _typesAction[produitId] ??
                                  TypeActionTransfert.ajout,
                              showAdjustmentSection:
                                  _showAdjustments[produitId] ?? false,
                              primaryColor: AppColors.vert,
                              onToggleAdjustment: () =>
                                  _toggleAdjustment(produitId),
                              onTypeChanged: (type) =>
                                  _onTypeChanged(produitId, type),
                              onChanged: _checkForModifications,
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  // Section commentaire
                  _buildSection(
                    title: 'Commentaire de validation',
                    icon: Icons.comment_outlined,
                    children: [_buildGlobalCommentSection()],
                  ),
                ],
              ),
            ),
          ),

          // Boutons d'action en bas
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  spreadRadius: 1,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                if (_isProcessing) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.blue.shade600),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _progressMessage,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: _progressValue,
                                  backgroundColor: Colors.blue.shade100,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.blue.shade600),
                                  minHeight: 4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isProcessing ? null : _closePanel,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: AppColors.gris),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'ANNULER',
                          style: TextStyle(
                            color: AppColors.gris,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _canValidateTransfert() && !_isProcessing
                            ? _validerTransfertComplet
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.vert,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isProcessing) ...[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ] else ...[
                              const Icon(Icons.check, color: Colors.white),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              _isProcessing ? 'VALIDATION...' : 'VALIDER',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _buildTransferInfo() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                'Source',
                widget.transfert['magasinSourceNom'] ?? 'N/A',
                Icons.store_outlined,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoItem(
                'Destination',
                widget.transfert['magasinDestinationNom'] ?? 'N/A',
                Icons.store,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                'Date du transfert',
                dateTransfert != null
                    ? DateFormat('dd/MM/yyyy à HH:mm')
                        .format(dateTransfert.toDate())
                    : 'N/A',
                Icons.calendar_today,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildInfoItem(
                'Status',
                widget.transfert['status'] ?? 'En attente',
                Icons.info_outline,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.vert, size: 16),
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
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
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
}
