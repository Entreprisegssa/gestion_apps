import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelProduitTransfertPhone extends StatefulWidget {
  // Informations du produit
  final String? selectedProduct;
  final List<String> availableProducts;
  final Function(String?) onProductSelected;
  final String unite; // Unité du produit (ex: Kg, L, Pièce, etc.)

  // Contrôleurs pour les champs numériques
  final TextEditingController quantityController;
  final TextEditingController priceController;
  final TextEditingController unitPriceController;

  // Options d'affichage
  final String currency;
  final VoidCallback onDelete;
  final VoidCallback? onChanged;
  final bool
      isPriceReadOnly; // Nouvelle propriété pour contrôler si le prix d'achat est en lecture seule

  const ModelProduitTransfertPhone({
    Key? key,
    required this.selectedProduct,
    required this.availableProducts,
    required this.onProductSelected,
    this.unite = 'Pièce',
    required this.quantityController,
    required this.priceController,
    required this.unitPriceController,
    this.currency = 'CFA',
    required this.onDelete,
    this.onChanged,
    this.isPriceReadOnly =
        false, // Par défaut, le champ n'est pas en lecture seule
  }) : super(key: key);

  @override
  State<ModelProduitTransfertPhone> createState() =>
      _ModelProduitTransfertPhoneState();
}

class _ModelProduitTransfertPhoneState
    extends State<ModelProduitTransfertPhone> {
  // Variable pour l'unité courante (sera mise à jour dynamiquement)
  late String currentUnite;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();

    // Initialiser l'unité courante à partir de la propriété du widget
    currentUnite = widget.unite;

    // Ajouter les écouteurs pour notifier les changements
    widget.quantityController.addListener(_notifyChanges);
    widget.priceController.addListener(_notifyChanges);
    widget.unitPriceController.addListener(_notifyChanges);
  }

  @override
  void didUpdateWidget(ModelProduitTransfertPhone oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Mettre à jour l'unité courante si elle a changé dans le widget parent
    if (oldWidget.unite != widget.unite) {
      setState(() {
        currentUnite = widget.unite;
      });
    }
  }

  @override
  void dispose() {
    // Supprimer les écouteurs pour éviter les fuites de mémoire
    widget.quantityController.removeListener(_notifyChanges);
    widget.priceController.removeListener(_notifyChanges);
    widget.unitPriceController.removeListener(_notifyChanges);
    super.dispose();
  }

  // Notifier le parent des changements
  void _notifyChanges() {
    if (widget.onChanged != null) {
      widget.onChanged!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: Colors.grey.shade400),
      ),
      child: Column(
        children: [
          // Toujours visible : En-tête avec nom du produit et boutons d'action
          _buildHeader(),

          // Contenu étendu visible uniquement si le produit est sélectionné ou _isExpanded est vrai
          if (_isExpanded || widget.selectedProduct != null)
            _buildExpandedContent(),
        ],
      ),
    );
  }

  // Construction de l'en-tête de la carte
  Widget _buildHeader() {
    return GestureDetector(
      // Rend l'en-tête entier cliquable pour étendre/réduire
      onTap: () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white, // Fond orange pour l'en-tête entier
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            topRight: Radius.circular(12),
          ),
        ),
        child: Row(
          children: [
            // Icône du produit
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_basket,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),

            // Nom du produit sélectionné ou texte par défaut
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.selectedProduct ?? 'Sélectionner un produit',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (widget.selectedProduct != null)
                    const Text(
                      'Appuyez pour plus de détails',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                ],
              ),
            ),

            // Icône d'expansion intégrée à l'en-tête et toujours visible
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: Icon(
                _isExpanded ? Icons.expand_less : Icons.expand_more,
                color: Colors.orange,
                size: 24,
              ),
            ),

            const SizedBox(width: 8),

            // Bouton de suppression
            ElevatedButton(
              onPressed: widget.onDelete,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(8),
                elevation: 2,
              ),
              child: const Icon(
                Icons.delete_outline,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Construction du contenu étendu
  Widget _buildExpandedContent() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sélection du produit
          _buildProductSelection(),
          const SizedBox(height: 16),

          // Ligne des prix
          _buildPricesRow(),
        ],
      ),
    );
  }

  // Construction du sélecteur de produit
  Widget _buildProductSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Produit:',
          style: TextStyle(
            fontSize: 14,
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        ChampsSelectionAvecRecherche(
          availableOptions: widget.availableProducts,
          selectedOption: widget.selectedProduct,
          onOptionSelected: (option) {
            widget.onProductSelected(option);
            _notifyChanges();
          },
          hint: 'Sélectionner un produit...',
          searchHint: 'Rechercher un produit...',
          dialogTitle: 'Sélectionner un produit',
          prefixIcon: Icons.shopping_basket,
          prefixIconColor: AppColors.orange,
          borderRadius: BorderRadius.circular(8),
          fillColor: Colors.grey.shade50,
          borderColor: Colors.grey.shade400, // Plus foncé
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          showSuffixIcon: true,
        ),
      ],
    );
  }

  // Construction de la ligne de quantité

  // Construction de la ligne des prix
  Widget _buildPricesRow() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quantité:',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: widget.quantityController,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'Qté',
                          hintStyle:
                              TextStyle(fontSize: 14, color: Colors.grey),
                          border: InputBorder.none,
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                          isDense: true,
                        ),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(8)),
                        border: Border(
                          left: BorderSide(color: Colors.grey.shade400),
                        ),
                      ),
                      height: double.infinity,
                      alignment: Alignment.center,
                      child: Text(
                        currentUnite,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Prix de vente
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Prix de vente:',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: widget.unitPriceController,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'PU',
                          hintStyle:
                              TextStyle(fontSize: 14, color: Colors.grey),
                          border: InputBorder.none,
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                          isDense: true,
                        ),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(8)),
                        border: Border(
                          left: BorderSide(color: Colors.grey.shade400),
                        ),
                      ),
                      height: double.infinity,
                      alignment: Alignment.center,
                      child: Text(
                        widget.currency,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
