import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class FournisseursWidget extends StatelessWidget {
  final Map<String, dynamic> entreesData;

  const FournisseursWidget({
    Key? key,
    required this.entreesData,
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
    final microSize = isDesktop ? 13.0 : (isTablet ? 12.0 : 10.0);
    
    // Calcul des marges et paddings relatifs
    final mainPadding = screenSize.width * 0.02; // 2% de la largeur de l'écran
    final itemPadding = EdgeInsets.symmetric(
      vertical: screenSize.height * 0.012,
      horizontal: screenSize.width * 0.015
    );
    
    final fournisseurs = entreesData['graphiques']?['fournisseurs'] ?? [];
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
          padding: EdgeInsets.all(mainPadding),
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
                          Icons.business,
                          color: AppColors.orange,
                          size: isTablet ? 28 : 24,
                        ),
                        SizedBox(width: screenSize.width * 0.01),
                        Flexible(
                          child: Text(
                            'Fournisseurs',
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
                  _buildSummaryInfo(fournisseurs, smallSize),
                ],
              ),
              Divider(
                color: Color(0xFF4B39EF).withOpacity(0.3),
                thickness: 1,
                height: 30,
              ),
              if (fournisseurs.isEmpty)
                _buildEmptyState(subtitleSize, bodySize)
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // En-tête des colonnes
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: screenSize.width * 0.015,
                        vertical: screenSize.height * 0.008
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              'FOURNISSEUR',
                              style: TextStyle(
                                fontSize: microSize,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'BONS',
                              style: TextStyle(
                                fontSize: microSize,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                                letterSpacing: 1.0,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'MONTANT',
                              style: TextStyle(
                                fontSize: microSize,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                                letterSpacing: 1.0,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Liste des fournisseurs
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: screenSize.height * 0.35,  // Limite la hauteur à 35% de l'écran
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: fournisseurs.length > 5 
                          ? AlwaysScrollableScrollPhysics() 
                          : NeverScrollableScrollPhysics(),
                        itemCount: fournisseurs.length > 5 && isDesktop 
                          ? fournisseurs.length  // Sur desktop, montre tout
                          : (fournisseurs.length > 5 ? 5 : fournisseurs.length),
                        itemBuilder: (context, index) {
                          final fournisseur = fournisseurs[index];
                          return _buildFournisseurItem(
                            fournisseur, 
                            formatCurrency, 
                            index,
                            bodySize,
                            smallSize,
                            screenSize
                          );
                        },
                      ),
                    ),
                    
                    // Bouton "Voir tous les fournisseurs"
                    if (fournisseurs.length > 5 && !isDesktop)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: screenSize.height * 0.012),
                        child: Center(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              // Action à implémenter
                            },
                            icon: Icon(Icons.visibility, size: isTablet ? 16 : 14),
                            label: Text(
                              'Voir tous les fournisseurs',
                              style: TextStyle(
                                fontSize: bodySize,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.orange,
                              side: BorderSide(color: AppColors.orange),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: screenSize.width * 0.015, 
                                vertical: screenSize.height * 0.008
                              ),
                            ),
                          ),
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

  Widget _buildSummaryInfo(List<dynamic> fournisseurs, double fontSize) {
    if (fournisseurs.isEmpty) return SizedBox();
    
    // Calculer le montant total des fournisseurs
    double montantTotal = 0;
    for (var fournisseur in fournisseurs) {
      montantTotal += (fournisseur['valeurTotale'] ?? 0).toDouble();
    }
    
    final formatCurrency = NumberFormat.currency(
      locale: 'fr_FR', 
      symbol: '', 
      decimalDigits: 0
    );
    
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
            '${fournisseurs.length} fournisseurs • ${formatCurrency.format(montantTotal)} F',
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
            Icons.business,
            size: 48,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            'Aucun fournisseur pour cette période',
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

  Widget _buildFournisseurItem(
    Map<dynamic, dynamic> fournisseur, 
    NumberFormat formatter, 
    int index,
    double bodySize,
    double smallSize,
    Size screenSize
  ) {
    final nom = fournisseur['nom'] ?? 'Inconnu';
    final nombreBons = fournisseur['nombreBons'] ?? 0;
    final valeurTotale = (fournisseur['valeurTotale'] ?? 0).toDouble();
    final quantiteTotale = fournisseur['quantiteTotale'] ?? 0;
    
    // Déterminer la couleur de fond en alternance
    final bgColor = index % 2 == 0 
        ? Colors.white 
        : Color(0xFFF5F7FF);
    
    // Calculer la taille de l'avatar en fonction de la taille de l'écran
    final avatarSize = screenSize.width > 600 ? 40.0 : 32.0;
    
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
          // Initiale du fournisseur dans un cercle
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.orange.withOpacity(0.15),
            ),
            alignment: Alignment.center,
            child: Text(
              nom.isNotEmpty ? nom[0].toUpperCase() : "?",
              style: TextStyle(
                fontSize: avatarSize * 0.45,  // Taille proportionnelle à l'avatar
                fontWeight: FontWeight.bold,
                color: AppColors.orange,
              ),
            ),
          ),
          SizedBox(width: screenSize.width * 0.01),
          
          // Nom du fournisseur
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nom,
                  style: TextStyle(
                    fontSize: bodySize,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF333333),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (quantiteTotale > 0)
                  Text(
                    '$quantiteTotale articles',
                    style: TextStyle(
                      fontSize: smallSize,
                      color: Colors.grey[600],
                    ),
                  ),
              ],
            ),
          ),
          
          // Nombre de bons
          Expanded(
            flex: 2,
            child: Container(
              alignment: Alignment.center,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: screenSize.width * 0.01, 
                  vertical: screenSize.height * 0.004
                ),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$nombreBons',
                  style: TextStyle(
                    fontSize: smallSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.orange,
                  ),
                ),
              ),
            ),
          ),
          
          // Montant total
          Expanded(
            flex: 2,
            child: Text(
              '${formatter.format(valeurTotale)} F',
              style: TextStyle(
                fontSize: bodySize,
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}