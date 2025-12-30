import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/formulaire_entree_en_stock_ordi_tablet.dart';
import 'package:gestion_apps/variable/couleur.dart';

class FormulaireEntreeEnStockTablet extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  final Function(EntreeEnStock) onBonCreated;

  const FormulaireEntreeEnStockTablet({
    super.key,
    required this.onBonCreated,
    required this.userData,
    required this.magasinId,
  });

  @override
  State<FormulaireEntreeEnStockTablet> createState() =>
      _FormulaireEntreeEnStockTabletState();
}

class _FormulaireEntreeEnStockTabletState
    extends State<FormulaireEntreeEnStockTablet> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FORMULAIRE D\'ENTRÉE EN STOCK',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.vert,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      backgroundColor: AppColors.blanc,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Expanded(
              child: FormulaireEntreeStockOrdi(
                onBonCreated: widget.onBonCreated,
                magasinId: widget.magasinId,
                userData: widget.userData,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
