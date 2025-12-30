import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ModelTransfertOrdiTablet extends StatelessWidget {
  final String magasinSource;
  final String magasinDestination;
  final int nombreProduits;
  final String statut; // 'En cours', 'Terminé', 'Annulé'
  final double progression; // Valeur entre 0.0 et 1.0
  final DateTime dateHeure;
  final bool estTransfertSortant; // Pour distinguer sortant/entrant
  final bool isLoading; // Nouvel état pour indiquer le chargement
  final VoidCallback? onTap;
  final VoidCallback? onAnnuler;
  final VoidCallback? onDetails;
  final bool annulationPossible; // Si le transfert peut être annulé

  const ModelTransfertOrdiTablet({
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

  // Couleur selon le statut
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
        ? Colors.orange.shade50  // Orange clair pour sortants
        : Colors.blue.shade50;   // Bleu clair pour entrants
  }

  @override
  Widget build(BuildContext context) {
    // Formatter pour l'heure et la date
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return Container(
      decoration: BoxDecoration(
        color: getBackgroundColor(),
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade300,
            width: 1.0,
          ),
          left: BorderSide(
            color: estTransfertSortant ? Colors.orange : Colors.blue,
            width: 4.0, // Bordure gauche colorée pour identification rapide
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badge type de transfert
          Align(
            alignment: Alignment.topRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
                  fontSize: 12,
                ),
              ),
            ),
          ),

          // Contenu principal
          Padding(
            padding: const EdgeInsets.only(
                top: 12.0, left: 16.0, right: 16.0, bottom: 4.0),
            child: Row(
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
                    color: estTransfertSortant ? Colors.orange : Colors.blue,
                    size: 16,
                  ),
                ),

                const SizedBox(width: 12),

                // Magasins source et destination avec flèche entre les deux
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          magasinSource,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: estTransfertSortant 
                                ? Colors.black87 
                                : Colors.grey.shade700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: Icon(
                          Icons.arrow_forward, 
                          size: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          magasinDestination,
                          style: TextStyle(
                            fontSize: 15,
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

                // Nombre de produits
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '$nombreProduits Produits',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade800,
                      ),
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // Indicateur de statut
                Container(
                  padding: const EdgeInsets.symmetric(
                      vertical: 8, horizontal: 16),
                  decoration: BoxDecoration(
                    color: getStatutColor(),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(
                    statut,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // Boutons d'action avec gestion du chargement
                if (isLoading) 
                  // Indicateur de chargement quand une action est en cours
                  Container(
                    width: 120,
                    height: 38,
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
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
                        ),
                      ),
                    ),
                  )
                else
                  // Boutons normaux quand pas en chargement
                  Row(
                    children: [
                      // Bouton annuler
                      if (annulationPossible && statut.toLowerCase() != 'annulé')
                        ElevatedButton(
                          onPressed: onAnnuler,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Annuler'),
                        ),
                      
                      const SizedBox(width: 8),
                      
                      // Bouton détails (toujours visible)
                      IconButton(
                        onPressed: onDetails,
                        icon: const Icon(Icons.visibility),
                        tooltip: 'Voir les détails',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.orange.shade100,
                          foregroundColor: Colors.deepOrange,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // Date en bas à droite
          Padding(
            padding: const EdgeInsets.only(right: 16.0, bottom: 8.0, top: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Espace pour d'autres infos éventuelles à gauche
                const SizedBox(width: 10),
                
                // Date formatée
                Text(
                  'Date: ${dateFormatter.format(dateHeure)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}