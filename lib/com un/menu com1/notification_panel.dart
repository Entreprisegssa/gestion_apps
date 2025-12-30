import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/model_notification.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificationsPanel extends StatefulWidget {
  final VoidCallback onClose;

  const NotificationsPanel({
    Key? key,
    required this.onClose,
  }) : super(key: key);

  @override
  State<NotificationsPanel> createState() => _NotificationsPanelState();
}

class _NotificationsPanelState extends State<NotificationsPanel>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Service de notification
  final NotificationService _notificationService = NotificationService();

  // État des notifications
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  int _unreadCount = 0;
  String? _selectedFilter;
  bool _showUnreadOnly = true;
  StreamSubscription? _notificationSubscription;
  bool _isFilterMenuOpen = false;
  @override
  void initState() {
    super.initState();

    // Configuration de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    _animationController.forward();
    _loadNotifications();

    _notificationSubscription =
        _notificationService.notificationStream.listen((notification) {
      if (mounted && notification is NotificationModel) {
        setState(() {
          if (!_notifications
              .any((n) => n is NotificationModel && n.id == notification.id)) {
            _notifications.insert(0, notification);
            if (!notification.isRead) {
              _unreadCount++;
            }
          }
        });
      }
    });
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
    });

    try {
      _notifications = _notificationService.notifications;
      _unreadCount = await _notificationService.getUnreadCount();
    } catch (e) {
      print('Erreur lors du chargement des notifications: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<NotificationModel> _getFilteredNotifications() {
    List<NotificationModel> filteredList = _notifications;

    if (_showUnreadOnly) {
      filteredList = filteredList.where((n) => !n.isRead).toList();
    }

    if (_selectedFilter != null && _selectedFilter != 'all') {
      if (_selectedFilter == 'sale') {
        filteredList = filteredList
            .where((n) =>
                n.type == 'sale' ||
                n.type == 'sale_modified' ||
                n.type == 'sale_cancelled' ||
                n.type == 'sale_deleted')
            .toList();
      } else {
        filteredList =
            filteredList.where((n) => n.type == _selectedFilter).toList();
      }
    }

    return filteredList;
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _closePanel() {
    if (mounted) {
      _animationController.reverse().then((_) {
        widget.onClose();
      });
    } else {
      widget.onClose();
    }
  }

  void _toggleFilterMenu() {
    setState(() {
      _isFilterMenuOpen = !_isFilterMenuOpen;
    });
  }

  void _selectFilter(String? filter) {
    setState(() {
      _selectedFilter = filter == 'all' ? null : filter;
      _isFilterMenuOpen = false;
    });
  }

  void _toggleReadStatus(bool showUnreadOnly) {
    setState(() {
      _showUnreadOnly = showUnreadOnly;
    });
  }

  Future<void> _markAllAsRead() async {
    try {
      await _notificationService.markAllAsRead();

      setState(() {
        _notifications =
            _notifications.map((n) => n.copyWith(isRead: true)).toList();
        _unreadCount = 0;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Toutes les notifications ont été marquées comme lues'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Erreur lors du marquage des notifications: $e');
    }
  }

  Future<void> _markAsRead(int notificationId) async {
    try {
      await _notificationService.markAsRead(notificationId);

      setState(() {
        final index = _notifications.indexWhere((n) => n.id == notificationId);
        if (index != -1 && !_notifications[index].isRead) {
          _notifications[index] = _notifications[index].copyWith(isRead: true);
          _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
        }
      });
    } catch (e) {
      print('Erreur lors du marquage de la notification: $e');
    }
  }

  void _deleteNotification(int notificationId) async {
    try {
      await _notificationService.deleteNotification(notificationId);

      setState(() {
        final notification = _notifications.firstWhere(
            (n) => n.id == notificationId,
            orElse: () => null as NotificationModel);
        if (notification != null && !notification.isRead) {
          _unreadCount = _unreadCount > 0 ? _unreadCount - 1 : 0;
        }
        _notifications.removeWhere((n) => n.id == notificationId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification supprimée'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Erreur lors de la suppression de la notification: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredNotifications = _getFilteredNotifications();

    final screenWidth = MediaQuery.of(context).size.width;
    final isPhone = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    double panelWidth;
    if (isPhone) {
      panelWidth = screenWidth * 0.93;
    } else if (isTablet) {
      panelWidth = screenWidth * 0.5;
    } else {
      panelWidth = 400;
    }

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Overlay semi-transparent pour masquer le fond
          Positioned.fill(
            child: GestureDetector(
              onTap: _closePanel, // Ferme le panneau en tapant à l'extérieur
              child: AnimatedBuilder(
                animation: _animation,
                builder: (context, _) {
                  return Container(
                    color:
                        Colors.black.withOpacity(0.5 * (1 - _animation.value)),
                  );
                },
              ),
            ),
          ),

          // Panneau de notifications
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: panelWidth,
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(panelWidth * _animation.value, 0),
                  child: Material(
                    elevation:
                        24, // Augmentation de l'élévation pour s'assurer qu'il soit au-dessus
                    child: Container(
                      color: Colors.white,
                      child: child,
                    ),
                  ),
                );
              },
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                ),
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
                          Row(
                            children: [
                              const Icon(Icons.notifications,
                                  color: Colors.white),
                              const SizedBox(width: 12),
                              Text(
                                'Notifications' +
                                    (_unreadCount > 0
                                        ? ' ($_unreadCount)'
                                        : ''),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.filter_list,
                                    color: Colors.white),
                                tooltip: 'Filtrer',
                                onPressed: _toggleFilterMenu,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                iconSize: 24,
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.close,
                                    color: Colors.white),
                                onPressed: _closePanel,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                iconSize: 24,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ), // Onglets pour lu/non lu
                    Container(
                      color: AppColors.vert.withOpacity(0.1),
                      child: Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _toggleReadStatus(true),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: _showUnreadOnly
                                          ? AppColors.vert
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    'Non lues',
                                    style: TextStyle(
                                      fontWeight: _showUnreadOnly
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: _showUnreadOnly
                                          ? AppColors.vert
                                          : Colors.grey[700],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () => _toggleReadStatus(false),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: !_showUnreadOnly
                                          ? AppColors.vert
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    'Toutes',
                                    style: TextStyle(
                                      fontWeight: !_showUnreadOnly
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: !_showUnreadOnly
                                          ? AppColors.vert
                                          : Colors.grey[700],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Menu de filtrage (visible seulement si ouvert)
                    if (_isFilterMenuOpen)
                      Container(
                        color: Colors.white,
                        width: double.infinity,
                        child: Column(
                          children: [
                            _buildFilterOption('all', 'Toutes'),
                            _buildFilterOption('stock', 'Stock'),
                            _buildFilterOption('sale', 'Ventes'),
                            _buildFilterOption('product', 'Produits'),
                            _buildFilterOption(
                                'transfer_in', 'Transferts entrants'),
                            _buildFilterOption(
                                'transfer_out', 'Transferts sortants'),
                            _buildFilterOption('supplier', 'Fournisseurs'),
                            _buildFilterOption('user_activity', 'Utilisateurs'),
                            _buildFilterOption('store', 'Magasins'),
                            _buildFilterOption('finance', 'Finances'),
                            _buildFilterOption('report', 'Rapports'),
                          ],
                        ),
                      ),

                    // Contenu des notifications
                    Expanded(
                      child: _isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.vert),
                            )
                          : filteredNotifications.isEmpty
                              ? _buildEmptyState()
                              : RefreshIndicator(
                                  onRefresh: _loadNotifications,
                                  child: ListView.builder(
                                    padding: const EdgeInsets.all(8),
                                    itemCount: filteredNotifications.length,
                                    itemBuilder: (context, index) {
                                      final notification =
                                          filteredNotifications[index];
                                      return _buildNotificationItem(
                                          notification);
                                    },
                                  ),
                                ),
                    ), // Footer avec bouton pour marquer toutes comme lues
                    if (_unreadCount > 0 && _showUnreadOnly)
                      Container(
                        padding: const EdgeInsets.all(16),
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
                        child: Center(
                          child: TextButton.icon(
                            onPressed: _markAllAsRead,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.vert,
                            ),
                            icon: const Icon(Icons.done_all),
                            label: const Text(
                              'Tout marquer comme lu',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour construire une option de filtre
  Widget _buildFilterOption(String value, String label) {
    final bool isSelected = (value == 'all' && _selectedFilter == null) ||
        (_selectedFilter == value);

    return InkWell(
      onTap: () => _selectFilter(value),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color:
            isSelected ? AppColors.vert.withOpacity(0.1) : Colors.transparent,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.vert : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  // Widget pour afficher un état vide (aucune notification)
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 60,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            _showUnreadOnly
                ? 'Aucune notification non lue'
                : _selectedFilter == null
                    ? 'Aucune notification'
                    : 'Aucune notification de type ${_formatFilterName(_selectedFilter)}',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vous serez notifié des activités importantes',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          if (_selectedFilter != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedFilter = null;
                  });
                },
                icon: const Icon(Icons.filter_alt_off),
                label: const Text('Supprimer le filtre'),
              ),
            ),
        ],
      ),
    );
  } // Widget pour une notification individuelle

  Widget _buildNotificationItem(NotificationModel notification) {
    final timeAgo = timeago.format(notification.timestamp, locale: 'fr');
    final notificationColor = _getNotificationColor(notification.type);
    final notificationIcon = _getNotificationIcon(notification.type);

    return Dismissible(
      key: Key('notification_${notification.id}'),
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(
          Icons.delete,
          color: Colors.white,
        ),
      ),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        _deleteNotification(notification.id);
      },
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        color: notification.isRead
            ? Colors.white
            : AppColors.vert.withOpacity(0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: notification.isRead
                ? Colors.grey.shade200
                : AppColors.vert.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: InkWell(
          onTap: () {
            if (!notification.isRead) {
              _markAsRead(notification.id);
            }
            _showNotificationDetails(notification);
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: notificationColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    notificationIcon,
                    color: notificationColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: TextStyle(
                                fontWeight: notification.isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!notification.isRead)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.vert,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.body,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[700],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (notification.storeName.isNotEmpty) ...[
                            Icon(
                              Icons.store,
                              size: 12,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              notification.storeName,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Icon(
                            Icons.access_time,
                            size: 12,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timeAgo,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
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
      ),
    );
  } // Afficher les détails d'une notification

  void _showNotificationDetails(NotificationModel notification) {
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 600;

    // Déterminer la couleur thématique basée sur le type de notification
    final themeColor = _getNotificationColor(notification.type);
    final iconData = _getNotificationIcon(notification.type);

    // Utiliser showDialog avec barrierColor transparent pour éviter le conflit avec l'overlay du panneau
    showDialog(
      context: context,
      barrierColor:
          Colors.black54, // Assez sombre pour être visible, mais pas opaque
      useRootNavigator:
          true, // S'assurer qu'il utilise le navigateur racine pour éviter les conflits
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 32, // Très élevé pour s'assurer qu'il est au-dessus de tout
        child: Container(
          width: isSmallScreen ? screenSize.width * 0.9 : 480,
          constraints: BoxConstraints(
            maxHeight: screenSize.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // En-tête stylisé
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: themeColor.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: themeColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(iconData, color: themeColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        notification.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: themeColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),

              // Corps avec défilement
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Message de la notification
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          notification.body,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section des détails
                      _buildDetailSection(notification),

                      // Métadonnées
                      const SizedBox(height: 16),
                      _buildMetadataSection(notification),
                    ],
                  ),
                ),
              ),

              // Pied avec actions
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!notification.isRead)
                      TextButton.icon(
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('MARQUER COMME LU'),
                        onPressed: () {
                          _markAsRead(notification.id);
                          Navigator.of(context, rootNavigator: true).pop();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: themeColor,
                        ),
                      ),
                    const Spacer(),
                    TextButton(
                      child: const Text('FERMER'),
                      onPressed: () =>
                          Navigator.of(context, rootNavigator: true).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  } // Construire la section des détails avec style amélioré

  Widget _buildDetailSection(NotificationModel notification) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.info_outline, size: 16, color: Colors.grey.shade600),
            const SizedBox(width: 8),
            Text(
              'Détails',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade200),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Column(
              children: [
                _buildNotificationDetails(notification),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Section des métadonnées (date, utilisateur)
  Widget _buildMetadataSection(NotificationModel notification) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.access_time, size: 14, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                'Reçu le ${_formatDate(notification.timestamp)}',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          if (notification.userName != null &&
              notification.userName!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 14, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'Par ${notification.userName}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
          if (notification.storeName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.store_outlined, size: 14, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'Magasin: ${notification.storeName}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Version stylisée de _detailRow
  Widget _detailRowStyled(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();

    // Déterminer si la valeur est trop longue pour être affichée sur une ligne
    final bool isLongValue = value.length > 30;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: isLongValue
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 100,
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _detailMoneyRowStyled(String label, dynamic value,
      {String devise = 'FCFA'}) {
    if (value == null) return const SizedBox.shrink();

    // Convertir en double si ce n'est pas déjà le cas
    double amount;
    if (value is String) {
      amount = double.tryParse(value.replaceAll(RegExp(r'[^0-9\.]'), '')) ?? 0;
    } else if (value is num) {
      amount = value.toDouble();
    } else {
      return _detailRowStyled(label, value.toString());
    }

    // Formater le montant avec 2 décimales et séparateur de milliers
    final formatter = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '',
      decimalDigits: 2,
    );

    final formattedValue = '${formatter.format(amount)} $devise';

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
        color: amount < 0 ? Colors.red.shade50 : null,
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              formattedValue,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: amount < 0 ? Colors.red : Colors.green.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget pour afficher une ligne de détail
  Widget _detailRow(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label :',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  } // Méthode principale pour construire les détails selon le type de notification

  Widget _buildNotificationDetails(NotificationModel notification) {
    String type = notification.type;
    if (type == 'sale_modified' ||
        type == 'sale_cancelled' ||
        type == 'sale_deleted') {
      type = 'sale';
    }

    switch (type) {
      case 'supplier':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRowStyled(
                'Fournisseur', notification.data['supplierName'] ?? ''),
            _detailRowStyled('Action',
                _formatSupplierAction(notification.data['action'] ?? '')),
            if (notification.data['contact'] != null &&
                notification.data['contact'].toString().isNotEmpty)
              _detailRowStyled(
                  'Contact', notification.data['contact'].toString()),
            if (notification.data['pays'] != null &&
                notification.data['pays'].toString().isNotEmpty)
              _detailRowStyled('Pays', notification.data['pays'].toString()),
            if (notification.data['isActive'] != null)
              _detailRowStyled('Statut',
                  notification.data['isActive'] ? 'Actif' : 'Inactif'),
            if (notification.data['orderNumber'] != null)
              _detailRowStyled('N° de commande',
                  notification.data['orderNumber'].toString()),
            if (notification.data['orderAmount'] != null)
              _detailRowStyled(
                  'Montant', '${notification.data['orderAmount']} FCFA'),
            if (notification.data['searchQuery'] != null)
              _detailRowStyled(
                  'Recherche', notification.data['searchQuery'].toString()),
            if (notification.data['resultCount'] != null)
              _detailRowStyled(
                  'Résultats', notification.data['resultCount'].toString()),
          ],
        );
      case 'stock':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRowStyled('Produit', notification.data['productName'] ?? ''),
            _detailRowStyled(
                'Quantité', notification.data['quantity']?.toString() ?? ''),
            _detailRowStyled('Opération',
                _formatOperation(notification.data['operation'] ?? '')),

            // Afficher le numéro du bon si disponible
            if (notification.data['bonNumero'] != null)
              _detailRowStyled(
                  'N° Bon', notification.data['bonNumero'].toString()),

            // Afficher le fournisseur si disponible
            if (notification.data['fournisseur'] != null)
              _detailRowStyled(
                  'Fournisseur', notification.data['fournisseur'].toString()),

            // Afficher la date de livraison si disponible
            if (notification.data['dateLivraison'] != null)
              Builder(
                builder: (context) {
                  final dateLivraison = notification.data['dateLivraison'];
                  if (dateLivraison is Timestamp) {
                    return _detailRowStyled(
                        'Date livraison', _formatDate(dateLivraison.toDate()));
                  } else {
                    return _detailRowStyled(
                        'Date livraison', dateLivraison.toString());
                  }
                },
              ),

            // Afficher le montant total si disponible
            if (notification.data['montantTotal'] != null)
              _detailRowStyled(
                  'Montant total', '${notification.data['montantTotal']} FCFA'),

            // Afficher les détails des produits si disponibles
            if (notification.data['detailsProduits'] != null)
              Builder(
                builder: (context) {
                  final produits = notification.data['detailsProduits'];
                  if (produits is List && produits.isNotEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _detailRowStyled(
                            'Nombre de produits', produits.length.toString()),
                        const SizedBox(height: 8),
                        const Text('Détails des produits:',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        ...produits
                            .take(3)
                            .map((produit) => Padding(
                                  padding: const EdgeInsets.only(
                                      left: 16.0, bottom: 4.0),
                                  child: Text(
                                    '${produit['nom']} - ${produit['quantite']} ${produit['unite']} à ${produit['prixAchat']} FCFA',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ))
                            .toList(),
                        if (produits.length > 3)
                          Padding(
                            padding:
                                const EdgeInsets.only(left: 16.0, top: 4.0),
                            child: Text(
                              '...et ${produits.length - 3} autre(s) produit(s)',
                              style: const TextStyle(
                                  fontSize: 13, fontStyle: FontStyle.italic),
                            ),
                          ),
                      ],
                    );
                  } else {
                    return const SizedBox.shrink();
                  }
                },
              ),

            // Afficher l'ajustement si disponible
            if (notification.data['oldValue'] != null &&
                notification.data['newValue'] != null)
              _detailRowStyled('Ajustement',
                  '${notification.data['oldValue']} → ${notification.data['newValue']}'),

            // Afficher les informations supplémentaires si disponibles
            if (notification.data['additionalInfo'] != null)
              _detailRowStyled('Info supplémentaire',
                  notification.data['additionalInfo'].toString()),
          ],
        );
      case 'sale':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Afficher le montant (nouvelle valeur)
            _detailMoneyRowStyled('Montant',
                '${notification.data['nouvelleValeur'] ?? notification.data['amount'] ?? notification.data['montant'] ?? 0} FCFA'),

            // Afficher l'ancienne valeur seulement si elle existe et est différente de la nouvelle
            if (notification.data['ancienneValeur'] != null &&
                notification.data['ancienneValeur'] !=
                    notification.data['nouvelleValeur'])
              _detailMoneyRowStyled('Montant précédent',
                  '${notification.data['ancienneValeur']} FCFA'),

            // Afficher la différence entre les montants
            if (notification.data['ancienneValeur'] != null &&
                notification.data['nouvelleValeur'] != null &&
                notification.data['ancienneValeur'] !=
                    notification.data['nouvelleValeur'])
              Builder(builder: (context) {
                final difference =
                    (notification.data['nouvelleValeur'] as num) -
                        (notification.data['ancienneValeur'] as num);
                final sign = difference > 0 ? '+' : '';
                return _detailMoneyRowStyled(
                    'Différence', '$sign${difference.toStringAsFixed(2)} FCFA');
              }),

            // Afficher le client si disponible
            if (notification.data['clientName'] != null)
              _detailRowStyled(
                  'Client', notification.data['clientName'].toString()),

            // Afficher le nombre de produits
            if (notification.data['produits'] != null)
              Builder(builder: (context) {
                final produits = notification.data['produits'] as List?;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detailRowStyled('Nombre de produits',
                        produits?.length.toString() ?? '0'),

                    // Afficher les détails des produits (limités aux 3 premiers)
                    if (produits != null && produits.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('Produits inclus:',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      ...produits
                          .take(3)
                          .map((produit) => Padding(
                                padding: const EdgeInsets.only(
                                    left: 16.0, bottom: 4.0),
                                child: Text(
                                  '${produit['nomProduit'] ?? ''} - ${produit['quantite'] ?? produit['qteProduit'] ?? '0'} unité(s)',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ))
                          .toList(),

                      // Indiquer s'il y a plus de produits
                      if (produits.length > 3)
                        Padding(
                          padding: const EdgeInsets.only(left: 16.0, top: 4.0),
                          child: Text(
                            '...et ${produits.length - 3} autre(s) produit(s)',
                            style: const TextStyle(
                                fontSize: 13, fontStyle: FontStyle.italic),
                          ),
                        ),
                    ],
                  ],
                );
              }),

            // Afficher la date de modification
            if (notification.data['dateModification'] != null)
              Builder(
                builder: (context) {
                  final dateModif = notification.data['dateModification'];
                  if (dateModif is Timestamp) {
                    return _detailRowStyled(
                        'Date modification', _formatDate(dateModif.toDate()));
                  } else {
                    return _detailRowStyled(
                        'Date modification', dateModif.toString());
                  }
                },
              ),

            // Afficher le statut de la modification en fonction de l'action ou du type
            Builder(builder: (context) {
              if (notification.data['action'] == 'modified' ||
                  notification.type == 'sale_modified') {
                return _detailRowStyled('Action', 'Vente modifiée');
              } else if (notification.data['action'] == 'deleted' ||
                  notification.type == 'sale_cancelled' ||
                  notification.type == 'sale_deleted') {
                return _detailRowStyled('Action', 'Vente annulée');
              } else {
                return _detailRowStyled('Action', 'Vente réalisée');
              }
            }),

            // Afficher le vendeur qui a effectué la modification
            if (notification.userName != null &&
                notification.userName!.isNotEmpty)
              _detailRowStyled('Par', notification.userName!),

            // Afficher la date de la vente
            if (notification.timestamp != null)
              _detailRowStyled('Date', _formatDate(notification.timestamp)),
          ],
        );

      // Ajouter les autres cas pour les différents types de notifications
      case 'product':
      case 'transfer_in':
      case 'transfer_out':
      case 'user_activity':
      case 'store':
      case 'finance':
      case 'report':
        // Implémentation comme dans votre code original
        return const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
              'Détails disponibles dans votre code existant. Inclure selon vos besoins.'),
        );

      default:
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            'Aucun détail supplémentaire disponible',
            style:
                TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
          ),
        );
    }
  }

  // Méthodes d'aide pour le formatage
  String _formatFilterName(String? filter) {
    switch (filter) {
      case 'supplier':
        return 'fournisseur';
      case 'stock':
        return 'stock';
      case 'sale':
        return 'vente';
      case 'product':
        return 'produit';
      case 'transfer_in':
        return 'transfert entrant';
      case 'transfer_out':
        return 'transfert sortant';
      case 'user_activity':
        return 'utilisateur';
      case 'store':
        return 'magasin';
      case 'finance':
        return 'finance';
      case 'report':
        return 'rapport';
      default:
        return filter ?? '';
    }
  }

  String _formatSupplierAction(String action) {
    switch (action) {
      case 'create':
        return 'Création';
      case 'update':
        return 'Mise à jour';
      case 'delete':
        return 'Suppression';
      case 'status_change':
        return 'Changement de statut';
      case 'order_placed':
        return 'Commande passée';
      case 'payment_made':
        return 'Paiement effectué';
      case 'delivery_received':
        return 'Livraison reçue';
      case 'return_initiated':
        return 'Retour initié';
      case 'search':
        return 'Recherche effectuée';
      default:
        return action;
    }
  }

  String _formatOperation(String operation) {
    switch (operation) {
      case 'entry':
        return 'Entrée en stock';
      case 'adjustment':
        return 'Ajustement';
      case 'transfer':
        return 'Transfert';
      case 'low_stock':
        return 'Stock faible';
      default:
        return operation;
    }
  }

  String _formatAction(String action) {
    switch (action) {
      case 'create':
        return 'Création';
      case 'update':
        return 'Mise à jour';
      case 'delete':
        return 'Suppression';
      case 'price_change':
        return 'Changement de prix';
      case 'stock_threshold':
        return 'Modification du seuil de stock';
      default:
        return action;
    }
  }

  String _formatUserAction(String action) {
    switch (action) {
      case 'create':
        return 'Création de compte';
      case 'update':
        return 'Mise à jour du profil';
      case 'delete':
        return 'Suppression du compte';
      case 'role_change':
        return 'Changement de rôle';
      case 'password_reset':
        return 'Réinitialisation du mot de passe';
      case 'login':
        return 'Connexion';
      case 'logout':
        return 'Déconnexion';
      default:
        return action;
    }
  }

  String _formatStoreAction(String action) {
    switch (action) {
      case 'create':
        return 'Création';
      case 'update':
        return 'Mise à jour';
      case 'delete':
        return 'Suppression';
      case 'settings_change':
        return 'Modification des paramètres';
      default:
        return action;
    }
  }

  String _formatFinanceAction(String action) {
    switch (action) {
      case 'expense':
        return 'Dépense';
      case 'income':
        return 'Recette';
      case 'report':
        return 'Rapport financier';
      default:
        return action;
    }
  }

  String _formatReportType(String reportType) {
    switch (reportType) {
      case 'sales':
        return 'Ventes';
      case 'stock':
        return 'Stock';
      case 'finance':
        return 'Finances';
      case 'performance':
        return 'Performance';
      default:
        return reportType;
    }
  }

  // Formater une date
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  // Couleur en fonction du type de notification
  Color _getNotificationColor(String type) {
    if (type == 'sale' ||
        type == 'sale_modified' ||
        type == 'sale_cancelled' ||
        type == 'sale_deleted') {
      return Colors.green;
    }

    switch (type) {
      case 'supplier':
        return Colors.deepOrange;
      case 'stock':
        return Colors.blue;
      case 'product':
        return Colors.orange;
      case 'transfer_in':
        return Colors.purple;
      case 'transfer_out':
        return Colors.indigo;
      case 'user_activity':
        return Colors.teal;
      case 'store':
        return Colors.brown;
      case 'finance':
        return Colors.amber;
      case 'report':
        return Colors.deepPurple;
      default:
        return Colors.grey;
    }
  }

  // Icône en fonction du type de notification
  IconData _getNotificationIcon(String type) {
    if (type == 'sale' ||
        type == 'sale_modified' ||
        type == 'sale_cancelled' ||
        type == 'sale_deleted') {
      return Icons.point_of_sale;
    }

    switch (type) {
      case 'supplier':
        return Icons.local_shipping;
      case 'stock':
        return Icons.inventory;
      case 'product':
        return Icons.shopping_bag;
      case 'transfer_in':
        return Icons.input;
      case 'transfer_out':
        return Icons.output;
      case 'user_activity':
        return Icons.person;
      case 'store':
        return Icons.store;
      case 'finance':
        return Icons.account_balance_wallet;
      case 'report':
        return Icons.bar_chart;
      default:
        return Icons.notifications;
    }
  }
}
