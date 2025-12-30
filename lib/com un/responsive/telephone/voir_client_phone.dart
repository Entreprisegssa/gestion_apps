import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class VoirClientPhone extends StatefulWidget {
  final Client client;
  final Function(String, Client)
      onAction; // Callback pour les actions (historique, achat, etc.)

  const VoirClientPhone({
    Key? key,
    required this.client,
    required this.onAction,
  }) : super(key: key);

  @override
  State<VoirClientPhone> createState() => _VoirClientPhoneState();
}

class _VoirClientPhoneState extends State<VoirClientPhone> {
  // Format pour les montants
  final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'fr_FR',
    symbol: 'FCFA',
    decimalDigits: 0,
  );

  // Formater la date
  String _formatDate(DateTime? date) {
    if (date == null) return 'Jamais';
    final DateFormat formatter = DateFormat('dd/MM/yyyy');
    return formatter.format(date);
  }

  String _formatFirestoreDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Date inconnue';
    return _formatDate(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.95, // Commence à 95% de la hauteur de l'écran
      minChildSize: 0.5, // Peut être réduit à 50% minimum
      maxChildSize: 0.98, // Peut être étendu jusqu'à 98% maximum
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Poignée du bottom sheet
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // En-tête avec titre
                // NOUVEAU - En-tête simplifié dans le style de la carte de fidélité
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Color(0xFFEEEEEE),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Client : ${widget.client.nomClient}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Color(
                            0xFF33C759), // Couleur verte comme dans la carte de fidélité
                      ),
                    ),
                  ),
                ),

                // Contenu du formulaire avec défilement
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Section photo et informations principales
                        _buildHeaderSection(),

                        // Section des statistiques
                        _buildStatisticsSection(),

                        // Section client fidèle
                        _buildLoyaltySection(),

                        // Section informations supplémentaires
                        _buildAdditionalInfoSection(),

                        // Ajouter un espace en bas pour que tout soit visible
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Boutons d'action flottants en bas
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildActionButtons(),
            ),
          ],
        ),
      ),
    );
  }

  // Section en-tête avec photo et informations principales
  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.center,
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
                    size: 50,
                    color: Colors.grey,
                  )
                : null,
          ),

          const SizedBox(height: 16),

          // Nom du client
          Text(
            widget.client.nomClient.toUpperCase(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.gris,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          // Type de client
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getTypeColor(widget.client.typeClient).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _getTypeColor(widget.client.typeClient).withOpacity(0.5),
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
            mainAxisAlignment: MainAxisAlignment.center,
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
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                widget.client.contact,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.gris,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Ville
          if (widget.client.ville.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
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
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  widget.client.ville,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.gris,
                  ),
                ),
              ],
            ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),

          // Badges d'état
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // État du client (actif/inactif)
              _buildStatusBadge(
                widget.client.isActive,
                widget.client.fidelise,
              ),

              const SizedBox(height: 8),

              // Date d'inscription
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_today,
                      size: 12, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(
                    'Inscrit le ${_formatFirestoreDate(widget.client.date)}',
                    style: TextStyle(
                      fontSize: 12,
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

  // Section des statistiques d'achat
  Widget _buildStatisticsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12, left: 4),
            child: Text(
              'STATISTIQUES D\'ACHAT',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: AppColors.gris,
              ),
            ),
          ),

          // Cartes de statistiques - version mobile (empilées)
          Column(
            children: [
              // Nombre d'achats
              _buildStatCard(
                icon: Icons.shopping_bag_outlined,
                iconColor: Colors.blue,
                value: widget.client.nombreAchats.toString(),
                label: 'Achats',
                backgroundColor: Colors.blue.withOpacity(0.05),
              ),

              const SizedBox(height: 10),

              // Montant total
              _buildStatCard(
                icon: Icons.payments_outlined,
                iconColor: AppColors.vert,
                value:
                    _currencyFormatter.format(widget.client.montantTotalAchats),
                label: 'Total dépensé',
                backgroundColor: AppColors.vert.withOpacity(0.05),
              ),

              const SizedBox(height: 10),

              // Dernière visite
              _buildStatCard(
                icon: Icons.access_time,
                iconColor: Colors.orange,
                value: widget.client.derniereVisite != null
                    ? _formatDate(widget.client.derniereVisite)
                    : 'Jamais',
                label: 'Dernière visite',
                backgroundColor: Colors.orange.withOpacity(0.05),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Section carte de fidélité
  Widget _buildLoyaltySection() {
    final bool isFidele = widget.client.fidelise;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12, left: 4),
            child: Text(
              'PROGRAMME DE FIDÉLITÉ',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: AppColors.gris,
              ),
            ),
          ),

          // Carte de fidélité
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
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
                  color:
                      (isFidele ? Colors.amber : Colors.grey).withOpacity(0.3),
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isFidele
                                ? 'CARTE DE FIDÉLITÉ'
                                : 'PROGRAMME DE FIDÉLITÉ',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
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
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFidele ? Icons.star : Icons.star_border,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (isFidele) ...[
                  // Avantages pour clients fidèles
                  Row(
                    children: [
                      const Icon(
                        Icons.discount_outlined,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Réduction de 5% sur tous les achats',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Cadeau après 10 achats',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.event_available,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Invitations aux ventes privées',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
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
                          size: 16,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Le client n\'est pas encore inscrit au programme de fidélité',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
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
      ),
    );
  }

  // Section informations supplémentaires
  Widget _buildAdditionalInfoSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12, left: 4),
            child: Text(
              'INFORMATIONS COMPLÉMENTAIRES',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
                color: AppColors.gris,
              ),
            ),
          ),

          // Informations complémentaires
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                // ID Client
                _buildInfoItem(
                  icon: Icons.badge_outlined,
                  iconColor: Colors.purple,
                  label: 'ID Client',
                  value: widget.client.idClient ?? 'Non défini',
                ),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Magasin
                _buildInfoItem(
                  icon: Icons.store_outlined,
                  iconColor: Colors.indigo,
                  label: 'Magasin',
                  value: widget.client.nomMagasin,
                ),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // ID Magasin
                _buildInfoItem(
                  icon: Icons.qr_code,
                  iconColor: Colors.teal,
                  label: 'ID Magasin',
                  value: widget.client.idMagasin,
                ),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),

                // Date de création
                _buildInfoItem(
                  icon: Icons.date_range,
                  iconColor: Colors.amber.shade700,
                  label: 'Date de création',
                  value: _formatFirestoreDate(widget.client.date),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Boutons d'action en bas de la fenêtre
  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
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
              onPressed: () => widget.onAction('toggle_status', widget.client),
            ),
          ),

          const SizedBox(width: 12),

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
            size: 14,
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
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: iconColor.withOpacity(0.3)),
      ),
      child: Row(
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
                    color: iconColor.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ],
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
            size: 14,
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
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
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
      height: 40,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16, color: Colors.white),
        label: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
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
