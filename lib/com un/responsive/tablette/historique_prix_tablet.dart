import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class HistoriquePrixTablet extends StatefulWidget {
  final VoidCallback onClose;
  final String? produitInitial; // Paramètre pour pré-sélectionner un produit

  const HistoriquePrixTablet({
    Key? key,
    required this.onClose,
    this.produitInitial, // Paramètre optionnel
  }) : super(key: key);

  @override
  State<HistoriquePrixTablet> createState() => _HistoriquePrixTabletState();
}

class _HistoriquePrixTabletState extends State<HistoriquePrixTablet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Variables d'état
  String? _selectedProduit;
  List<Map<String, dynamic>> _historiquePrix = [];

  // Instance de la classe de données
  final _donnesProduit = DonneesProduitEcranDeGestionEtCategoriproduit();
  final _prixUtils = PrixUtils();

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

    // Si un produit initial est fourni, le sélectionner et charger son historique
    if (widget.produitInitial != null) {
      _selectedProduit = widget.produitInitial;
      _chargerHistoriquePrix(widget.produitInitial!);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      widget.onClose();
    });
  }

  // Charger l'historique des prix pour un produit

  void _chargerHistoriquePrix(String nomProduit) {
    final produit = _donnesProduit.produits.firstWhere(
      (p) {
        // Cast vers le bon type de produit (remplacez YourProductClass par le nom réel)
        if (p is ModelPorduitEcranDeLecranDeGestion) {
          return p.nomProduit == nomProduit;
        }
        return false;
      },
      orElse: () => throw Exception('Produit non trouvé: $nomProduit'),
    );

    // Récupérer tous les prix de vente
    final List<Map<String, dynamic>> historique = [];

    if (produit.historiquePrixDeVente != null) {
      // Aujourd'hui à minuit pour comparer les dates
      final maintenant = DateTime.now();
      final aujourdhuiMinuit =
          DateTime(maintenant.year, maintenant.month, maintenant.day);

      for (var prix in produit.historiquePrixDeVente!) {
        final dateCreation = prix.dateCreation.toDate();

        // Déterminer le statut du prix
        String statut;
        if (dateCreation.isAfter(maintenant)) {
          statut = 'Futur';
        } else if (dateCreation.isAfter(aujourdhuiMinuit) ||
            _estPrixCourant(prix, produit.historiquePrixDeVente!)) {
          statut = 'Actuel';
        } else {
          statut = 'Ancien';
        }

        historique.add({
          'prix': prix.prixVente,
          'dateCreation': dateCreation,
          'creePar': prix.creePar,
          'note': prix.note,
          'statut': statut,
        });
      }

      // Trier par date (plus récent en premier)
      historique.sort((a, b) => (b['dateCreation'] as DateTime)
          .compareTo(a['dateCreation'] as DateTime));
    }

    setState(() {
      _historiquePrix = historique;
    });
  }

  // Vérifier si un prix est le prix courant (le plus récent avant aujourd'hui)
  bool _estPrixCourant(PrixDeVenteProduit prix, List<PrixDeVenteProduit> tous) {
    final dateCreation = prix.dateCreation.toDate();
    final maintenant = DateTime.now();

    // Si la date est dans le futur, ce n'est pas un prix courant
    if (dateCreation.isAfter(maintenant)) return false;

    // Vérifier s'il n'y a pas de prix plus récent avant aujourd'hui
    return !tous.any((p) {
      final autreDate = p.dateCreation.toDate();
      return autreDate.isAfter(dateCreation) && autreDate.isBefore(maintenant);
    });
  }

  // Obtenir la couleur en fonction du statut
  Color _getStatutColor(String statut) {
    switch (statut) {
      case 'Actuel':
        return Colors.green;
      case 'Futur':
        return Colors.blue;
      case 'Ancien':
        return Colors.grey;
      default:
        return Colors.black;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Préparer la liste des noms de produits
    final List<String> produits = _donnesProduit.produits
        .where((produit) => produit != null) // Filtrer les valeurs null
        .map((produit) =>
            (produit as ModelPorduitEcranDeLecranDeGestion).nomProduit)
        .toList();

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width *
              0.9, // Largeur du panneau (60% de l'écran)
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
          color: AppColors.gris.withOpacity(0.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec titre et bouton de fermeture
            Container(
              color: AppColors.vert.withOpacity(0.8),
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Historique des prix',
                      style: TextStyle(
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

            // Contenu avec sélection de produit et historique des prix
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section de sélection du produit
                  Container(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sélectionner un produit',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gris,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Sélection du produit avec recherche
                        ChampsSelectionAvecRecherche(
                          availableOptions: produits,
                          selectedOption: _selectedProduit,
                          onOptionSelected: (value) {
                            setState(() {
                              _selectedProduit = value;
                              if (value != null) {
                                _chargerHistoriquePrix(value);
                              } else {
                                _historiquePrix = [];
                              }
                            });
                          },
                          hint: 'Sélectionner un produit',
                          searchHint: 'Rechercher un produit...',
                          dialogTitle: 'Sélectionner un produit',
                          prefixIcon: Icons.inventory_2,
                          showSuffixIcon: false,
                        ),
                      ],
                    ),
                  ),

                  // Section de l'historique des prix
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Titre de la section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _selectedProduit != null
                                    ? 'Historique des prix pour $_selectedProduit'
                                    : 'Historique des prix',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.gris,
                                ),
                              ),
                              if (_historiquePrix.isNotEmpty)
                                Text(
                                  '${_historiquePrix.length} prix enregistrés',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Légende des statuts
                          if (_historiquePrix.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Row(
                                children: [
                                  _buildStatusIndicator('Actuel', Colors.green),
                                  const SizedBox(width: 16),
                                  _buildStatusIndicator('Futur', Colors.blue),
                                  const SizedBox(width: 16),
                                  _buildStatusIndicator('Ancien', Colors.grey),
                                ],
                              ),
                            ),

                          // Tableau d'historique ou message
                          Expanded(
                            child: _selectedProduit == null
                                ? const Center(
                                    child: Text(
                                      'Veuillez sélectionner un produit pour voir son historique de prix',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  )
                                : _historiquePrix.isEmpty
                                    ? Center(
                                        child: Text(
                                          'Aucun historique de prix disponible pour $_selectedProduit',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      )
                                    : _buildPriceHistoryTable(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bouton d'action en bas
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
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _closePanel,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppColors.gris),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'FERMER',
                        style: TextStyle(
                          color: AppColors.gris,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Construire l'indicateur de statut pour la légende
  Widget _buildStatusIndicator(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  // Construire le tableau d'historique des prix
  Widget _buildPriceHistoryTable() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // En-tête du tableau
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: const Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Date d\'entrée en vigueur',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Prix',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    'Statut',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Créé par',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Note',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Corps du tableau
          Expanded(
            child: ListView.builder(
              itemCount: _historiquePrix.length,
              itemBuilder: (context, index) {
                final item = _historiquePrix[index];
                final statut = item['statut'] as String;
                final couleurStatut = _getStatutColor(statut);

                return Container(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1,
                      ),
                    ),
                    color: statut == 'Actuel'
                        ? Colors.green.withOpacity(0.05)
                        : statut == 'Futur'
                            ? Colors.blue.withOpacity(0.05)
                            : Colors.white,
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  child: Row(
                    children: [
                      // Date d'entrée en vigueur
                      Expanded(
                        flex: 2,
                        child: Text(
                          DateFormat('dd/MM/yyyy')
                              .format(item['dateCreation'] as DateTime),
                          style: const TextStyle(
                            fontSize: 14,
                          ),
                        ),
                      ),

                      // Prix
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${_prixUtils.formatPrice(item['prix'] as double)} F',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      // Statut
                      Expanded(
                        flex: 1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: couleurStatut.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            statut,
                            style: TextStyle(
                              fontSize: 12,
                              color: couleurStatut,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),

                      // Créé par
                      Expanded(
                        flex: 2,
                        child: Text(
                          item['creePar'] as String,
                          style: const TextStyle(
                            fontSize: 14,
                          ),
                        ),
                      ),

                      // Note
                      Expanded(
                        flex: 3,
                        child: Text(
                          item['note'] as String,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
