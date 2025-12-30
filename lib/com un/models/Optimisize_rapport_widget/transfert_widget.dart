import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class TransfertsProduitsWidget extends StatelessWidget {
  final Map<String, dynamic> transfertsData;

  const TransfertsProduitsWidget({
    Key? key,
    required this.transfertsData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Récupérer les dimensions de l'écran
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;
    final isDesktop = screenSize.width > 1024;
    
    // Calculer les tailles de police en fonction de la taille de l'écran
    final titleSize = isDesktop ? 24.0 : (isTablet ? 22.0 : 18.0);
    final subtitleSize = isDesktop ? 18.0 : (isTablet ? 16.0 : 14.0);
    final bodySize = isDesktop ? 16.0 : (isTablet ? 14.0 : 12.0);
    final smallSize = isDesktop ? 14.0 : (isTablet ? 13.0 : 11.0);
    
    final transfertsEntrants = transfertsData['entrants']?['produits'] ?? [];
    final transfertsSortants = transfertsData['sortants']?['produits'] ?? [];
    final formatCurrency = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '',
      decimalDigits: 0,
    );

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Color(0xFFF5F7FF),
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(screenSize.width * 0.02), // Padding responsive
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      children: [
                        Icon(
                          Icons.swap_horiz,
                          color: AppColors.orange,
                          size: isTablet ? 28 : 24,
                        ),
                        SizedBox(width: screenSize.width * 0.01),
                        Flexible(
                          child: Text(
                            'Transferts de Produits',
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF333333),
                              letterSpacing: 0.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildTransfertsSummary(
                    transfertsEntrants, 
                    transfertsSortants,
                    smallSize,
                  ),
                ],
              ),
              Divider(
                color: AppColors.orange.withOpacity(0.3),
                thickness: 1,
                height: 30,
              ),
              if (transfertsEntrants.isEmpty && transfertsSortants.isEmpty)
                _buildEmptyState(subtitleSize, bodySize)
              else
                Column(
                  children: [
                    // Onglets Entrants/Sortants
                    DefaultTabController(
                      length: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: TabBar(
                              indicatorSize: TabBarIndicatorSize.tab,
                              indicator: BoxDecoration(
                                color: AppColors.orange,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              labelColor: Colors.white,
                              unselectedLabelColor: Colors.grey[700],
                              tabs: [
                                Tab(
                                  icon: Icon(Icons.arrow_downward, size: isTablet ? 16 : 14),
                                  text: 'Entrants',
                                ),
                                Tab(
                                  icon: Icon(Icons.arrow_upward, size: isTablet ? 16 : 14),
                                  text: 'Sortants',
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: screenSize.height * 0.02),
                          SizedBox(
                            // Hauteur adaptative basée sur la hauteur de l'écran
                            height: screenSize.height * 0.35,
                            child: TabBarView(
                              children: [
                                // Liste des transferts entrants
                                _buildTransfertsList(
                                  transfertsEntrants,
                                  formatCurrency,
                                  isEntrant: true,
                                  subtitleSize: subtitleSize,
                                  bodySize: bodySize,
                                  smallSize: smallSize,
                                  screenSize: screenSize,
                                ),
                                // Liste des transferts sortants
                                _buildTransfertsList(
                                  transfertsSortants,
                                  formatCurrency,
                                  isEntrant: false,
                                  subtitleSize: subtitleSize,
                                  bodySize: bodySize,
                                  smallSize: smallSize,
                                  screenSize: screenSize,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransfertsSummary(
    List<dynamic> entrants, 
    List<dynamic> sortants,
    double fontSize,
  ) {
    final totalEntrants = entrants.length;
    final totalSortants = sortants.length;
    final total = totalEntrants + totalSortants;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: fontSize + 3,
            color: AppColors.orange,
          ),
          SizedBox(width: 6),
          Text(
            '$total transferts',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              color: AppColors.orange,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(double titleSize, double subtitleSize) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 40),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.swap_horiz,
            size: 48,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Aucun transfert pour cette période',
            style: TextStyle(
              fontSize: titleSize,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Essayez de sélectionner une période plus large',
            style: TextStyle(
              fontSize: subtitleSize,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransfertsList(
    List<dynamic> transferts, 
    NumberFormat formatter, 
    {
      required bool isEntrant,
      required double subtitleSize,
      required double bodySize,
      required double smallSize,
      required Size screenSize,
    }
  ) {
    if (transferts.isEmpty) {
      return Center(
        child: Text(
          'Aucun transfert ${isEntrant ? "entrant" : "sortant"} pour cette période',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: bodySize,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: transferts.length,
      itemBuilder: (context, index) {
        final transfert = transferts[index];
        return _buildTransfertItem(
          transfert, 
          formatter, 
          index, 
          isEntrant, 
          subtitleSize,
          bodySize,
          smallSize,
          screenSize,
        );
      },
    );
  }

  Widget _buildTransfertItem(
    Map<dynamic, dynamic> transfert, 
    NumberFormat formatter, 
    int index, 
    bool isEntrant,
    double titleSize,
    double subtitleSize,
    double smallSize,
    Size screenSize,
  ) {
    final nom = transfert['nom'] ?? 'Inconnu';
    final quantite = transfert['quantiteTotale'] ?? 0;
    final magasinNom = isEntrant 
        ? transfert['magasinSourceNom'] ?? 'Inconnu'
        : transfert['magasinDestinationNom'] ?? 'Inconnu';

    // Déterminer la couleur de fond en alternance
    final bgColor = index % 2 == 0 
        ? Colors.white 
        : Color(0xFFF5F7FF);
        
    // Couleur pour l'icône et l'indicateur
    final color = isEntrant ? Colors.green[700] : Colors.orange[700];

    // Calculer la taille de l'icône en fonction de la taille de l'écran
    final iconSize = screenSize.width > 600 ? 40.0 : 32.0;
    final iconInnerSize = screenSize.width > 600 ? 20.0 : 16.0;

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: screenSize.height * 0.012, 
        horizontal: screenSize.width * 0.015
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      margin: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          // Indicateur de direction avec icône
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color!.withOpacity(0.15),
            ),
            alignment: Alignment.center,
            child: Icon(
              isEntrant ? Icons.arrow_downward : Icons.arrow_upward,
              color: color,
              size: iconInnerSize,
            ),
          ),
          SizedBox(width: screenSize.width * 0.01),
          
          // Nom du produit et magasin
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nom,
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF333333),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${isEntrant ? "De" : "Vers"} $magasinNom',
                  style: TextStyle(
                    fontSize: smallSize,
                    color: Colors.grey[600],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          
          // Quantité
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: screenSize.width * 0.01, 
              vertical: screenSize.height * 0.006
            ),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '$quantite unités',
              style: TextStyle(
                fontSize: smallSize,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}