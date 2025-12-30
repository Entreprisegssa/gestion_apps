import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

enum TypeActionTransfert { ajout, reduction }

extension TypeActionTransfertExtension on TypeActionTransfert {
  String get nom {
    switch (this) {
      case TypeActionTransfert.ajout:
        return 'Ajout';
      case TypeActionTransfert.reduction:
        return 'Réduction';
    }
  }

  IconData get icone {
    switch (this) {
      case TypeActionTransfert.ajout:
        return Icons.add_circle_outline;
      case TypeActionTransfert.reduction:
        return Icons.remove_circle_outline;
    }
  }

  Color get couleur {
    switch (this) {
      case TypeActionTransfert.ajout:
        return Colors.green;
      case TypeActionTransfert.reduction:
        return Colors.orange;
    }
  }
}

class ModelProduitTransfertAttente extends StatefulWidget {
  // Informations du produit reçu
  final String nomProduit;
  final double quantiteOriginale;
  final String unite;
  final double prixVente;
  final String? commentaireEmetteur;

  // État du produit
  final bool hasModification;

  // Contrôleurs pour ajustements
  final TextEditingController quantiteController;
  final TextEditingController motifController;

  // Callbacks
  final VoidCallback onToggleAdjustment;
  final Function(TypeActionTransfert) onTypeChanged;
  final VoidCallback? onChanged;

  // Configuration
  final TypeActionTransfert typeAction;
  final bool showAdjustmentSection;
  final Color primaryColor;

  ModelProduitTransfertAttente({
    Key? key,
    required this.nomProduit,
    required this.quantiteOriginale,
    this.unite = 'Pièce',
    this.prixVente = 0.0,
    this.commentaireEmetteur,
    this.hasModification = false,
    required this.quantiteController,
    required this.motifController,
    required this.onToggleAdjustment,
    required this.onTypeChanged,
    this.onChanged,
    this.typeAction = TypeActionTransfert.ajout,
    this.showAdjustmentSection = false,
    Color? primaryColor,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<ModelProduitTransfertAttente> createState() =>
      _ModelProduitTransfertAttenteState();
}

class _ModelProduitTransfertAttenteState
    extends State<ModelProduitTransfertAttente> with TickerProviderStateMixin {
  late AnimationController _mainAnimationController;
  late AnimationController _adjustmentAnimationController;
  late Animation<double> _scaleAnimation;
  late Animation<Color?> _colorAnimation;
  late Animation<double> _adjustmentSlideAnimation;

  bool _isHovered = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupListeners();
  }

  void _initializeAnimations() {
    _mainAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _adjustmentAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.01,
    ).animate(CurvedAnimation(
      parent: _mainAnimationController,
      curve: Curves.easeInOut,
    ));

    _colorAnimation = ColorTween(
      begin: Colors.transparent,
      end: widget.primaryColor.withOpacity(0.03),
    ).animate(CurvedAnimation(
      parent: _mainAnimationController,
      curve: Curves.easeInOut,
    ));

    _adjustmentSlideAnimation = CurvedAnimation(
      parent: _adjustmentAnimationController,
      curve: Curves.easeInOutBack,
    );

    if (widget.showAdjustmentSection) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _adjustmentAnimationController.forward();
      });
    }
  }

  void _setupListeners() {
    widget.quantiteController.addListener(_notifyChanges);
    widget.motifController.addListener(_notifyChanges);
  }@override
  void dispose() {
    widget.quantiteController.removeListener(_notifyChanges);
    widget.motifController.removeListener(_notifyChanges);
    _mainAnimationController.dispose();
    _adjustmentAnimationController.dispose();
    super.dispose();
  }

  void _notifyChanges() {
    if (widget.onChanged != null) {
      widget.onChanged!();
    }
    setState(() {});
  }

  void _onHover(bool hovering) {
    setState(() {
      _isHovered = hovering;
    });

    if (hovering) {
      _mainAnimationController.forward();
    } else {
      _mainAnimationController.reverse();
    }
  }

  @override
  void didUpdateWidget(ModelProduitTransfertAttente oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.showAdjustmentSection != oldWidget.showAdjustmentSection) {
      if (widget.showAdjustmentSection) {
        _adjustmentAnimationController.forward();
      } else {
        _adjustmentAnimationController.reverse();
      }
    }
  }

  // ===== MÉTHODES UTILITAIRES =====

  double get _quantiteFinale {
    if (!widget.showAdjustmentSection ||
        widget.quantiteController.text.isEmpty) {
      return widget.quantiteOriginale;
    }

    final quantiteAjustement =
        double.tryParse(widget.quantiteController.text) ?? 0;

    switch (widget.typeAction) {
      case TypeActionTransfert.ajout:
        return widget.quantiteOriginale + quantiteAjustement;
      case TypeActionTransfert.reduction:
        return widget.quantiteOriginale - quantiteAjustement;
    }
  }

  bool get _isValidAdjustment {
    if (!widget.showAdjustmentSection) return true;

    final quantiteAjustement =
        double.tryParse(widget.quantiteController.text) ?? 0;

    return quantiteAjustement > 0 &&
        widget.motifController.text.trim().isNotEmpty &&
        _quantiteFinale >= 0;
  }

  Color _getStatusColor() {
    if (widget.hasModification) return Colors.orange;
    if (_isValidAdjustment) return widget.primaryColor;
    return Colors.grey;
  }

  IconData _getStatusIcon() {
    if (widget.hasModification) return Icons.edit;
    if (widget.showAdjustmentSection) return Icons.tune;
    return Icons.inventory_2_outlined;
  }

  String _getStatusText() {
    if (widget.hasModification) return 'Produit modifié';
    if (widget.showAdjustmentSection) return 'Ajustement en cours';
    return 'Produit expédié';
  }

  String _getStatusBadge() {
    if (widget.hasModification) return 'MODIFIÉ';
    if (widget.showAdjustmentSection) return 'AJUSTEMENT';
    return 'EXPÉDIÉ';
  }

  Color _getBorderColor() {
    if (widget.showAdjustmentSection && _isValidAdjustment) {
      return widget.typeAction.couleur.withOpacity(0.6);
    }
    if (_isHovered || _isFocused) {
      return widget.primaryColor.withOpacity(0.4);
    }
    return Colors.grey.shade300;
  }

  double _getBorderWidth() {
    return widget.showAdjustmentSection ? 2.0 : 1.0;
  }

  Color _getShadowColor() {
    if (widget.showAdjustmentSection)
      return widget.typeAction.couleur.withOpacity(0.15);
    return Colors.black.withOpacity(0.08);
  }

  bool get _isMobile => MediaQuery.of(context).size.width < 768;

  List<String> _getMotifsParType(TypeActionTransfert type) {
    switch (type) {
      case TypeActionTransfert.ajout:
        return [
          'Produits supplémentaires reçus',
          'Correction d\'erreur de comptage',
          'Bonus du fournisseur',
        ];
      case TypeActionTransfert.reduction:
        return [
          'Produits endommagés',
          'Qualité non conforme',
          'Emballage défaillant',
          'Erreur de livraison',
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _mainAnimationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: MouseRegion(
            onEnter: (_) => _onHover(true),
            onExit: (_) => _onHover(false),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _colorAnimation.value,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _getBorderColor(),
                  width: _getBorderWidth(),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _getShadowColor(),
                    blurRadius: _isHovered ? 12 : 6,
                    offset: Offset(0, _isHovered ? 6 : 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildMainSection(),
                  AnimatedBuilder(
                    animation: _adjustmentSlideAnimation,
                    builder: (context, child) {
                      return SizeTransition(
                        sizeFactor: _adjustmentSlideAnimation,
                        child: widget.showAdjustmentSection
                            ? _buildAdjustmentSection()
                            : const SizedBox.shrink(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ===== CONSTRUCTION DES WIDGETS =====

  Widget _buildMainSection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 12),
          _buildProductInfo(),
          const SizedBox(height: 12),
          if (widget.commentaireEmetteur != null &&
              widget.commentaireEmetteur!.isNotEmpty)
            _buildCommentaireEmetteur(),
          const SizedBox(height: 12),
          _buildActionButton(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            _getStatusIcon(),
            color: _getStatusColor(),
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.nomProduit,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                _getStatusText(),
                style: TextStyle(
                  fontSize: 12,
                  color: _getStatusColor(),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _getStatusColor().withOpacity(0.3),
            ),
          ),
          child: Text(
            _getStatusBadge(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: _getStatusColor(),
            ),
          ),
        ),
      ],
    );
  }Widget _buildProductInfo() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: _isMobile ? _buildProductInfoMobile() : _buildProductInfoDesktop(),
    );
  }

  Widget _buildProductInfoDesktop() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: _buildInfoItem(
            'Quantité expédiée',
            '${widget.quantiteOriginale.toStringAsFixed(0)} ${widget.unite}',
            Icons.inventory_2_outlined,
            widget.primaryColor,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: _buildInfoItem(
            'Prix de vente',
            '${widget.prixVente.toStringAsFixed(0)} CFA',
            Icons.sell_outlined,
            Colors.green,
          ),
        ),
        const SizedBox(width: 16),
        if (widget.showAdjustmentSection)
          Expanded(
            flex: 2,
            child: _buildInfoItem(
              'Quantité finale',
              '${_quantiteFinale.toStringAsFixed(0)} ${widget.unite}',
              Icons.trending_flat,
              widget.typeAction.couleur,
            ),
          ),
      ],
    );
  }

  Widget _buildProductInfoMobile() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoItem(
                'Quantité',
                '${widget.quantiteOriginale.toStringAsFixed(0)} ${widget.unite}',
                Icons.inventory_2_outlined,
                widget.primaryColor,
              ),
            ),
            if (widget.showAdjustmentSection) ...[
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoItem(
                  'Finale',
                  '${_quantiteFinale.toStringAsFixed(0)} ${widget.unite}',
                  Icons.trending_flat,
                  widget.typeAction.couleur,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        _buildInfoItem(
          'Prix de vente',
          '${widget.prixVente.toStringAsFixed(0)} CFA',
          Icons.sell_outlined,
          Colors.green,
        ),
      ],
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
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
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCommentaireEmetteur() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.message_outlined, size: 16, color: Colors.blue.shade600),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Message de l\'expéditeur:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.commentaireEmetteur!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue.shade800,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: widget.onToggleAdjustment,
        style: ElevatedButton.styleFrom(
          backgroundColor: widget.showAdjustmentSection
              ? Colors.grey.shade200
              : widget.primaryColor.withOpacity(0.1),
          foregroundColor: widget.showAdjustmentSection
              ? Colors.grey.shade600
              : widget.primaryColor,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Icon(
          widget.showAdjustmentSection ? Icons.close : Icons.tune,
          size: 18,
        ),
        label: Text(
          widget.showAdjustmentSection ? 'Annuler l\'ajustement' : 'Ajuster la quantité',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildAdjustmentSection() {
    return Container(
      decoration: BoxDecoration(
        color: widget.typeAction.couleur.withOpacity(0.05),
        border: Border(
          top: BorderSide(
            color: widget.typeAction.couleur.withOpacity(0.2),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.tune,
                  color: widget.typeAction.couleur,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Ajustement de la quantité reçue',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: widget.typeAction.couleur,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildTypeToggle(),
                const SizedBox(width: 16),
                Expanded(child: _buildQuantityField()),
              ],
            ),
            const SizedBox(height: 12),
            _buildMotifField(),
            const SizedBox(height: 12),
            _buildAdjustmentPreview(),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeToggle() {
    return Container(
      decoration: BoxDecoration(
        color: widget.typeAction.couleur.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.typeAction.couleur.withOpacity(0.3),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            final newType = widget.typeAction == TypeActionTransfert.ajout
                ? TypeActionTransfert.reduction
                : TypeActionTransfert.ajout;
            widget.onTypeChanged(newType);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.typeAction.icone,
                  color: widget.typeAction.couleur,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  widget.typeAction.nom.toUpperCase(),
                  style: TextStyle(
                    color: widget.typeAction.couleur,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuantityField() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.quantiteController.text.isNotEmpty
              ? widget.typeAction.couleur.withOpacity(0.4)
              : Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.quantiteController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                hintText: 'Quantité',
                hintStyle: TextStyle(color: Colors.grey.shade500),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onChanged: (_) => _notifyChanges(),
            ),
          ),
          Container(
            width: 1,
            height: 24,
            color: Colors.grey.shade300,
          ),
          Container(
            width: 50,
            alignment: Alignment.center,
            child: Text(
              widget.unite,
              style: TextStyle(
                color: widget.typeAction.couleur,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMotifField() {
    final motifs = _getMotifsParType(widget.typeAction);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (motifs.isNotEmpty) ...[
          Text(
            'Motifs suggérés:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: motifs.map((motif) => _buildMotifChip(motif)).toList(),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.motifController.text.isNotEmpty
                  ? widget.typeAction.couleur.withOpacity(0.4)
                  : Colors.grey.shade300,
            ),
          ),
          child: TextField(
            controller: widget.motifController,
            maxLines: 2,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: 'Précisez le motif de l\'ajustement...',
              hintStyle: TextStyle(color: Colors.grey.shade500),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
              prefixIcon: Icon(
                Icons.comment_outlined,
                color: widget.typeAction.couleur.withOpacity(0.7),
                size: 18,
              ),
            ),
            onChanged: (_) => _notifyChanges(),
          ),
        ),
      ],
    );
  }

  Widget _buildMotifChip(String motif) {
    return GestureDetector(
      onTap: () {
        widget.motifController.text = motif;
        _notifyChanges();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: widget.typeAction.couleur.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: widget.typeAction.couleur.withOpacity(0.3),
          ),
        ),
        child: Text(
          motif,
          style: TextStyle(
            fontSize: 11,
            color: widget.typeAction.couleur,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildAdjustmentPreview() {
    final quantiteAjustement = double.tryParse(widget.quantiteController.text) ?? 0;
    final isNegative = _quantiteFinale < 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isNegative
            ? Colors.red.shade50
            : widget.typeAction.couleur.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isNegative
              ? Colors.red.shade200
              : widget.typeAction.couleur.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isNegative ? Icons.warning : Icons.info_outline,
            color: isNegative ? Colors.red : widget.typeAction.couleur,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aperçu de l\'ajustement:',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isNegative ? Colors.red : widget.typeAction.couleur,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.quantiteOriginale.toStringAsFixed(0)} ${widget.typeAction == TypeActionTransfert.ajout ? '+' : '-'} ${quantiteAjustement.toStringAsFixed(0)} = ${_quantiteFinale.toStringAsFixed(0)} ${widget.unite}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isNegative ? Colors.red.shade700 : Colors.grey.shade700,
                  ),
                ),
                if (isNegative)
                  Text(
                    'Attention: Quantité négative!',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.red.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}