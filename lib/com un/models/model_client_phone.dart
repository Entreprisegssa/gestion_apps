import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class ModelClientPhone extends StatelessWidget {
  final Client client;
  final int? classement;
  final VoidCallback? onTap;
  final Function(String action)? onMenuTap;
  final bool showMenu;
  final String tooltip;
  final double? width;
  final double height;
  final double borderRadius;
  final Color? backgroundColor;
  final bool useLowResImages; // Nouvel attribut pour optimiser davantage sur mobile

  const ModelClientPhone({
    Key? key,
    required this.client,
    this.classement,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.tooltip = 'Options',
    this.width, // Rendu null par défaut pour s'adapter à la largeur du parent
    this.height = 140, // Hauteur réduite pour mobile
    this.borderRadius = 10.0, // Légèrement réduit
    this.backgroundColor,
    this.useLowResImages = true, // Par défaut, utiliser des images basse résolution sur mobile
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
    final Color bgColor = backgroundColor ??
        (client.isActive ? Colors.white : Colors.grey.shade100);

    // Couleur pour mettre en évidence le nom du client
    final Color nameHighlightColor =
        client.fidelise ? Colors.amber.shade700 : AppColors.vert;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width ?? double.infinity, // S'adapte à la largeur de l'écran
        height: height,
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                  // Badge de classement (plus petit)
                  if (classement != null)
                    Container(
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: _getRankingColor(classement!),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      child: Center(
                        child: Text(
                          '#$classement',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ),

                  // Nom du client
                  Expanded(
                    child: Text(
                      client.nomClient.toUpperCase(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: nameHighlightColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  // Badge de statut
                  _buildStatusBadge(),

                  // Menu contextuel (compact)
                  if (showMenu)
                    InkWell(
                      onTap: () => _showBottomSheet(context),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.more_vert,
                          size: 16,
                          color: nameHighlightColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Contenu principal (restructuré pour mobile)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Photo du client optimisée
                    _buildOptimizedClientPhoto(),

                    const SizedBox(width: 10),

                    // Informations client - disposition verticale compacte
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Téléphone
                          _buildInfoRow(
                            Icons.phone_android,
                            client.contact,
                          ),

                          const SizedBox(height: 4),

                          // Type de client + Ville (sur la même ligne)
                          Row(
                            children: [
                              // Type de client
                              Expanded(
                                child: _buildInfoRow(
                                  Icons.category_outlined,
                                  client.typeClient,
                                  isItalic: true,
                                  fontSize: 12,
                                ),
                              ),

                              // Ville (si non vide)
                              if (client.ville.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: AppColors.gris,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  client.ville,
                                  style: TextStyle(
                                    color: AppColors.gris,
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Statistiques en bas (redesigné et plus compact)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Dernière visite
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: AppColors.gris,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatDate(client.derniereVisite),
                        style: TextStyle(
                          color: AppColors.gris,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),

                  // Séparateur + Achats & Total regroupés
                  Row(
                    children: [
                      Icon(
                        Icons.shopping_basket,
                        size: 14,
                        color: AppColors.vert,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${client.nombreAchats}',
                        style: TextStyle(
                          color: AppColors.vert,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 16,
                        width: 1,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.account_balance_wallet,
                        size: 14,
                        color: Colors.blue.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatCurrency(client.montantTotalAchats),
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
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
    );
  }
  
  // Méthode pour construire une ligne d'information
  Widget _buildInfoRow(
    IconData icon,
    String text, {
    bool isItalic = false,
    double fontSize = 13,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 14,
          color: AppColors.gris,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: AppColors.gris,
              fontSize: fontSize,
              fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // Widget optimisé pour la photo du client
  Widget _buildOptimizedClientPhoto() {
    if (client.photoUrl.isEmpty) {
      return Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: AppColors.gris.withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 2,
              spreadRadius: 0,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Icon(
          Icons.person,
          size: 28,
          color: AppColors.gris.withOpacity(0.6),
        ),
      );
    }

    return SizedBox(
      width: 50,
      height: 50,
      child: CachedNetworkImage(
        imageUrl: client.photoUrl,
        imageBuilder: (context, imageProvider) => Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 2,
                spreadRadius: 0,
                offset: const Offset(0, 1),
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
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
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
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Icon(
            Icons.broken_image_outlined,
            size: 24,
            color: AppColors.gris.withOpacity(0.6),
          ),
        ),
        // Optimisations de performance pour mobile
        fadeInDuration: const Duration(milliseconds: 100),
        fadeOutDuration: const Duration(milliseconds: 100),
        memCacheWidth: useLowResImages ? 100 : 150,
        maxHeightDiskCache: useLowResImages ? 100 : 150,
      ),
    );
  }

  // Affiche une feuille modale avec les options au lieu d'un popup menu
  void _showBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // En-tête avec le nom du client
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.vert.withOpacity(0.1),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                children: [
                  Text(
                    client.nomClient.toUpperCase(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.vert,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    client.contact,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.gris,
                    ),
                  ),
                ],
              ),
            ),

            // Options
            _buildActionItem(context, 'view', 'Voir le profil',
                Icons.visibility_outlined, Colors.blue),
            _buildActionItem(context, 'edit', 'Modifier', Icons.edit_outlined,
                AppColors.vert),
            _buildActionItem(context, 'loyalty_card', 'Programme de fidélité',
                Icons.card_membership, Colors.amber.shade700),
            _buildActionItem(
                context,
                'toggle_status',
                client.isActive ? 'Désactiver' : 'Activer',
                client.isActive
                    ? Icons.do_not_disturb_alt
                    : Icons.check_circle_outline,
                client.isActive ? Colors.red : Colors.green),
            _buildActionItem(context, 'delete', 'Supprimer',
                Icons.delete_outline, Colors.red),

            // Bouton d'annulation
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: Colors.grey.shade200,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Annuler',
                    style: TextStyle(
                      color: AppColors.gris,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            // Espace supplémentaire pour éviter les problèmes avec le bouton home sur iOS
            Container(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  // Élément d'action pour la feuille modale
  Widget _buildActionItem(
    BuildContext context,
    String action,
    String label,
    IconData icon,
    Color color,
  ) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        if (onMenuTap != null) {
          onMenuTap!(action);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.gris,
              ),
            ),
          ],
        ),
      ),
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
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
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
            size: 9,
          ),
          const SizedBox(width: 2),
          Text(
            badgeText,
            style: TextStyle(
              color: badgeColor,
              fontSize: 8,
              fontWeight: FontWeight.bold,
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