import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class EcranDetailsBonTablet extends StatefulWidget {
  final EntreeEnStock entreeStock;
  final VoidCallback onClose;

  const EcranDetailsBonTablet({
    Key? key,
    required this.entreeStock,
    required this.onClose,
  }) : super(key: key);

  @override
  State<EcranDetailsBonTablet> createState() => _EcranDetailsBonTabletState();
}

class _EcranDetailsBonTabletState extends State<EcranDetailsBonTablet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    // Configuration de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    // Démarrer l'animation
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      // Appeler le callback de fermeture pour enlever l'overlay
      widget.onClose();
    });
  }

  // Formater la date pour l'affichage
  String _formatDate(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy').format(dateTime);
  }

  // Calculer le total d'un bon
  num _calculateTotal(List<ModelProduitBon> produits) {
    num total = 0;
    for (var produit in produits) {
      total += produit.prixAchat * produit.qte;
    }
    return total;
  }

  // Widget helper pour afficher une ligne d'information
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 200,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.gris),
            ),
          ),
        ],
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
          width: MediaQuery.of(context).size.width * 0.95,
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
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.blanc,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec titre et bouton de fermeture
            Container(
              color: AppColors.gris.withOpacity(0.8),
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Bon d\'entrée n° ${widget.entreeStock.numBon}',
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
            ),

            // Contenu avec les détails du bon
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // En-tête avec informations générales
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.vert.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.vert.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.receipt_outlined,
                                color: AppColors.vert,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  "Informations du bon",
                                  style: TextStyle(
                                    color: AppColors.vert,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Informations du bon
                          _buildInfoRow(
                              'Fournisseur:', widget.entreeStock.fournisseur),
                          _buildInfoRow(
                              'Date de livraison:',
                              _formatDate(
                                  widget.entreeStock.dateLivraison.toDate())),
                          _buildInfoRow('Nombre de produits:',
                              '${widget.entreeStock.produits.length}'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Liste des produits
                    const Text(
                      'Produits du bon:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Table des produits
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          // En-tête de la table
                          Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 16),
                            decoration: BoxDecoration(
                              color: AppColors.vert.withOpacity(0.1),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(8),
                                topRight: Radius.circular(8),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Produit',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    'Qté',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    'Unité',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Prix',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Total',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gris,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Corps de la table
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: widget.entreeStock.produits.length,
                            separatorBuilder: (context, index) => Divider(
                              height: 1,
                              color: Colors.grey.shade300,
                            ),
                            itemBuilder: (context, index) {
                              final produit =
                                  widget.entreeStock.produits[index];
                              final total = produit.prixAchat * produit.qte;

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        produit.nom,
                                        style: TextStyle(
                                          color: AppColors.gris,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        produit.qte.toString(),
                                        style: TextStyle(
                                          color: AppColors.gris,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        produit.unite,
                                        style: TextStyle(
                                          color: AppColors.gris,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${produit.prixAchat} FCFA',
                                        style: TextStyle(
                                          color: AppColors.gris,
                                        ),
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${total} FCFA',
                                        style: TextStyle(
                                          color: AppColors.gris,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                          // Total du bon
                          Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 16, horizontal: 16),
                            decoration: BoxDecoration(
                              color: AppColors.orange.withOpacity(0.1),
                              borderRadius: const BorderRadius.only(
                                bottomLeft: Radius.circular(8),
                                bottomRight: Radius.circular(8),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Spacer(flex: 6),
                                Expanded(
                                  flex: 4,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'TOTAL:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.gris,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        '${_calculateTotal(widget.entreeStock.produits)} FCFA',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.orange,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bouton de fermeture en bas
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
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _closePanel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.vert,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'FERMER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
