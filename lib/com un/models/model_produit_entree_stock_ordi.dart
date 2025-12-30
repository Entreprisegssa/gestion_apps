import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelProduitEntreeStockOrdi extends StatefulWidget {
  // Informations du produit
  final String? selectedProduct;
  final List<String> availableProducts;
  final Function(String?) onProductSelected;
  final String unitType; // Unité associée au produit (ex: Kg, L, etc.)

  // Contrôleurs pour quantité et prix
  final TextEditingController qtyController;
  final TextEditingController priceController;
  final String currency;

  // Fonction pour supprimer l'élément
  final VoidCallback onDelete;

  // Fonction optionnelle pour ajouter un nouveau produit
  final VoidCallback? onAddNewProduct;
  
  // Callback pour notifier des changements de prix ou quantité
  final VoidCallback? onChanged;

  const ModelProduitEntreeStockOrdi({
    Key? key,
    required this.selectedProduct,
    required this.availableProducts,
    required this.onProductSelected,
    this.unitType = 'Kg',
    required this.qtyController,
    required this.priceController,
    this.currency = 'CFA',
    required this.onDelete,
    this.onAddNewProduct,
    this.onChanged,
  }) : super(key: key);

  @override
  State<ModelProduitEntreeStockOrdi> createState() => _ModelProduitEntreeStockOrdiState();
}

class _ModelProduitEntreeStockOrdiState extends State<ModelProduitEntreeStockOrdi> {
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
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.zero, // Pas de bords arrondis
        border: Border.all(color: Colors.black54.withOpacity(0.2), width: 1),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                // Sélection du produit (prend le plus d'espace)
                Expanded(
                  flex: 5,
                  child: ChampsSelectionAvecRecherche(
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
                    borderColor: Colors.transparent, // Pas de bordure pour intégration naturelle
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                ),
                
                const SizedBox(width: 12),
                
                // Champ de quantité
                Container(
                  width: 80,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.zero,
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
                    ],
                  ),
                ),
                
                // Unité
                Container(
                  width: 50,
                  height: 46,
                  alignment: Alignment.center,
                  child: Text(
                    widget.unitType,
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                
                const SizedBox(width: 12),
                
                // Champ de prix
                Container(
                  width: 120,
                  height: 46,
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
                    ],
                  ),
                ),
                
                // Devise
                Container(
                  width: 50,
                  height: 46,
                  alignment: Alignment.center,
                  child: Text(
                    widget.currency,
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                
                const SizedBox(width: 12),
              ],
            ),
          ),

          // Bouton de suppression
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: IconButton(
                onPressed: () {
                  widget.onDelete();
                  // Notifier les changements lors de la suppression
                  _notifyChanges();
                },
                icon: const Icon(
                  Icons.close,
                  color: Colors.red,
                  size: 20,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}