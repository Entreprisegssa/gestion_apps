import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
// import 'package:gestion_apps/data/class_et_paramtre_yedie.dart'; // Remove this import if only TypeAjustement is needed from class_ajustement_yedie.dart
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_ajustement_yedie.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_ajustement_yedie.dart' as AjustementClasses;

class ModelAjustementStockResponsive extends StatefulWidget {
  // Informations du produit
  final String? selectedProduct;
  final List<String> availableProducts;
  final Function(String?) onProductSelected;
  final String unitType;
  final num currentStock;
  final bool isAlreadyAdjusted; // NOUVEAU : indique si déjà ajusté

  // Contrôleurs
  final TextEditingController qtyController;
  final TextEditingController motifController;

  // Type d'ajustement
  final TypeAjustement typeAjustement;
  final Function(TypeAjustement) onTypeChanged;

  // Actions
  final VoidCallback onDelete;
  final VoidCallback? onChanged;

  // Style
  final Color primaryColor;
  final bool showPreview;

  ModelAjustementStockResponsive({
    Key? key,
    required this.selectedProduct,
    required this.availableProducts,
    required this.onProductSelected,
    this.unitType = 'Pièce',
    this.currentStock = 0,
    this.isAlreadyAdjusted = false,
    required this.qtyController,
    required this.motifController,
    this.typeAjustement = TypeAjustement.ajout,
    required this.onTypeChanged,
    required this.onDelete,
    this.onChanged,
    Color? primaryColor,
    this.showPreview = true,
  })  : primaryColor = primaryColor ?? AppColors.orange,
        super(key: key);

  @override
  State<ModelAjustementStockResponsive> createState() =>
      _ModelAjustementStockResponsiveState();
}

class _ModelAjustementStockResponsiveState
    extends State<ModelAjustementStockResponsive>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<Color?> _colorAnimation;

  bool _isHovered = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _setupListeners();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.02,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _colorAnimation = ColorTween(
      begin: Colors.transparent,
      end: widget.primaryColor.withOpacity(0.05),
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  void _setupListeners() {
    widget.qtyController.addListener(_notifyChanges);
    widget.motifController.addListener(_notifyChanges);
  }

  @override
  void dispose() {
    widget.qtyController.removeListener(_notifyChanges);
    widget.motifController.removeListener(_notifyChanges);
    _animationController.dispose();
    super.dispose();
  }

  void _notifyChanges() {
    if (widget.onChanged != null) {
      widget.onChanged!();
    }
    setState(() {}); // Pour mettre à jour l'état visuel
  }

  void _onHover(bool hovering) {
    setState(() {
      _isHovered = hovering;
    });

    if (hovering) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }

  // Calculer le stock résultant
  num get _stockResultant {
    if (widget.selectedProduct == null || widget.qtyController.text.isEmpty) {
      return widget.currentStock;
    }

    final quantiteAjustement = num.tryParse(widget.qtyController.text) ?? 0;

    return AjustementClasses.AjustementStockYedie.calculerQuantiteApres(
      quantiteAvant: widget.currentStock,
      quantiteAjustee: quantiteAjustement,
      typeAjustement: widget.typeAjustement,
    );
  }

  // Vérifier si l'ajustement est valide
  bool get _isValidAjustement {
    final quantiteAjustement = num.tryParse(widget.qtyController.text) ?? 0;
    final stockResultant = _stockResultant;

    return widget.selectedProduct != null &&
        quantiteAjustement > 0 &&
        widget.motifController.text.trim().isNotEmpty &&
        stockResultant >= 0;
  }

  // Déterminer si on est sur mobile
  bool get _isMobile => MediaQuery.of(context).size.width < 768;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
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
              child: _isMobile ? _buildMobileLayout() : _buildDesktopLayout(),
            ),
          ),
        );
      },
    );
  }

  Color _getBorderColor() {
    if (_isValidAjustement) {
      return widget.primaryColor.withOpacity(0.6);
    } else if (widget.isAlreadyAdjusted) {
      return Colors.orange.withOpacity(0.5);
    } else if (_isHovered || _isFocused) {
      return widget.primaryColor.withOpacity(0.3);
    } else {
      return Colors.grey.shade200;
    }
  }

  double _getBorderWidth() {
    return (_isValidAjustement || widget.isAlreadyAdjusted) ? 2.0 : 1.0;
  }

  Color _getShadowColor() {
    if (_isValidAjustement) {
      return widget.primaryColor.withOpacity(0.2);
    } else if (widget.isAlreadyAdjusted) {
      return Colors.orange.withOpacity(0.15);
    } else {
      return Colors.black.withOpacity(0.08);
    }
  }

  Widget _buildDesktopLayout() {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // En-tête avec statut
              _buildHeader(),

              const SizedBox(height: 16),

              // Ligne principale
              Row(
                children: [
                  // Sélection produit
                  Expanded(
                    flex: 3,
                    child: _buildProductSelector(),
                  ),

                  const SizedBox(width: 16),

                  // Toggle type
                  _buildTypeToggle(),

                  const SizedBox(width: 16),

                  // Quantité
                  _buildQuantityField(),
                ],
              ),

              const SizedBox(height: 12),

              // Motif
              _buildMotifField(),

              // Aperçu si activé
              if (widget.showPreview) ...[
                const SizedBox(height: 12),
                _buildSimplePreview(),
              ],
            ],
          ),
        ),

        // Bouton suppression
        _buildDeleteButton(),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // En-tête avec statut
              _buildHeader(),

              const SizedBox(height: 12),

              // Sélection produit
              _buildProductSelector(),

              const SizedBox(height: 12),

              // Ligne type + quantité
              Row(
                children: [
                  _buildTypeToggle(),
                  const SizedBox(width: 12),
                  Expanded(child: _buildQuantityField()),
                ],
              ),

              const SizedBox(height: 12),

              // Motif
              _buildMotifField(),

              // Aperçu mobile
              if (widget.showPreview) ...[
                const SizedBox(height: 12),
                _buildSimplePreview(),
              ],
            ],
          ),
        ),

        // Bouton suppression mobile
        _buildDeleteButtonMobile(),
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        // Icône de statut
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            _getStatusIcon(),
            color: _getStatusColor(),
            size: 18,
          ),
        ),

        const SizedBox(width: 12),

        // Texte de statut
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getStatusText(),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: _getStatusColor(),
                ),
              ),
              if (widget.isAlreadyAdjusted)
                Text(
                  'Ce produit a déjà été ajusté',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.orange.shade600,
                  ),
                ),
            ],
          ),
        ),

        // Badge état
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _getStatusColor().withOpacity(0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _getStatusColor(),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _getStatusBadge(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _getStatusColor(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductSelector() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: widget.selectedProduct != null
            ? widget.primaryColor.withOpacity(0.05)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.selectedProduct != null
              ? widget.primaryColor.withOpacity(0.3)
              : Colors.grey.shade300,
        ),
      ),
      child: ChampsSelectionAvecRecherche(
        availableOptions: widget.availableProducts,
        selectedOption: widget.selectedProduct,
        onOptionSelected: (option) {
          widget.onProductSelected(option);
          _notifyChanges();
        },
        hint: 'Sélectionner un produit',
        searchHint: 'Rechercher...',
        dialogTitle: 'Choisir un produit',
        prefixIcon: Icons.inventory_2_outlined,
        prefixIconColor: widget.primaryColor,
        borderRadius: BorderRadius.circular(12),
        fillColor: Colors.transparent,
        borderColor: Colors.transparent,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Widget _buildTypeToggle() {
    return Container(
      width: _isMobile ? 100 : 120,
      height: 48,
      decoration: BoxDecoration(
        color: widget.typeAjustement.couleur.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.typeAjustement.couleur.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            final newType = widget.typeAjustement == TypeAjustement.ajout
                ? TypeAjustement.retrait
                : TypeAjustement.ajout;
            widget.onTypeChanged(newType);
            _notifyChanges();
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.typeAjustement.icone,
                color: widget.typeAjustement.couleur,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                widget.typeAjustement.nom.toUpperCase(),
                style: TextStyle(
                  color: widget.typeAjustement.couleur,
                  fontWeight: FontWeight.bold,
                  fontSize: _isMobile ? 11 : 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuantityField() {
    return Container(
      width: _isMobile ? null : 140,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.qtyController.text.isNotEmpty
              ? widget.primaryColor.withOpacity(0.3)
              : Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          // Champ quantité
          Expanded(
            child: TextField(
              controller: widget.qtyController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              onTap: () => setState(() => _isFocused = true),
              onEditingComplete: () => setState(() => _isFocused = false),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              decoration: InputDecoration(
                hintText: 'Qté',
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ),

          // Séparateur
          Container(
            width: 1,
            height: 24,
            color: Colors.grey.shade300,
          ),

          // Unité
          Container(
            width: 45,
            alignment: Alignment.center,
            child: Text(
              widget.unitType,
              style: TextStyle(
                color: widget.primaryColor,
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
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.motifController.text.isNotEmpty
              ? widget.primaryColor.withOpacity(0.3)
              : Colors.grey.shade300,
        ),
      ),
      child: TextField(
        controller: widget.motifController,
        onTap: () => setState(() => _isFocused = true),
        onEditingComplete: () => setState(() => _isFocused = false),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
        decoration: InputDecoration(
          hintText: 'Motif de l\'ajustement',
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          prefixIcon: Icon(
            Icons.comment_outlined,
            size: 18,
            color: widget.primaryColor.withOpacity(0.7),
          ),
        ),
      ),
    );
  }

  Widget _buildSimplePreview() {
    if (widget.selectedProduct == null) {
      return const SizedBox.shrink();
    }

    final stockResultant = _stockResultant;
    final isNegative = stockResultant < 0;
    final quantiteAjustement = num.tryParse(widget.qtyController.text) ?? 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isNegative
            ? Colors.red.shade50
            : widget.typeAjustement.couleur.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isNegative
              ? Colors.red.shade200
              : widget.typeAjustement.couleur.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          // Icône de statut
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: (isNegative ? Colors.red : widget.typeAjustement.couleur)
                  .withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isNegative ? Icons.warning : Icons.trending_flat,
              color: isNegative ? Colors.red : widget.typeAjustement.couleur,
              size: 16,
            ),
          ),

          const SizedBox(width: 12),

          // Informations
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stock actuel: ${widget.currentStock.toStringAsFixed(0)} ${widget.unitType}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (quantiteAjustement > 0) ...[
                  Text(
                    '${widget.typeAjustement.nom}: ${quantiteAjustement.toStringAsFixed(0)} ${widget.unitType}',
                    style: TextStyle(
                      fontSize: 11,
                      color: widget.typeAjustement.couleur,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Résultat
          if (quantiteAjustement > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (isNegative ? Colors.red : widget.typeAjustement.couleur)
                    .withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '→ ${stockResultant.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color:
                      isNegative ? Colors.red : widget.typeAjustement.couleur,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDeleteButton() {
    return Positioned(
      top: 12,
      right: 12,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.red.withOpacity(0.2),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              widget.onDelete();
              _notifyChanges();
            },
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(
                Icons.close,
                color: Colors.red,
                size: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteButtonMobile() {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              widget.onDelete();
              _notifyChanges();
            },
            child: const Padding(
              padding: EdgeInsets.all(10),
              child: Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===== MÉTHODES UTILITAIRES =====

  Color _getStatusColor() {
    if (_isValidAjustement) {
      return Colors.green;
    } else if (widget.isAlreadyAdjusted) {
      return Colors.orange;
    } else if (widget.selectedProduct != null) {
      return widget.primaryColor;
    } else {
      return Colors.grey;
    }
  }

  IconData _getStatusIcon() {
    if (_isValidAjustement) {
      return Icons.check_circle_outline;
    } else if (widget.isAlreadyAdjusted) {
      return Icons.warning_amber_outlined;
    } else if (widget.selectedProduct != null) {
      return Icons.edit_outlined;
    } else {
      return Icons.radio_button_unchecked;
    }
  }

  String _getStatusText() {
    if (_isValidAjustement) {
      return 'Ajustement valide';
    } else if (widget.isAlreadyAdjusted) {
      return 'Produit déjà ajusté';
    } else if (widget.selectedProduct != null) {
      return 'Configuration en cours';
    } else {
      return 'Aucun produit sélectionné';
    }
  }

  String _getStatusBadge() {
    if (_isValidAjustement) {
      return 'PRÊT';
    } else if (widget.isAlreadyAdjusted) {
      return 'AJUSTÉ';
    } else if (widget.selectedProduct != null) {
      return 'EN COURS';
    } else {
      return 'VIDE';
    }
  }
}

// ===== CLASSE HELPER SIMPLIFIÉE =====
class AjustementItemSimple {
  String? selectedProduct;
  String unitType;
  num currentStock;
  TypeAjustement typeAjustement;
  bool isAlreadyAdjusted;
  final TextEditingController qtyController;
  final TextEditingController motifController;

  // AJOUT DES CHAMPS MAGASIN
  String? idMagasin;
  String? nomMagasin;

  AjustementItemSimple({
    this.selectedProduct,
    this.unitType = 'Pièce',
    this.currentStock = 0,
    this.typeAjustement = TypeAjustement.ajout,
    this.isAlreadyAdjusted = false,
    required this.qtyController,
    required this.motifController,
    this.idMagasin,
    this.nomMagasin,
  });

  // Calculer le stock résultant
  num get stockResultant {
    final quantiteAjustement = num.tryParse(qtyController.text) ?? 0;

    return AjustementClasses.AjustementStockYedie.calculerQuantiteApres(
      quantiteAvant: currentStock,
      quantiteAjustee: quantiteAjustement,
      typeAjustement: typeAjustement,
    );
  }

  // Vérifier la validité
  bool get isValid {
    final quantiteAjustement = num.tryParse(qtyController.text) ?? 0;

    return selectedProduct != null &&
        quantiteAjustement > 0 &&
        motifController.text.trim().isNotEmpty &&
        stockResultant >= 0;
  }

  bool get hasMagasin {
    return idMagasin != null &&
        idMagasin!.isNotEmpty &&
        nomMagasin != null &&
        nomMagasin!.isNotEmpty;
  }

  // Définir le magasin
  void setMagasin(String idMagasin, String nomMagasin) {
    this.idMagasin = idMagasin;
    this.nomMagasin = nomMagasin;
  }

  // Nettoyer les ressources
  void dispose() {
    qtyController.dispose();
    motifController.dispose();
  }

  // Créer la map pour l'ajustement consolidé
  Map<String, dynamic>? toAjustementMap({
    required String idProduit,
    String? marque,
    String? modele,
    String? categorieNom,
    String? imageUrl,
    String? description,
  }) {
    if (!isValid) return null;

    // Validation magasin
    if (!hasMagasin) {
      throw Exception('Informations du magasin manquantes pour l\'ajustement');
    }

    final quantiteAjustement = num.tryParse(qtyController.text) ?? 0;

    return AjustementClasses.AjustementStockYedie.creerMapProduitAjuste(
      idProduit: idProduit,
      nomProduit: selectedProduct!,
      unite: unitType,
      quantiteAvant: currentStock,
      quantiteAjustee: quantiteAjustement,
      typeAjustement: typeAjustement,
      motifAjustement: motifController.text.trim(),
      marque: marque,
      modele: modele,
      categorieNom: categorieNom,
      imageUrl: imageUrl,
      description: description,
      idMagasin: idMagasin!, // ✅ CORRECTION
      nomMagasin: nomMagasin!, // ✅ CORRECTION
    );
  }
}

// ===== EXTENSION POUR MOTIFS SIMPLIFIÉS =====
extension MotifsAjustementSimples on String {
  static const List<String> motifsRapides = [
    'Inventaire physique',
    'Correction d\'erreur',
    'Produit endommagé',
    'Vol/Perte',
    'Retour client',
    'Ajustement stock',
  ];

  static List<String> getMotifsParType(TypeAjustement type) {
    switch (type) {
      case TypeAjustement.ajout:
        return [
          'Inventaire physique',
          'Correction d\'erreur',
          'Retour client',
          'Retour fournisseur',
        ];
      case TypeAjustement.retrait:
        return [
          'Inventaire physique',
          'Produit endommagé',
          'Vol/Perte',
          'Don/Échantillon',
        ];
    }
  }
}
