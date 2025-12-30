import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class VisualiserClientOrdi extends StatefulWidget {
  final Client client;
  final Function(String, Client)
      onAction; // Callback pour les actions (historique, achat, etc.)
  final VoidCallback onClose;

  const VisualiserClientOrdi({
    Key? key,
    required this.client,
    required this.onAction,
    required this.onClose,
  }) : super(key: key);

  @override
  State<VisualiserClientOrdi> createState() => _VisualiserClientOrdiState();
}

class _VisualiserClientOrdiState extends State<VisualiserClientOrdi>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Format pour les montants
  final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'fr_FR',
    symbol: 'FCFA',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();

    // Configuration de l'animation d'entrée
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
      widget.onClose();
    });
  }

  // Formater la date
  String _formatDate(DateTime? date) {
    if (date == null) return 'Jamais';
    final DateFormat formatter = DateFormat('dd/MM/yyyy');
    return formatter.format(date);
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
          width: MediaQuery.of(context).size.width * 0.5,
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
      child: Column(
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
                    'Détails du client: ${widget.client.nomClient}',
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

          // Contenu avec défilement
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section photo et informations principales
                  _buildHeaderSection(),

                  const SizedBox(height: 24),

                  // Section des statistiques
                  _buildStatisticsSection(),

                  const SizedBox(height: 24),

                  // Section client fidèle
                  _buildLoyaltySection(),

                  const SizedBox(height: 24),

                  // Section informations supplémentaires
                  _buildAdditionalInfoSection(),
                ],
              ),
            ),
          ),

          // Boutons d'action en bas
          _buildActionButtons(),
        ],
      ),
    );
  }

  // Section en-tête avec photo et informations principales
  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo du client
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                  image: widget.client.photoUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(widget.client.photoUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: widget.client.photoUrl.isEmpty
                    ? const Icon(
                        Icons.person,
                        size: 60,
                        color: Colors.grey,
                      )
                    : null,
              ),

              const SizedBox(width: 20),

              // Informations client
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom du client
                    Text(
                      widget.client.nomClient.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Type de client
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getTypeColor(widget.client.typeClient)
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _getTypeColor(widget.client.typeClient)
                              .withOpacity(0.5),
                        ),
                      ),
                      child: Text(
                        widget.client.typeClient,
                        style: TextStyle(
                          color: _getTypeColor(widget.client.typeClient),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Contact
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.phone_android,
                            color: Colors.blue,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          widget.client.contact,
                          style: const TextStyle(
                            fontSize: 16,
                            color: AppColors.gris,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Ville
                    if (widget.client.ville.isNotEmpty)
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.teal.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.location_on_outlined,
                              color: Colors.teal,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            widget.client.ville,
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.gris,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),

          // Badges d'état
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // État du client (actif/inactif)
              _buildStatusBadge(
                widget.client.isActive,
                widget.client.fidelise,
              ),

              // Date d'inscription
              Row(
                children: [
                  Icon(Icons.calendar_today,
                      size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    'Inscrit le ${_formatFirestoreDate(widget.client.date)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatFirestoreDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Date inconnue';
    return _formatDate(timestamp.toDate());
  }

  // Section des statistiques d'achat
  Widget _buildStatisticsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'STATISTIQUES D\'ACHAT',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: AppColors.gris,
            ),
          ),
        ),

        // Cartes de statistiques
        Row(
          children: [
            // Nombre d'achats
            Expanded(
              child: _buildStatCard(
                icon: Icons.shopping_bag_outlined,
                iconColor: Colors.blue,
                value: widget.client.nombreAchats.toString(),
                label: 'Achats',
                backgroundColor: Colors.blue.withOpacity(0.05),
              ),
            ),

            const SizedBox(width: 16),

            // Montant total
            Expanded(
              child: _buildStatCard(
                icon: Icons.payments_outlined,
                iconColor: AppColors.vert,
                value:
                    _currencyFormatter.format(widget.client.montantTotalAchats),
                label: 'Total dépensé',
                backgroundColor: AppColors.vert.withOpacity(0.05),
              ),
            ),

            const SizedBox(width: 16),

            // Dernière visite
            Expanded(
              child: _buildStatCard(
                icon: Icons.access_time,
                iconColor: Colors.orange,
                value: widget.client.derniereVisite != null
                    ? _formatDate(widget.client.derniereVisite)
                    : 'Jamais',
                label: 'Dernière visite',
                backgroundColor: Colors.orange.withOpacity(0.05),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Section carte de fidélité
  Widget _buildLoyaltySection() {
    final bool isFidele = widget.client.fidelise;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'PROGRAMME DE FIDÉLITÉ',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: AppColors.gris,
            ),
          ),
        ),

        // Carte de fidélité
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isFidele
                  ? [Colors.amber.shade300, Colors.amber.shade700]
                  : [Colors.grey.shade300, Colors.grey.shade500],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: (isFidele ? Colors.amber : Colors.grey).withOpacity(0.3),
                blurRadius: 10,
                spreadRadius: 1,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isFidele
                            ? 'CARTE DE FIDÉLITÉ'
                            : 'PROGRAMME DE FIDÉLITÉ',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isFidele
                            ? 'Client fidèle depuis le 01/01/2024'
                            : 'Client non inscrit au programme',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isFidele ? Icons.star : Icons.star_border,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (isFidele) ...[
                // Avantages pour clients fidèles
                Row(
                  children: [
                    const Icon(
                      Icons.discount_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Réduction de 5% sur tous les achats',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.card_giftcard,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Cadeau après 10 achats',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.event_available,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Invitations aux ventes privées',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                // Message pour non fidèles
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Le client n\'est pas encore inscrit au programme de fidélité',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Section informations supplémentaires
  Widget _buildAdditionalInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'INFORMATIONS COMPLÉMENTAIRES',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: AppColors.gris,
            ),
          ),
        ),

        // Grille d'informations complémentaires
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  // Colonne 1 - ID Client
                  Expanded(
                    child: _buildInfoItem(
                      icon: Icons.badge_outlined,
                      iconColor: Colors.purple,
                      label: 'ID Client',
                      value: widget.client.idClient ?? 'Non défini',
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Colonne 2 - Magasin
                  Expanded(
                    child: _buildInfoItem(
                      icon: Icons.store_outlined,
                      iconColor: Colors.indigo,
                      label: 'Magasin',
                      value: widget.client.nomMagasin,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Row(
                children: [
                  // Colonne 1 - ID Magasin
                  Expanded(
                    child: _buildInfoItem(
                      icon: Icons.qr_code,
                      iconColor: Colors.teal,
                      label: 'ID Magasin',
                      value: widget.client.idMagasin,
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Colonne 2 - Date de création
                  Expanded(
                    child: _buildInfoItem(
                      icon: Icons.date_range,
                      iconColor: Colors.amber.shade700,
                      label: 'Date de création',
                      value: _formatFirestoreDate(widget.client.date),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Boutons d'action en bas de la fenêtre
  Widget _buildActionButtons() {
    return Container(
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
      child: Column(
        children: [
          // Première rangée de boutons

          // Troisième rangée de boutons
          Row(
            children: [
              // Bouton Activer/Désactiver
              Expanded(
                child: _buildActionButton(
                  label: widget.client.isActive ? 'Désactiver' : 'Activer',
                  icon: widget.client.isActive
                      ? Icons.do_not_disturb_alt
                      : Icons.check_circle_outline,
                  backgroundColor:
                      widget.client.isActive ? Colors.orange : Colors.green,
                  onPressed: () =>
                      widget.onAction('toggle_status', widget.client),
                ),
              ),

              const SizedBox(width: 16),
              // Bouton Supprimer
              Expanded(
                child: _buildActionButton(
                  label: 'Supprimer',
                  icon: Icons.delete_outline,
                  backgroundColor: Colors.red.shade700,
                  onPressed: () => widget.onAction('delete', widget.client),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Widgets réutilisables
  Widget _buildStatusBadge(bool isActive, bool isFidele) {
    Color badgeColor;
    String badgeText;
    IconData badgeIcon;

    if (isFidele) {
      badgeColor = Colors.amber.shade700;
      badgeText = 'CLIENT FIDÈLE';
      badgeIcon = Icons.star_rounded;
    } else if (isActive) {
      badgeColor = AppColors.vert;
      badgeText = 'CLIENT ACTIF';
      badgeIcon = Icons.check_circle;
    } else {
      badgeColor = Colors.grey;
      badgeText = 'CLIENT INACTIF';
      badgeIcon = Icons.do_not_disturb_on;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: badgeColor.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            badgeIcon,
            color: badgeColor,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            badgeText,
            style: TextStyle(
              color: badgeColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    required Color backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: iconColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: iconColor.withOpacity(0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 16,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.gris,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color backgroundColor,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 45,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: Colors.white),
        label: Text(
          label,
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  // Méthodes utilitaires
  Color _getTypeColor(String type) {
    switch (type) {
      case 'Particulier':
        return Colors.blue;
      case 'Entreprise':
        return Colors.purple;
      case 'Revendeur':
        return Colors.teal;
      case 'VIP':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
