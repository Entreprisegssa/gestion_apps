import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_produit_ecran_de_gestion_et_categoriproduit.dart';

import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class HistoriquePrixMobile extends StatefulWidget {
  final String? produitInitial; // Paramètre pour pré-sélectionner un produit

  const HistoriquePrixMobile({
    Key? key,
    this.produitInitial, // Paramètre optionnel
  }) : super(key: key);

  @override
  State<HistoriquePrixMobile> createState() => _HistoriquePrixMobileState();
}

class _HistoriquePrixMobileState extends State<HistoriquePrixMobile> {
  // Variables d'état
  String? _selectedProduit;
  List<Map<String, dynamic>> _historiquePrix = [];

  // Instance de la classe de données
  final _donnesProduit = DonneesProduitEcranDeGestionEtCategoriproduit();
  final _prixUtils = PrixUtils();

  @override
  void initState() {
    super.initState();

    // Si un produit initial est fourni, le sélectionner et charger son historique
    if (widget.produitInitial != null) {
      _selectedProduit = widget.produitInitial;
      _chargerHistoriquePrix(widget.produitInitial!);
    }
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

    // Cast le produit trouvé vers le bon type
    final produitType = produit as ModelPorduitEcranDeLecranDeGestion;

    // Récupérer tous les prix de vente
    final List<Map<String, dynamic>> historique = [];

    if (produitType.historiquePrixDeVente != null) {
      // Aujourd'hui à minuit pour comparer les dates
      final maintenant = DateTime.now();
      final aujourdhuiMinuit =
          DateTime(maintenant.year, maintenant.month, maintenant.day);

      for (var prix in produitType.historiquePrixDeVente!) {
        final dateCreation = prix.dateCreation.toDate();

        // Déterminer le statut du prix
        String statut;
        if (dateCreation.isAfter(maintenant)) {
          statut = 'Futur';
        } else if (dateCreation.isAfter(aujourdhuiMinuit) ||
            _estPrixCourant(prix, produitType.historiquePrixDeVente!)) {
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
        
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des prix'),
        backgroundColor: AppColors.vert,
        foregroundColor: Colors.white,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section de sélection du produit
          Container(
            padding: const EdgeInsets.all(16),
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
                const SizedBox(height: 12),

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

          // Légende des statuts
          if (_historiquePrix.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

          // Section de l'historique des prix
          Expanded(
            child: _selectedProduit == null
                ? const Center(
                    child: Text(
                      'Veuillez sélectionner un produit pour voir son historique de prix',
                      textAlign: TextAlign.center,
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
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Titre avec nombre de prix
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Historique pour $_selectedProduit',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.gris,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${_historiquePrix.length} prix',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Liste des prix
                            Expanded(
                              child: ListView.builder(
                                itemCount: _historiquePrix.length,
                                itemBuilder: (context, index) {
                                  final item = _historiquePrix[index];
                                  final statut = item['statut'] as String;
                                  final couleurStatut = _getStatutColor(statut);
                                  final dateCreation =
                                      item['dateCreation'] as DateTime;
                                  final prix = item['prix'] as double;
                                  final creePar = item['creePar'] as String;
                                  final note = item['note'] as String;

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    elevation: 1,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Colors.grey.shade200,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                        color: statut == 'Actuel'
                                            ? Colors.green.withOpacity(0.05)
                                            : statut == 'Futur'
                                                ? Colors.blue.withOpacity(0.05)
                                                : Colors.white,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Prix et statut
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '${_prixUtils.formatPrice(prix)} F',
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: couleurStatut
                                                      .withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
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
                                            ],
                                          ),

                                          const SizedBox(height: 12),

                                          // Date d'entrée en vigueur
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_today,
                                                size: 16,
                                                color: Colors.grey.shade600,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Date d\'entrée en vigueur: ${DateFormat('dd/MM/yyyy').format(dateCreation)}',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: 6),

                                          // Créé par
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.person_outline,
                                                size: 16,
                                                color: Colors.grey.shade600,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Créé par: $creePar',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ],
                                          ),

                                          // Note (si disponible)
                                          if (note.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            const Divider(),
                                            const SizedBox(height: 4),
                                            Text(
                                              note,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey.shade600,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  );
                                },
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
}
