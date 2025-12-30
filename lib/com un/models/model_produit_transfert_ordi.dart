import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelProduitTransfertOrdi extends StatefulWidget {
  // Informations du produit
  final String? selectedProduct;
  final List<String> availableProducts;
  final Function(String?) onProductSelected;
  final TextEditingController quantityController;
  final TextEditingController priceController;
  final TextEditingController unitPriceController;
  final String unite;
  final String currency;
  final bool isPriceReadOnly;
  final VoidCallback onDelete;
  final VoidCallback
      onChanged; // Nouvelle propriété pour contrôler si le prix d'achat est en lecture seule

  const ModelProduitTransfertOrdi({
    Key? key,
    this.selectedProduct,
    required this.availableProducts,
    required this.onProductSelected,
    required this.quantityController,
    required this.priceController,
    required this.unitPriceController,
    required this.unite,
    required this.currency,
    this.isPriceReadOnly = false,
    required this.onDelete,
    required this.onChanged,
  }) : super(key: key);

  @override
  State<ModelProduitTransfertOrdi> createState() =>
      _ModelProduitTransfertOrdiState();
}

class _ModelProduitTransfertOrdiState extends State<ModelProduitTransfertOrdi> {
  // Variable pour l'unité courante (sera mise à jour dynamiquement)
  late String currentUnite;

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
  void didUpdateWidget(ModelProduitTransfertOrdi oldWidget) {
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
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.withOpacity(0.2)),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.center, // Centrer tous les widgets verticalement
        children: [
          // Bouton de suppression (X)
          SizedBox(
            width: 40,
            child: IconButton(
              onPressed: () {
                widget.onDelete();
                _notifyChanges();
              },
              icon: const Icon(Icons.close, color: Colors.orange, size: 20),
              padding: EdgeInsets.zero,
            ),
          ),

          // Sélecteur de produit avec recherche
          Expanded(
            flex: 3,
            child: Container(
              height: 50, // Hauteur fixe pour tous les champs
              alignment: Alignment.center, // Centrer le contenu
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey.withOpacity(0.2)),
                ),
              ),
              child: ChampsSelectionAvecRecherche(
                availableOptions: widget.availableProducts,
                selectedOption: widget.selectedProduct,
                onOptionSelected: (option) {
                  widget.onProductSelected(option);
                  _notifyChanges();
                },
                hint: 'Sélectionner un..',
                searchHint: 'Rechercher un produit...',
                dialogTitle: 'Sélectionner un produit',
                prefixIcon: Icons.shopping_basket,
                prefixIconColor: AppColors.orange,
                borderRadius: BorderRadius.zero,
                fillColor: Colors.white,
                borderColor: Colors.transparent,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
                showSuffixIcon:
                    true, // Afficher l'icône de flèche pour indiquer une liste déroulante
              ),
            ),
          ),

          // Champ quantité avec l'unité comme suffixe
          Expanded(
            flex: 3,
            child: Container(
              height: 50, // Hauteur fixe
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center, // Centrer
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: Colors.grey.withOpacity(0.2)),
                ),
              ),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.center, // Centrer horizontalement
                children: [
                  // Champ de quantité
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: widget.quantityController,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Quantité',
                        hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                            vertical: 15), // Ajuster pour centrer
                        isDense: true, // Réduire la densité
                      ),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  // Unité comme suffixe - utiliser currentUnite au lieu de widget.unite
                  Expanded(
                    flex: 3,
                    child: Text(
                      currentUnite,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Champ prix d'achat avec devise - Maintenant en lecture seule si isPriceReadOnly est true
          // Expanded(
          //   flex: 2,
          //   child: Container(
          //     height: 50, // Hauteur fixe
          //     padding: const EdgeInsets.symmetric(horizontal: 4),
          //     alignment: Alignment.center, // Centrer
          //     decoration: BoxDecoration(
          //       border: Border(
          //         right: BorderSide(color: Colors.grey.withOpacity(0.2)),
          //       ),
          //       // Ajouter une couleur de fond pour indiquer la lecture seule
          //       color: widget.isPriceReadOnly
          //           ? Colors.grey.shade100
          //           : Colors.white,
          //     ),
          //     child: Row(
          //       mainAxisAlignment:
          //           MainAxisAlignment.center, // Centrer horizontalement
          //       children: [
          //         // Champ de prix
          //         Expanded(
          //           flex: 2,
          //           child: TextField(
          //             controller: widget.priceController,
          //             textAlign: TextAlign.center,
          //             keyboardType: TextInputType.number,
          //             readOnly: widget
          //                 .isPriceReadOnly, // Utiliser la propriété pour rendre le champ en lecture seule
          //             decoration: const InputDecoration(
          //               hintText: 'Prix',
          //               hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
          //               border: InputBorder.none,
          //               contentPadding: EdgeInsets.symmetric(
          //                   vertical: 15), // Ajuster pour centrer
          //               isDense: true, // Réduire la densité
          //             ),
          //             style: TextStyle(
          //               fontSize: 14,
          //               // Changer la couleur du texte pour indiquer la lecture seule
          //               color: widget.isPriceReadOnly
          //                   ? Colors.grey.shade800
          //                   : Colors.black,
          //             ),
          //           ),
          //         ),
          //         // Devise comme suffixe
          //         Expanded(
          //           flex: 1,
          //           child: Text(
          //             widget.currency,
          //             style: const TextStyle(
          //               fontSize: 14,
          //               color: Colors.green,
          //               fontWeight: FontWeight.bold,
          //             ),
          //             textAlign: TextAlign.center,
          //           ),
          //         ),
          //       ],
          //     ),
          //   ),
          // ),

          // Champ prix unitaire de vente avec devise
          Expanded(
            flex: 2,
            child: Container(
              height: 50, // Hauteur fixe
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center, // Centrer
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.center, // Centrer horizontalement
                children: [
                  // Champ de prix de vente
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: widget.unitPriceController,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'PU vente',
                        hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                            vertical: 15), // Ajuster pour centrer
                        isDense: true, // Réduire la densité
                      ),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  // Devise comme suffixe
                  Expanded(
                    flex: 1,
                    child: Text(
                      widget.currency,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
