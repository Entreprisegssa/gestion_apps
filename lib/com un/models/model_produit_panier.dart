import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class ModelProduitPanier extends StatefulWidget {
  final ModelProduitVentes produit;
  final Function(ModelProduitVentes, num) onQuantityChanged;
  final Function(ModelProduitVentes) onRemove;

  const ModelProduitPanier({
    Key? key,
    required this.produit,
    required this.onQuantityChanged,
    required this.onRemove,
  }) : super(key: key);

  @override
  State<ModelProduitPanier> createState() => _ModelProduitPanierState();
}

class _ModelProduitPanierState extends State<ModelProduitPanier> {
  // Initialisation directe au lieu d'utiliser late
  TextEditingController _quantiteController = TextEditingController();
  num _quantite = 0;
  num _prixTotal = 0;

  @override
  void initState() {
    super.initState();
    _initializeValues();
  }

  @override
  void didUpdateWidget(ModelProduitPanier oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Si la quantité du produit a changé en dehors de ce widget, mettre à jour
    if (oldWidget.produit.qteProduit != widget.produit.qteProduit ||
        oldWidget.produit.prixTotalProduit != widget.produit.prixTotalProduit) {
      _initializeValues();
    }
  }

  void _initializeValues() {
    _quantite = widget.produit.qteProduit;
    _prixTotal = widget.produit.prixTotalProduit;

    // Supprimer d'abord l'ancien listener s'il existe
    _quantiteController.removeListener(_updateQuantity);

    // Mettre à jour le texte du contrôleur
    _quantiteController.text = _quantite.toString();

    // Ajouter le nouveau listener
    _quantiteController.addListener(_updateQuantity);
  }

  void _updateQuantity() {
    if (_quantiteController.text.isNotEmpty) {
      try {
        final newQuantity = num.parse(_quantiteController.text);
        if (newQuantity >= 0 && newQuantity != _quantite) {
          setState(() {
            _quantite = newQuantity;
            _prixTotal = newQuantity * widget.produit.prixVente;
          });
          widget.onQuantityChanged(widget.produit, newQuantity);
        }
      } catch (e) {
        // Si la conversion échoue, ne rien faire
      }
    }
  }

  void _incrementQuantity() {
    final newQuantity = _quantite + 1;
    _quantiteController.text = newQuantity.toString();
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
    // Ajouter un print pour déboguer
    print(
        "Building ModelProduitPanier: ${widget.produit.nomProduit}, qté: ${widget.produit.qteProduit}");

    // Toujours utiliser le nouveau layout, quelle que soit la taille de l'écran
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _buildNewLayout(),
    );
  }

  // Nouveau layout selon les spécifications
  Widget _buildNewLayout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Première ligne: Nom du produit uniquement
        Text(
          widget.produit.nomProduit,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: AppColors.gris,
          ),
        ),

        const SizedBox(height: 10),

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
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.remove,
                        size: 16, color: AppColors.gris),
                  ),
                ),

                // Champ de saisie de quantité
                Container(
                  width: 70,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  child: TextField(
                    controller: _quantiteController,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      isDense: true,
                      suffix: Text(
                        widget.produit.unite,
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                // Bouton incrémentation
                InkWell(
                  onTap: _incrementQuantity,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                      border:
                          Border.all(color: AppColors.orange.withOpacity(0.3)),
                    ),
                    child: Icon(Icons.add, size: 16, color: AppColors.orange),
                  ),
                ),
              ],
            ),

            // Bouton de suppression
            InkWell(
              onTap: () => widget.onRemove(widget.produit),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.delete_outline,
                    size: 18, color: Colors.red),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Troisième ligne: Les autres informations (référence, prix unitaire, prix total)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Référence
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Réf: ${widget.produit.idProduit.substring(0, 7)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(width: 20),
                Text(
                  'Prix unitaire: ${NumberFormat("#,##0", "fr_FR").format(widget.produit.prixVente)} FCFA',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),

            // Prix unitaire

            const SizedBox(height: 4),

            // Prix total
            Text(
              'Total: ${NumberFormat("#,##0", "fr_FR").format(_prixTotal)} FCFA',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.orange,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
