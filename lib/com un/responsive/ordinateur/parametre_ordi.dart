import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_setting.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ParametreOrdi extends StatefulWidget {
  const ParametreOrdi({super.key});

  @override
  State<ParametreOrdi> createState() => _ParametreOrdiState();
}

class _ParametreOrdiState extends State<ParametreOrdi> {
  // Variables pour les paramètres
  bool _notificationsEnabled = true;
  bool _stockAlertsEnabled = true;
  bool _isLoading = true;

  // Instance du service de paramètres
  final SettingsService _settingsService = SettingsService();

  // ID de l'utilisateur actuel
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadUserSettings();
  }

  // Chargement des paramètres de l'utilisateur
  Future<void> _loadUserSettings() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        setState(() {
          _userId = currentUser.uid;
        });

        // Récupérer les paramètres depuis Firestore
        final settings = await _settingsService.getUserSettings(_userId!);

        setState(() {
          _notificationsEnabled = settings['notificationsEnabled'] ?? true;
          _stockAlertsEnabled = settings['stockAlertsEnabled'] ?? true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des paramètres: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Mettre à jour un paramètre
  Future<void> _updateSetting(String settingName, dynamic value) async {
    if (_userId == null) return;

    try {
      await _settingsService.updateSetting(_userId!, settingName, value);
    } catch (e) {
      print('Erreur lors de la mise à jour du paramètre: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de la sauvegarde du paramètre'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Méthode pour réinitialiser le tutoriel
  Future<void> _resetTutorial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tutorial_completed', false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Le tutoriel a été réinitialisé. Il s\'affichera à votre prochaine connexion.',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.vert,
          duration: Duration(seconds: 4),
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
    } catch (e) {
      print('Erreur lors de la réinitialisation du tutoriel: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de la réinitialisation du tutoriel'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // En-tête centré et élégant
                _buildHeader(),

                const SizedBox(height: 40),

                // Section des paramètres
                _buildSettingsCard(),

                const SizedBox(height: 30),

                // Section À propos
                AboutSection(
                  items: [
                    AboutItem(
                      icon: Icons.apps_outlined,
                      title: 'Version',
                      value: 'v1.2.0',
                    ),
                    AboutItem(
                      icon: Icons.update_outlined,
                      title: 'Dernière mise à jour',
                      value: '11 mars 2025',
                    ),
                    AboutItem(
                      icon: Icons.mail_outline,
                      title: 'Support',
                      value: 'support@gestion_apps.com',
                      isLink: true,
                      onTap: () {
                        // Action pour contacter le support
                      },
                    ),
                  ],
                  onUpdateCheck: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Recherche de mises à jour...'),
                        backgroundColor: AppColors.vert,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // En-tête élégant et centré
  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.vert.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.settings,
            color: AppColors.vert,
            size: 36,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Paramètres',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Personnalisez votre expérience',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // Carte des paramètres
  Widget _buildSettingsCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Titre de la section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.settings_outlined,
                    color: AppColors.vert,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 16),
                const Text(
                  'PARAMÈTRES GÉNÉRAUX',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gris,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Notifications
          OptionSwitch(
            title: 'Notifications',
            subtitle: 'Recevoir des alertes et notifications',
            icon: Icons.notifications_outlined,
            value: _notificationsEnabled,
            onChanged: (value) {
              setState(() {
                _notificationsEnabled = value;
              });
              _updateSetting('notificationsEnabled', value);
            },
          ),

          const Divider(height: 1),

          // Alerte de stock
          OptionSwitch(
            title: 'Alerte de stock',
            subtitle: 'Avertir quand le stock est bas',
            icon: Icons.inventory_2_outlined,
            value: _stockAlertsEnabled,
            onChanged: (value) {
              setState(() {
                _stockAlertsEnabled = value;
              });
              _updateSetting('stockAlertsEnabled', value);
            },
          ),
        ],
      ),
    );
  }
}

// Classe OptionSwitch pour les options avec interrupteur
class OptionSwitch extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final Function(bool) onChanged;

  const OptionSwitch({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: AppColors.gris,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 14,
          color: Colors.grey,
        ),
      ),
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.vert.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: AppColors.vert,
          size: 24,
        ),
      ),
      value: value,
      activeColor: AppColors.vert,
      onChanged: onChanged,
    );
  }
}

// Classe AboutSection pour la section À propos
class AboutSection extends StatelessWidget {
  final List<AboutItem> items;
  final VoidCallback onUpdateCheck;

  const AboutSection({
    Key? key,
    required this.items,
    required this.onUpdateCheck,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Titre de la section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.info_outline,
                    color: AppColors.vert,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 16),
                const Text(
                  'À PROPOS',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gris,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Items à propos
          ...items.map((item) => _buildAboutItem(item)).toList(),

          const Divider(height: 1),

          // Bouton vérifier les mises à jour
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: ElevatedButton.icon(
              onPressed: onUpdateCheck,
              icon: const Icon(Icons.update),
              label: const Text('Vérifier les mises à jour'),
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: AppColors.vert,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutItem(AboutItem item) {
    return Column(
      children: [
        ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.vert.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              item.icon,
              color: AppColors.vert,
              size: 24,
            ),
          ),
          title: Text(
            item.title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: AppColors.gris,
            ),
          ),
          trailing: item.isLink
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.value,
                      style: TextStyle(
                        fontSize: 14,
                        color:
                            item.isLink ? AppColors.orange : Colors.grey[600],
                        fontWeight:
                            item.isLink ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                    if (item.isLink) const SizedBox(width: 4),
                    if (item.isLink)
                      Icon(
                        Icons.open_in_new,
                        size: 14,
                        color: AppColors.orange,
                      ),
                  ],
                )
              : Text(
                  item.value,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.normal,
                  ),
                ),
          onTap: item.isLink ? item.onTap : null,
        ),
        if (items.indexOf(item) < items.length - 1) const Divider(height: 1),
      ],
    );
  }
}

// Classe AboutItem pour un élément de la section À propos
class AboutItem {
  final IconData icon;
  final String title;
  final String value;
  final bool isLink;
  final VoidCallback? onTap;

  AboutItem({
    required this.icon,
    required this.title,
    required this.value,
    this.isLink = false,
    this.onTap,
  });
}
