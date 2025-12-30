import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelProduitEntreeStockPhone extends StatefulWidget {
  // Pour la sélection du produit
  final String? selectedProduct;
  final List<String> availableProducts;
  final Function(String?) onProductSelected;
  final VoidCallback? onAddNewProduct;

  // Pour les champs de saisie
  final TextEditingController qtyController;
  final String unitType;
  final TextEditingController priceController;
  final String currency;

  // Pour la suppression
  final VoidCallback onDelete;

  // Callback pour notifier des changements de prix ou quantité
  final VoidCallback? onChanged;

  const ModelProduitEntreeStockPhone({
    Key? key,
    required this.selectedProduct,
    required this.availableProducts,
    required this.onProductSelected,
    this.onAddNewProduct,
    required this.qtyController,
    this.unitType = 'Kg',
    required this.priceController,
    this.currency = 'CFA',
    required this.onDelete,
    this.onChanged,
  }) : super(key: key);

  @override
  State<ModelProduitEntreeStockPhone> createState() =>
      _ModelProduitEntreeStockPhoneState();
}

class _ModelProduitEntreeStockPhoneState
    extends State<ModelProduitEntreeStockPhone> {
  @override
  void initState() {
    super.initState();

    // Ajouter les écouteurs pour le recalcul du total
    widget.qtyController.addListener(_notifyChanges);
    widget.priceController.addListener(_notifyChanges);
  }

  @override
  void dispose() {
    // Supprimer les écouteurs pour éviter les fuites de mémoire
    widget.qtyController.removeListener(_notifyChanges);
    widget.priceController.removeListener(_notifyChanges);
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
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sélection du produit
                ChampsSelectionAvecRecherche(
                  availableOptions: widget.availableProducts,
                  selectedOption: widget.selectedProduct,
                  onOptionSelected: (option) {
                    widget.onProductSelected(option);
                    // Notifier les changements lors de la sélection d'un produit
                    _notifyChanges();
                  },
                  onAddNewOption: widget.onAddNewProduct,
                  hint: 'Sélectionner un produit',
                  searchHint: 'Rechercher un produit...',
                  dialogTitle: 'Sélectionner un produit',
                  prefixIcon: Icons.shopping_basket,
                  prefixIconColor: AppColors.orange,
                  suffixIcon: Icons.add,
                  suffixIconColor: AppColors.orange,
                  showSuffixIcon: false,
                  borderRadius: BorderRadius.zero,
                  fillColor: Colors.white,
                  borderColor: Colors
                      .transparent, // Pas de bordure pour intégration naturelle
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                ),

                const SizedBox(height: 16),

                // Quantité avec unité
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: widget.qtyController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            hintText: 'Qté',
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          widget.unitType,
                          style: const TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Prix avec devise
                Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: widget.priceController,
                          readOnly: true,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            hintText: 'Prix achat',
                            hintStyle: TextStyle(color: Colors.grey),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          widget.currency,
                          style: const TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bouton de suppression
          Positioned(
            top: 8,
            right: 8,
            child: InkWell(
              onTap: () {
                widget.onDelete();
                // Notifier les changements lors de la suppression
                _notifyChanges();
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                child: const Icon(
                  Icons.close,
                  color: Colors.red,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
