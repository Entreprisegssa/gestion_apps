import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/donnees_produits_magasincom2.dart';

import 'package:gestion_apps/variable/couleur.dart';


class WidgetProduitSortiePanier extends StatefulWidget {
  final StockProduitcom2 produit;
  final num quantiteInitiale;
  final Function(StockProduitcom2, num) onQuantityChanged;
  final Function(StockProduitcom2) onRemove;
  final Color? primaryColor;

  const WidgetProduitSortiePanier({
    Key? key,
    required this.produit,
    required this.quantiteInitiale,
    required this.onQuantityChanged,
    required this.onRemove,
    this.primaryColor,
  }) : super(key: key);

  @override
  State<WidgetProduitSortiePanier> createState() =>
      _WidgetProduitSortiePanierState();
}

class _WidgetProduitSortiePanierState extends State<WidgetProduitSortiePanier> {
  late TextEditingController _quantiteController;
  num _quantite = 0;
  bool _hasError = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _quantiteController = TextEditingController();
    _initializeValues();
  }

  @override
  void didUpdateWidget(WidgetProduitSortiePanier oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Si la quantité initiale a changé, mettre à jour
    if (oldWidget.quantiteInitiale != widget.quantiteInitiale) {
      _initializeValues();
    }
  }

  void _initializeValues() {
    _quantite = widget.quantiteInitiale;

    // Supprimer l'ancien listener
    _quantiteController.removeListener(_updateQuantity);

    // Mettre à jour le texte
    _quantiteController.text = _quantite.toString();

    // Ajouter le nouveau listener
    _quantiteController.addListener(_updateQuantity);

    // Vérifier la validité initiale
    _validateQuantity(_quantite);
  }

  void _updateQuantity() {
    if (_quantiteController.text.isNotEmpty) {
      try {
        final newQuantity = num.parse(_quantiteController.text);
        if (newQuantity >= 0 && newQuantity != _quantite) {
          setState(() {
            _quantite = newQuantity;
            _validateQuantity(newQuantity);
          });
          widget.onQuantityChanged(widget.produit, newQuantity);
        }
      } catch (e) {
        setState(() {
          _hasError = true;
          _errorMessage = 'Quantité invalide';
        });
      }
    } else {
      setState(() {
        _quantite = 0;
        _validateQuantity(0);
      });
      widget.onQuantityChanged(widget.produit, 0);
    }
  }

  void _validateQuantity(num quantity) {
    if (quantity <= 0) {
      setState(() {
        _hasError = true;
        _errorMessage = 'La quantité doit être supérieure à 0';
      });
    } else if (quantity > widget.produit.quantiteEnStock) {
      setState(() {
        _hasError = true;
        _errorMessage =
            'Stock insuffisant (max: ${widget.produit.quantiteEnStock})';
      });
    } else {
      setState(() {
        _hasError = false;
        _errorMessage = '';
      });
    }
  }

  void _incrementQuantity() {
    final newQuantity = _quantite + 1;
    if (newQuantity <= widget.produit.quantiteEnStock) {
      _quantiteController.text = newQuantity.toString();
    }
  }

  void _decrementQuantity() {
    if (_quantite > 1) {
      final newQuantity = _quantite - 1;
      _quantiteController.text = newQuantity.toString();
    }
  }

  @override
  void dispose() {
    _quantiteController.removeListener(_updateQuantity);
    _quantiteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = widget.primaryColor ?? AppColors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _hasError ? Colors.red.shade300 : Colors.grey.shade200,
          width: _hasError ? 2 : 1,
        ),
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
          // Première ligne: Nom du produit avec marque
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.produit.nomCompletProduit,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
              ),
              // Badge de stock disponible
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Text(
                  'Stock: ${widget.produit.quantiteEnStock} ${widget.produit.unite}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Deuxième ligne: Contrôles de quantité et bouton supprimer
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Contrôles de quantité
              Row(
                children: [
                  // Bouton décrémentation
                  InkWell(
                    onTap: _decrementQuantity,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Icon(
                        Icons.remove,
                        size: 18,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),

                  // Champ de saisie de quantité
                  Container(
                    width: 80,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: _quantiteController,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color:
                                _hasError ? Colors.red : Colors.grey.shade300,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color:
                                _hasError ? Colors.red : Colors.grey.shade300,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: _hasError ? Colors.red : primaryColor,
                            width: 2,
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.red),
                        ),
                        isDense: true,
                        suffix: Text(
                          widget.produit.unite,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // Bouton incrémentation
                  InkWell(
                    onTap: _incrementQuantity,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: primaryColor.withOpacity(0.3)),
                      ),
                      child: Icon(
                        Icons.add,
                        size: 18,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ],
              ),

              // Bouton de suppression
              InkWell(
                onTap: () => widget.onRemove(widget.produit),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),

          // Message d'erreur si nécessaire
          if (_hasError) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_outlined,
                    size: 16,
                    color: Colors.red.shade600,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Troisième ligne: Informations du produit
          Row(
            children: [
              // Référence
              Expanded(
                child: Text(
                  'Réf: ${widget.produit.idProduit.substring(0, 7)}...',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),

              // Catégorie si disponible
              if (widget.produit.categorieNom != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.produit.categorieNom!,
                    style: TextStyle(
                      fontSize: 12,
                      color: primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),

          // Marque si disponible
          if (widget.produit.marque != null) ...[
            const SizedBox(height: 4),
            Text(
              'Marque: ${widget.produit.marque}',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

