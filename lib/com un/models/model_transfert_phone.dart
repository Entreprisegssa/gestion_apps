import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class ModelTransfertMobile extends StatelessWidget {
  final String magasinSource;
  final String magasinDestination;
  final int nombreProduits;
  final String statut; // 'En cours', 'Terminé', 'Annulé'
  final double progression; // Valeur entre 0.0 et 1.0
  final DateTime dateHeure;
  final bool estTransfertSortant; // Pour distinguer sortant/entrant
  final bool isLoading; // Nouvel état pour indiquer le chargement
  final bool annulationPossible; // Si le transfert peut être annulé
  final VoidCallback? onTap;
  final VoidCallback? onAnnuler;
  final VoidCallback? onDetails;

  const ModelTransfertMobile({
    Key? key,
    required this.magasinSource,
    required this.magasinDestination,
    required this.nombreProduits,
    required this.statut,
    required this.progression,
    required this.dateHeure,
    required this.estTransfertSortant,
    this.isLoading = false, // Par défaut pas en chargement
    this.annulationPossible = true, // Par défaut on peut annuler
    this.onTap,
    this.onAnnuler,
    this.onDetails,
  }) : super(key: key);

  // Fonction pour obtenir la couleur correspondant au statut
  Color getStatutColor() {
    switch (statut.toLowerCase()) {
      case 'terminé':
        return Colors.green;
      case 'en cours':
        return Colors.blue;
      case 'annulé':
        return Colors.red;
      default:
        return Colors.grey.shade400;
    }
  }

  // Couleur de fond pour différencier les transferts
  Color getBackgroundColor() {
    if (statut.toLowerCase() == 'annulé') {
      return Colors.red.shade50; // Fond rouge clair pour les annulés
    }
    return estTransfertSortant
        ? Colors.orange.shade50 // Orange clair pour sortants
        : Colors.blue.shade50; // Bleu clair pour entrants
  }

  @override
  Widget build(BuildContext context) {
    // Formatter pour l'heure et la date
    final dateFormatter = DateFormat('dd/MM/yyyy');
    final timeFormatter = DateFormat('HH:mm');

    // Déterminer si on peut supprimer ce transfert
    final bool estTermine = statut.toLowerCase() == 'terminé';
    final bool estEnCours = statut.toLowerCase() == 'en cours';
    final bool estAnnule = statut.toLowerCase() == 'annulé';

    return Container(
      decoration: BoxDecoration(
        color: getBackgroundColor(),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border(
          left: BorderSide(
            color: estTransfertSortant ? Colors.orange : Colors.blue,
            width: 4.0, // Bordure gauche colorée pour identification rapide
          ),
        ),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge type de transfert
              Align(
                alignment: Alignment.topRight,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: estTransfertSortant ? Colors.orange : Colors.blue,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                    ),
                  ),
                  child: Text(
                    estTransfertSortant ? 'SORTANT' : 'ENTRANT',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // En-tête: Magasins source et destination avec flèche
                    Row(
                      children: [
                        // Icône de direction
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: estTransfertSortant
                                ? Colors.orange.withOpacity(0.2)
                                : Colors.blue.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            estTransfertSortant
                                ? Icons.arrow_forward
                                : Icons.arrow_back,
                            color: estTransfertSortant
                                ? Colors.orange
                                : Colors.blue,
                            size: 14,
                          ),
                        ),

                        const SizedBox(width: 8),

                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  magasinSource,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: estTransfertSortant
                                        ? Colors.black87
                                        : Colors.grey.shade700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6.0),
                                child: Icon(
                                  Icons.arrow_forward,
                                  size: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  magasinDestination,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: estTransfertSortant
                                        ? Colors.grey.shade700
                                        : Colors.black87,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Nombre de produits et date
                    Row(
                      children: [
                        // Nombre de produits
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 14,
                                  color: Colors.grey.shade700,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$nombreProduits',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Date avec format compact
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 14,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${dateFormatter.format(dateHeure)} ${timeFormatter.format(dateHeure)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Indicateur de statut
                    Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 12),
                      decoration: BoxDecoration(
                        color: getStatutColor(),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(
                        statut,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    // Barre de progression (uniquement si en cours)
                    if (estEnCours) ...[
                      const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Progression',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              Text(
                                '${(progression * 100).toInt()}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: MediaQuery.of(context).size.width *
                                      0.6 *
                                      progression,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(5),
                                    color: estTransfertSortant
                                        ? Colors.orange
                                        : Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Boutons d'action avec gestion du chargement
                    if (isLoading)
                      // Indicateur de chargement quand une action est en cours
                      Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.grey),
                            ),
                          ),
                        ),
                      )
                    else
                      // Boutons d'action
                      Row(
                        children: [
                          // Bouton Détails (toujours présent)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: onDetails,
                              icon: const Icon(
                                Icons.visibility,
                                size: 18,
                                color: Colors.white,
                              ),
                              label: const Text('Détails'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.vert,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          // Bouton Annuler (uniquement si en cours ET annulationPossible)
                          if (estEnCours && annulationPossible)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: onAnnuler,
                                icon: const Icon(
                                  Icons.cancel,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                label: const Text('Annuler'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(
                                    color: Colors.red,
                                    width: 1.0,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),

                          // Bouton Supprimer - TOUJOURS VISIBLE, peu importe l'état
                          if (annulationPossible) // Seulement vérifier si la suppression est possible
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: onAnnuler,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                label: const Text('Supprimer'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(
                                    color: Colors.red,
                                    width: 1.0,
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
