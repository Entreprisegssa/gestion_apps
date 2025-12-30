import 'package:flutter/material.dart';

class ModelMagasinGestionUser extends StatelessWidget {
  final String ville;
  final String nomMagasin;
  final String typeMagasin; // Nouveau paramètre pour le type
  final bool isSelected;
  final VoidCallback onTap;

  const ModelMagasinGestionUser({
    Key? key,
    required this.ville,
    required this.nomMagasin,
    required this.typeMagasin, // Requis maintenant
    this.isSelected = false,
    required this.onTap,
  }) : super(key: key);

  // Méthode pour obtenir la couleur et l'icône selon le type de magasin
  Map<String, dynamic> _getTypeConfig(String type) {
    switch (type.toLowerCase()) {
      case 'magasin principal':
        return {
          'color': Colors.deepPurple,
          'lightColor': Colors.deepPurple.shade50,
          'icon': Icons.store,
          'label': 'PRINCIPAL',
        };
      case 'magasin central':
        return {
          'color': Colors.blue,
          'lightColor': Colors.blue.shade50,
          'icon': Icons.business,
          'label': 'CENTRAL',
        };
      case 'sous magasin':
        return {
          'color': Colors.green,
          'lightColor': Colors.green.shade50,
          'icon': Icons.storefront,
          'label': 'SOUS-MAGASIN',
        };
      case 'entrepôt de stockage':
        return {
          'color': Colors.brown,
          'lightColor': Colors.brown.shade50,
          'icon': Icons.warehouse,
          'label': 'STOCKAGE',
        };
      case 'entrepôt d\'export':
        return {
          'color': Colors.teal,
          'lightColor': Colors.teal.shade50,
          'icon': Icons.local_shipping,
          'label': 'EXPORT',
        };
      default:
        return {
          'color': Colors.grey,
          'lightColor': Colors.grey.shade50,
          'icon': Icons.store_outlined,
          'label': 'AUTRE',
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final typeConfig = _getTypeConfig(typeMagasin);
    final Color primaryColor = typeConfig['color'];
    final Color lightColor = typeConfig['lightColor'];
    final IconData iconData = typeConfig['icon'];
    final String label = typeConfig['label'];

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    primaryColor,
                    primaryColor.withOpacity(0.8),
                  ],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white,
                    lightColor,
                  ],
                ),
          border: Border.all(
            color: isSelected ? primaryColor : primaryColor.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isSelected 
                  ? primaryColor.withOpacity(0.3)
                  : Colors.black.withOpacity(0.05),
              blurRadius: isSelected ? 8 : 4,
              offset: Offset(0, isSelected ? 4 : 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec étiquette de type et indicateur de sélection
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Étiquette du type de magasin
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: isSelected 
                        ? Colors.white.withOpacity(0.2)
                        : primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected 
                          ? Colors.white.withOpacity(0.3)
                          : primaryColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : primaryColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                
                // Indicateur de sélection
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.white : primaryColor.withOpacity(0.4),
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check,
                          size: 12,
                          color: primaryColor,
                        )
                      : null,
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Icône centrale
            Center(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isSelected 
                      ? Colors.white.withOpacity(0.2)
                      : primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  iconData,
                  size: 24,
                  color: isSelected ? Colors.white : primaryColor,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Informations du magasin
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ville
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 12,
                      color: isSelected 
                          ? Colors.white.withOpacity(0.8)
                          : Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        ville,
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected 
                              ? Colors.white.withOpacity(0.9)
                              : Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 4),
                
                // Nom du magasin
                Text(
                  nomMagasin,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : Colors.black87,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}