import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class ModelClientWidget extends StatelessWidget {
  final Client client;
  final int? classement;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final String tooltip;
  final double width;
  final double height;
  final double borderRadius;
  final Color? backgroundColor;
  final bool useHighQualityImages; // Nouvel attribut pour contrôler la qualité des images

  const ModelClientWidget({
    Key? key,
    required this.client,
    this.classement,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.tooltip = 'Options',
    this.width = 320,
    this.height = 185,
    this.borderRadius = 12.0,
    this.backgroundColor,
    this.useHighQualityImages = false, // Par défaut, priorité à la performance
  }) : super(key: key);

  // Format currency
  String formatCurrency(double amount) {
    final formatCurrency = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: 'FCFA',
      decimalDigits: 0,
    );
    return formatCurrency.format(amount);
  }

  // Format date
  String formatDate(DateTime? date) {
    if (date == null) return 'Jamais';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = MediaQuery.of(context).size.width < 600;
    final Color bgColor = backgroundColor ??
        (client.isActive ? Colors.white : Colors.grey.shade100);
    final Color nameHighlightColor =
        client.fidelise ? Colors.amber.shade700 : AppColors.vert;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              spreadRadius: 0.5,
              offset: const Offset(0, 2),
            ),
          ],
          border: client.fidelise
              ? Border.all(color: Colors.amber.shade300, width: 1.5)
              : null,
        ),
        child: Column(
          children: [
            // En-tête avec nom du client
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: nameHighlightColor.withOpacity(0.1),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(borderRadius),
                  topRight: Radius.circular(borderRadius),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: nameHighlightColor.withOpacity(0.2),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  // Badge de classement
                  if (classement != null)
                    Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: _getRankingColor(classement!),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          '#$classement',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),

                  // Nom du client
                  Expanded(
                    child: Text(
                      client.nomClient.toUpperCase(),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: nameHighlightColor,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Badge de statut
                  _buildStatusBadge(),

                  // Menu contextuel
                  if (showMenu)
                    Theme(
                      data: Theme.of(context).copyWith(
                        popupMenuTheme: PopupMenuThemeData(
                          color: Colors.white,
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      child: PopupMenuButton<String>(
                        tooltip: tooltip,
                        padding: EdgeInsets.zero,
                        icon: Container(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.more_horiz,
                            size: 16,
                            color: nameHighlightColor,
                          ),
                        ),
                        offset: const Offset(0, 24),
                        onSelected: onMenuTap,
                        itemBuilder: (BuildContext context) => [
                          _buildPopupMenuItem('view', 'Voir',
                              Icons.visibility_outlined, Colors.blue),
                          _buildPopupMenuItem('edit', 'Modifier',
                              Icons.edit_outlined, AppColors.vert),
                          _buildPopupMenuItem('loyalty_card', 'Fidélité',
                              Icons.card_membership, Colors.amber.shade700),
                          _buildPopupMenuItem(
                              'toggle_status',
                              client.isActive ? 'Désactiver' : 'Activer',
                              client.isActive
                                  ? Icons.do_not_disturb_alt
                                  : Icons.check_circle_outline,
                              client.isActive ? Colors.red : Colors.green),
                          _buildPopupMenuItem('delete', 'Supprimer',
                              Icons.delete_outline, Colors.red),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Contenu principal
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Photo du client (OPTIMISÉE)
                    _buildOptimizedClientPhoto(isSmallScreen),

                    const SizedBox(width: 12),

                    // Informations client
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Première rangée: téléphone et type client côte à côte
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Téléphone (colonne gauche)
                              Expanded(
                                child: _buildInfoRow(
                                  Icons.phone_android,
                                  client.contact,
                                  isSmallScreen,
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Type client (colonne droite)
                              Expanded(
                                child: _buildInfoRow(
                                  Icons.category_outlined,
                                  client.typeClient,
                                  isSmallScreen,
                                  isItalic: true,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          // Deuxième rangée: ville et dernière visite côte à côte
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Ville (colonne gauche)
                              Expanded(
                                child: _buildInfoRow(
                                  Icons.location_on_outlined,
                                  client.ville.isNotEmpty
                                      ? client.ville
                                      : "Non défini",
                                  isSmallScreen,
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Dernière visite (colonne droite)
                              Expanded(
                                child: _buildInfoRow(
                                  Icons.access_time,
                                  formatDate(client.derniereVisite),
                                  isSmallScreen,
                                ),
                              ),
                            ],
                          ),

                          // Espaceur pour adapter à la hauteur disponible
                          const Spacer(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Statistiques en bas
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(borderRadius),
                  bottomRight: Radius.circular(borderRadius),
                ),
                border: Border(
                  top: BorderSide(
                    color: Colors.grey.shade200,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Nombre d'achats
                  _buildStatBadge(
                    Icons.shopping_basket,
                    '${client.nombreAchats}',
                    'Achats',
                    AppColors.vert,
                    isSmallScreen,
                  ),

                  // Séparateur vertical
                  Container(
                    height: 30,
                    width: 1,
                    color: Colors.grey.shade200,
                  ),

                  // Montant total
                  _buildStatBadge(
                    Icons.account_balance_wallet,
                    formatCurrency(client.montantTotalAchats),
                    'Total',
                    Colors.blue.shade700,
                    isSmallScreen,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget pour la photo de client optimisée
  Widget _buildOptimizedClientPhoto(bool isSmallScreen) {
    if (client.photoUrl.isEmpty) {
      return Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: AppColors.gris.withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              spreadRadius: 0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          Icons.person,
          size: 32,
          color: AppColors.gris.withOpacity(0.6),
        ),
      );
    }

    return SizedBox(
      width: 60,
      height: 60,
      child: CachedNetworkImage(
        imageUrl: client.photoUrl,
        imageBuilder: (context, imageProvider) => Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                spreadRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
            image: DecorationImage(
              image: imageProvider,
              fit: BoxFit.cover,
            ),
          ),
        ),
        placeholder: (context, url) => Container(
          decoration: BoxDecoration(
            color: AppColors.gris.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Colors.grey.shade400,
                ),
              ),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          decoration: BoxDecoration(
            color: AppColors.gris.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Icon(
            Icons.broken_image_outlined,
            size: 28,
            color: AppColors.gris.withOpacity(0.6),
          ),
        ),
        fadeInDuration: const Duration(milliseconds: 150),
        memCacheWidth: isSmallScreen ? 120 : 180,
        maxHeightDiskCache: 120,
      ),
    );
  }

  // Widget pour les rangées d'informations
  Widget _buildInfoRow(IconData icon, String text, bool isSmallScreen, {bool isItalic = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: isSmallScreen ? 12 : 14,
          color: AppColors.gris,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: AppColors.gris,
              fontSize: isSmallScreen ? 12 : 13,
              fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // Badge de statut
  Widget _buildStatusBadge() {
    // Couleur selon le statut
    final Color badgeColor = client.fidelise
        ? Colors.amber.shade700
        : (client.isActive ? AppColors.vert : Colors.grey);

    // Texte selon le statut
    final String badgeText =
        client.fidelise ? 'FIDÈLE' : (client.isActive ? 'ACTIF' : 'INACTIF');

    // Icône selon le statut
    final IconData badgeIcon = client.fidelise
        ? Icons.star_rounded
        : (client.isActive ? Icons.check_circle : Icons.do_not_disturb_on);

    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: badgeColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            badgeIcon,
            color: badgeColor,
            size: 10,
          ),
          const SizedBox(width: 2),
          Text(
            badgeText,
            style: TextStyle(
              color: badgeColor,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour les statistiques (adapté pour la taille d'écran)
  Widget _buildStatBadge(
      IconData icon, String value, String label, Color color, bool isSmallScreen) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: isSmallScreen ? 16 : 18,
          color: color,
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: isSmallScreen ? 9 : 10,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: isSmallScreen ? 12 : 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Méthode pour construire des items de menu contextuel
  PopupMenuItem<String> _buildPopupMenuItem(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return PopupMenuItem<String>(
      value: value,
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              icon,
              color: color,
              size: 14,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.gris,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // Méthode pour obtenir la couleur en fonction du classement
  Color _getRankingColor(int rank) {
    if (rank == 1) return Colors.amber.shade600; // Or (1er)
    if (rank == 2) return Colors.blueGrey.shade400; // Argent (2e)
    if (rank == 3) return Colors.brown.shade400; // Bronze (3e)
    if (rank <= 10) return Colors.indigo.shade400; // Top 10
    return Colors.grey.shade600; // Autres rangs
  }
}