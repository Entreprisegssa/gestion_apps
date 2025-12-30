import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class DetailsTransfertTablet extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final VoidCallback onClose;

  const DetailsTransfertTablet({
    Key? key,
    required this.transfert,
    required this.onClose,
  }) : super(key: key);

  @override
  State<DetailsTransfertTablet> createState() => _DetailsTransfertTabletState();
}

class _DetailsTransfertTabletState extends State<DetailsTransfertTablet>
    with SingleTickerProviderStateMixin<DetailsTransfertTablet> {
  // Constantes pour les noms de champs
  static const String CHAMP_ID = 'id';
  static const String CHAMP_ID_TRANSFERT = 'idTransfert';
  static const String CHAMP_DATE_TRANSFERT = 'dateTransfert';
  static const String CHAMP_MAGASIN_SOURCE = 'magasinSourceNom';
  static const String CHAMP_MAGASIN_DESTINATION = 'magasinDestinationNom';
  static const String CHAMP_UTILISATEUR = 'utilisateurNom';
  static const String CHAMP_PRODUITS = 'produits';
  static const String CHAMP_PRODUIT_NOM = 'produitNom';
  static const String CHAMP_PRODUIT_NOM_ALT = 'nomProduit';
  static const String CHAMP_PRODUIT_QTE = 'quantite';
  static const String CHAMP_PRODUIT_PRIX_ACHAT = 'prixAchat';
  static const String CHAMP_PRODUIT_PRIX_VENTE = 'prixVente';

  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    // Débogage: afficher la structure des données
    debugPrint('Données du transfert: ${widget.transfert}');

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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.9,
          child: Transform.translate(
            offset: Offset(
                MediaQuery.of(context).size.width * 0.9 * _animation.value, 0),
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
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    // Préparation des données avec vérification de nullité
    final Timestamp? timestampDate =
        widget.transfert[CHAMP_DATE_TRANSFERT] as Timestamp?;
    final DateTime date = timestampDate?.toDate() ?? DateTime.now();
    final String dateFormatee = DateFormat('dd/MM/yyyy à HH:mm').format(date);

    final String? transfertId =
        widget.transfert[CHAMP_ID_TRANSFERT] as String? ??
            widget.transfert[CHAMP_ID] as String?;

    final String magasinSource =
        widget.transfert[CHAMP_MAGASIN_SOURCE] as String? ?? "Non spécifié";
    final String magasinDestination =
        widget.transfert[CHAMP_MAGASIN_DESTINATION] as String? ??
            "Non spécifié";
    final String utilisateur =
        widget.transfert[CHAMP_UTILISATEUR] as String? ?? "Non spécifié";

    // Récupération sécurisée des produits
    final List<dynamic> produits = widget.transfert[CHAMP_PRODUITS] is List
        ? widget.transfert[CHAMP_PRODUITS] as List<dynamic>
        : <dynamic>[];

    // Calcul des statistiques financières
    double totalPrixAchat = 0;
    double totalPrixVente = 0;

    for (var produit in produits) {
      if (produit is Map<String, dynamic>) {
        // Conversion en types numériques avec sécurité
        final double quantite = _parseDouble(produit[CHAMP_PRODUIT_QTE]);
        final double prixAchat =
            _parseDouble(produit[CHAMP_PRODUIT_PRIX_ACHAT]);
        final double prixVente =
            _parseDouble(produit[CHAMP_PRODUIT_PRIX_VENTE]);

        totalPrixAchat += prixAchat * quantite;
        totalPrixVente += prixVente * quantite;
      }
    }

    final double marge = totalPrixVente - totalPrixAchat;
    final String pourcentageMarge = totalPrixAchat > 0
        ? (marge / totalPrixAchat * 100).toStringAsFixed(1)
        : '0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête avec titre et bouton de fermeture
        Container(
          color: AppColors.vert,
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Détails du transfert',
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

        // Contenu principal
        Expanded(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec les informations générales
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ID et date
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Transfert #${transfertId ?? "nouveau"}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              dateFormatee,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Magasins source et destination
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Magasin source',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    magasinSource,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward, color: Colors.grey),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Magasin destination',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    magasinDestination,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Utilisateur
                        Row(
                          children: [
                            Text(
                              'Réalisé par: ',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              utilisateur,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Statistiques en cartes
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          Icons.inventory_2_outlined,
                          '${produits.length}',
                          'Articles',
                          Colors.blue.shade700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildStatCard(
                          Icons.monetization_on_outlined,
                          '${_formatNumber(totalPrixAchat)} CFA',
                          'Valeur',
                          AppColors.orange,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildStatCard(
                          Icons.trending_up,
                          '$pourcentageMarge%',
                          'Marge',
                          AppColors.vert,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Titre de la liste des produits
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Articles transférés',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${produits.length} produit${produits.length > 1 ? "s" : ""}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // En-tête du tableau
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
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
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            'Qté',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Prix achat',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Total',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Liste des produits
                  Container(
                    constraints: const BoxConstraints(
                      maxHeight: 300,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(8),
                        bottomRight: Radius.circular(8),
                      ),
                    ),
                    child: produits.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Text(
                                'Aucun produit dans ce transfert',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: produits.length,
                            itemBuilder: (context, index) {
                              final produit = produits[index];

                              // Extraire les données du produit avec sécurité
                              final String nomProduit = _getProduitNom(produit);
                              final double quantite =
                                  _parseDouble(produit[CHAMP_PRODUIT_QTE]);
                              final double prixAchat = _parseDouble(
                                  produit[CHAMP_PRODUIT_PRIX_ACHAT]);
                              final double totalProduit = prixAchat * quantite;

                              // Fond alterné pour une meilleure lisibilité
                              final Color couleurFond = index % 2 == 0
                                  ? Colors.white
                                  : Colors.grey.shade50;

                              return Container(
                                color: couleurFond,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        nomProduit,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Text(
                                        quantite % 1 == 0
                                            ? quantite.toInt().toString()
                                            : quantite.toString(),
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${_formatNumber(prixAchat)} CFA',
                                        textAlign: TextAlign.right,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${_formatNumber(totalProduit)} CFA',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),

                  const SizedBox(height: 20),

                  // Récapitulatif financier
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        )
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildFinancialRow(
                          'Prix d\'achat total',
                          '${_formatNumber(totalPrixAchat)} CFA',
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Divider(color: Colors.grey.shade200),
                        ),
                        _buildFinancialRow(
                          'Prix de vente potentiel',
                          '${_formatNumber(totalPrixVente)} CFA',
                          valueColor: AppColors.vert,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Divider(color: Colors.grey.shade200),
                        ),
                        _buildFinancialRow(
                          'Marge potentielle',
                          '${_formatNumber(marge)} CFA',
                          valueColor: AppColors.orange,
                          isBold: true,
                          percentage: '$pourcentageMarge%',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Total du transfert
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.orange.shade200,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total du transfert:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${_formatNumber(totalPrixAchat)} CFA',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.deepOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Carte de statistique
  Widget _buildStatCard(
      IconData icon, String title, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // Ligne de récapitulatif financier
  Widget _buildFinancialRow(
    String label,
    String value, {
    Color? valueColor,
    bool isBold = false,
    String? percentage,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Row(
          children: [
            Text(
              value,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: valueColor,
                fontSize: isBold ? 16 : 14,
              ),
            ),
            if (percentage != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  percentage,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // Méthodes utilitaires pour traiter les données de manière sécurisée

  // Convertit une valeur en double de manière sécurisée
  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;

    if (value is int) return value.toDouble();
    if (value is double) return value;

    // Si c'est une chaîne, essayer de la convertir
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }

    // Si tout le reste échoue, retourner 0
    return 0.0;
  }

  // Obtient le nom du produit de manière sécurisée
  String _getProduitNom(dynamic produit) {
    if (produit is! Map) return 'Produit inconnu';

    // Essayer plusieurs champs possibles pour le nom
    final String? nom1 = produit[CHAMP_PRODUIT_NOM] as String?;
    if (nom1 != null && nom1.isNotEmpty) return nom1;

    final String? nom2 = produit[CHAMP_PRODUIT_NOM_ALT] as String?;
    if (nom2 != null && nom2.isNotEmpty) return nom2;

    // Si rien n'est trouvé, retourner une valeur par défaut
    return 'Produit inconnu';
  }

  // Formate un nombre pour l'affichage
  String _formatNumber(double value) {
    // Si le nombre est entier, ne pas afficher de décimales
    if (value.toInt() == value) {
      return NumberFormat("#,###", "fr_FR").format(value.toInt());
    }

    // Sinon, afficher avec 2 décimales
    return NumberFormat("#,##0.00", "fr_FR").format(value);
  }
}
