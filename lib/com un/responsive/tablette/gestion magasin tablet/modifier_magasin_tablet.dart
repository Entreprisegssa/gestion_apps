import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selecteur_utilisateur.dart';
import 'package:gestion_apps/com%20un/models/new_select_widget.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20magasin%20ordi/ajouter_magasin_ordi.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModifierMagasinTablet extends StatefulWidget {
  final Magasin magasin;
  final Function(Map<String, dynamic>) onModified;
  final VoidCallback onClose;
  final String? photoUrl;
  final MagasinFormController? magasinFormController;

  const ModifierMagasinTablet({
    Key? key,
    required this.magasin,
    required this.onModified,
    required this.onClose,
    this.photoUrl,
    this.magasinFormController,
  }) : super(key: key);

  @override
  State<ModifierMagasinTablet> createState() => _ModifierMagasinTabletState();
}

class _ModifierMagasinTabletState extends State<ModifierMagasinTablet>
    with SingleTickerProviderStateMixin {
  // Animation
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Contrôleurs et services
  final TextEditingController _nomController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final NotificationService _notificationService = NotificationService();

  // États du formulaire
  String? _selectedVille;
  String? _selectedImage;
  String? _selectedCategoryMagasin;
  bool _affecterEmployers = false;
  List<String> _selectedEmployers = [];
  List<String> _initialEmployers = [];
  bool _isSaving = false;
  bool _isLoadingUsers = false;

  // Instances des bases de données
  final DonneeUsers _dbUsers = DonneeUsers();
  final DonneesMagasins _typeMagasin = DonneesMagasins();
  final DonneesTableau _donneesvilles = DonneesTableau();

  // Gestion des utilisateurs
  List<User> _availableUsers = [];
  List<User> _assignedUsers = [];
  List<String> _types = [];
  List<String> _villes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _types = _typeMagasin.getMagasinParType();

    debugPrint('=== INITIALISATION MODIFICATION MAGASIN TABLET ===');
    debugPrint(
      'MAGASIN: ID=${widget.magasin.id}, Nom=${widget.magasin.nom}, Type=${widget.magasin.type}',
    );
    debugPrint('EMPLOYERS INITIAL: ${widget.magasin.employers}');

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();
    _initializeData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nomController.dispose();
    super.dispose();
  }

  /// Obtenir une description détaillée du type de magasin
  String _getTypeDescription(String type) {
    switch (type) {
      case 'Magasin Principal':
        return 'Siège social • Gestion complète • Utilisateurs Classique';
      case 'Magasin Central':
        return 'Hub régional • Distribution • Utilisateurs Classique';
      case 'Sous magasin':
        return 'Point de vente local • Utilisateurs Classique';
      default:
        return 'Type de magasin non reconnu';
    }
  }

  /// Obtenir l'icône du type de magasin
  IconData _getMagasinTypeIcon(String? magasinType) {
    switch (magasinType) {
      case 'Magasin Principal':
        return Icons.store;
      case 'Magasin Central':
        return Icons.storefront;
      case 'Sous magasin':
        return Icons.store_mall_directory;
      default:
        return Icons.business;
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.red[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _showSuccessSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.green[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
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

  Future<void> _initializeData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('🔄 [TABLET] DÉBUT INITIALISATION');

      await _chargerVilles();

      _nomController.text = widget.magasin.nom;
      _selectedVille = widget.magasin.ville;
      _selectedImage = widget.photoUrl;
      _selectedCategoryMagasin = widget.magasin.type;

      debugPrint('📋 [TABLET] DONNÉES MAGASIN:');
      debugPrint('   Nom: ${widget.magasin.nom}');
      debugPrint('   Ville: ${widget.magasin.ville}');
      debugPrint('   Type: ${widget.magasin.type}');

      if (widget.magasin.employers != null &&
          widget.magasin.employers!.isNotEmpty) {
        debugPrint(
          '👥 [TABLET] EMPLOYÉS EXISTANTS: ${widget.magasin.employers!.length}',
        );

        _initialEmployers = List<String>.from(widget.magasin.employers!);
        _selectedEmployers = List<String>.from(widget.magasin.employers!);

        setState(() {
          _affecterEmployers = true;
        });
      } else {
        _initialEmployers = [];
        _selectedEmployers = [];
        _affecterEmployers = false;
      }

      await _loadUsersForMagasinType();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        debugPrint('✅ [TABLET] INITIALISATION TERMINÉE');
      }
    } catch (e) {
      debugPrint('❌ [TABLET] ERREUR INITIALISATION: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackBar('Erreur lors du chargement des données');
      }
    }
  }

  Future<void> _chargerVilles() async {
    try {
      _villes = _donneesvilles.ville;
      debugPrint('🏙️ [TABLET] ${_villes.length} villes chargées');
    } catch (e) {
      debugPrint('❌ [TABLET] Erreur chargement villes: $e');
      _villes = [];
    }
  }

  /// Charger les utilisateurs Classique pour le magasin
  Future<void> _loadUsersForMagasinType() async {
    if (_selectedCategoryMagasin == null) {
      setState(() {
        _availableUsers = [];
        _assignedUsers = [];
      });
      return;
    }

    setState(() {
      _isLoadingUsers = true;
      _availableUsers = [];
      _assignedUsers = [];
    });

    try {
      debugPrint('🔍 [TABLET] Recherche utilisateurs Classique');

      // Récupérer les utilisateurs affectés
      final assignedUserIds = widget.magasin.employers ?? [];
      List<User> assignedUsers = [];

      for (String userId in assignedUserIds) {
        try {
          final userDoc = await FirebaseFirestore.instance
              .collection('appsusers')
              .doc(userId)
              .get();

          if (userDoc.exists) {
            final userData = userDoc.data()!;
            final user = User(
              idUtilisateur: userId,
              nomUtilisateur:
                  userData['nomUtilisateur'] ?? 'Utilisateur inconnu',
              photoUrl: userData['photoUrl'] ?? '',
              rolesInternes: List<String>.from(userData['rolesInternes'] ?? []),
              rolesSuperUsers: List<String>.from(
                userData['rolesSuperUsers'] ?? [],
              ),
              telephone: userData['telephone'] ?? '',
              estEnLigne: userData['estEnLigne'] ?? false,
              estInterne: userData['estInterne'] ?? false,
              ville: userData['ville'] ?? '',
              rolesExternes: List<String>.from(userData['rolesExternes'] ?? []),
              password: "",
              date: userData['date'] != null
                  ? Timestamp.fromDate(DateTime.parse(userData['date']))
                  : Timestamp.fromDate(DateTime.now()),
              userType: userData['userType'] ?? 'CLASSIQUE',
            );

            assignedUsers.add(user);
          }
        } catch (e) {
          debugPrint('❌ [TABLET] Erreur récupération utilisateur $userId: $e');
        }
      }

      // Récupérer utilisateurs Classique disponibles
      final allInternalUsers = await _dbUsers
          .getUtilisateursInternesNonAffectesAsync();

      final allAvailableUsers = allInternalUsers.whereType<User>().where((
        user,
      ) {
        final userType = user.userType;
        return userType == null || userType == 'CLASSIQUE' || userType.isEmpty;
      }).toList();

      // Filtrer pour exclure ceux déjà affectés
      final filteredAvailableUsers = allAvailableUsers.where((user) {
        return !assignedUserIds.contains(user.idUtilisateur);
      }).toList();

      setState(() {
        _assignedUsers = assignedUsers;
        _availableUsers = filteredAvailableUsers;
        _isLoadingUsers = false;
      });

      debugPrint(
        '✅ [TABLET] ${assignedUsers.length} affectés, ${filteredAvailableUsers.length} disponibles',
      );
    } catch (e) {
      debugPrint('❌ [TABLET] Erreur chargement: $e');
      setState(() {
        _isLoadingUsers = false;
      });
      _showErrorSnackBar('Erreur lors du chargement des utilisateurs');
    }
  }

  Future<void> _updateUserAssignments(
    String magasinId,
    List<String> addedUsers,
    List<String> removedUsers,
  ) async {
    final batch = FirebaseFirestore.instance.batch();

    debugPrint('🔄 [TABLET] MISE À JOUR AFFECTATIONS:');
    debugPrint('   Ajoutés: ${addedUsers.length}');
    debugPrint('   Retirés: ${removedUsers.length}');

    // Ajouter le magasin aux nouveaux utilisateurs
    for (final userId in addedUsers) {
      final userRef = FirebaseFirestore.instance
          .collection('appsusers')
          .doc(userId);

      try {
        final userDoc = await userRef.get();
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          List<String> magasins = [];

          if (userData.containsKey('magasins')) {
            magasins = List<String>.from(userData['magasins']);
          }

          if (!magasins.contains(magasinId)) {
            magasins.add(magasinId);

            batch.update(userRef, {
              'magasins': magasins,
              'isAffectedToMagasin': true,
              'currentMagasinId': magasinId,
              'dateAffectation': DateTime.now(),
              'lastModified': DateTime.now(),
            });
          }
        }
      } catch (e) {
        debugPrint('❌ [TABLET] Erreur ajout utilisateur $userId: $e');
      }
    }

    // Retirer le magasin des utilisateurs retirés
    for (final userId in removedUsers) {
      final userRef = FirebaseFirestore.instance
          .collection('appsusers')
          .doc(userId);

      try {
        final userDoc = await userRef.get();
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          List<String> magasins = [];

          if (userData.containsKey('magasins')) {
            magasins = List<String>.from(userData['magasins']);
          }

          if (magasins.contains(magasinId)) {
            magasins.remove(magasinId);

            Map<String, dynamic> updateData = {
              'magasins': magasins,
              'lastModified': DateTime.now(),
            };

            if (magasins.isEmpty) {
              updateData['isAffectedToMagasin'] = false;
              updateData['currentMagasinId'] = FieldValue.delete();
              updateData['dateAffectation'] = FieldValue.delete();
            } else {
              updateData['currentMagasinId'] = magasins.last;
            }

            batch.update(userRef, updateData);
          }
        }
      } catch (e) {
        debugPrint('❌ [TABLET] Erreur retrait utilisateur $userId: $e');
      }
    }

    await batch.commit();
    debugPrint('✅ [TABLET] AFFECTATIONS MISES À JOUR');
  }

  bool _validateBeforeSave() {
    if (_nomController.text.trim().isEmpty) {
      _showErrorSnackBar('Veuillez saisir le nom du magasin');
      return false;
    }

    if (_selectedVille == null) {
      _showErrorSnackBar('Veuillez sélectionner une ville');
      return false;
    }

    if (_selectedCategoryMagasin == null) {
      _showErrorSnackBar('Veuillez sélectionner un type de magasin');
      return false;
    }

    return true;
  }

  Future<void> _saveModifications() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_validateBeforeSave()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      debugPrint('💾 [TABLET] DÉBUT SAUVEGARDE');

      // Identifier les changements d'utilisateurs
      List<String> addedUsers = [];
      List<String> removedUsers = [];

      for (String userId in _selectedEmployers) {
        if (!_initialEmployers.contains(userId)) {
          addedUsers.add(userId);
        }
      }

      for (String userId in _initialEmployers) {
        if (!_selectedEmployers.contains(userId)) {
          removedUsers.add(userId);
        }
      }

      // Mise à jour des affectations utilisateurs
      if (addedUsers.isNotEmpty || removedUsers.isNotEmpty) {
        await _updateUserAssignments(
          widget.magasin.id,
          addedUsers,
          removedUsers,
        );
      }

      // Préparer les modifications pour notification
      List<String> modifications = [];

      if (widget.magasin.nom != _nomController.text.trim()) {
        modifications.add(
          'nom: "${widget.magasin.nom}" → "${_nomController.text.trim()}"',
        );
      }

      if (widget.magasin.ville != _selectedVille) {
        modifications.add(
          'ville: "${widget.magasin.ville}" → "$_selectedVille"',
        );
      }

      if (widget.magasin.type != _selectedCategoryMagasin) {
        modifications.add(
          'type: "${widget.magasin.type}" → "$_selectedCategoryMagasin"',
        );
      }

      if (addedUsers.isNotEmpty || removedUsers.isNotEmpty) {
        if (addedUsers.isNotEmpty) {
          modifications.add('employés ajoutés: ${addedUsers.length}');
        }
        if (removedUsers.isNotEmpty) {
          modifications.add('employés retirés: ${removedUsers.length}');
        }
      }

      // Créer notification si des modifications existent
      if (modifications.isNotEmpty) {
        await _notificationService.createStoreNotification(
          storeId: widget.magasin.id,
          storeName: _nomController.text.trim(),
          action: 'update',
          additionalData: {
            'changes': modifications,
            'modifiedAt': DateTime.now().toIso8601String(),
            'addedEmployees': addedUsers,
            'removedEmployees': removedUsers,
          },
        );
      }

      // Mettre à jour le document Firestore
      final updateData = {
        'nom': _nomController.text.trim(),
        'ville': _selectedVille ?? '',
        'typeMagasin': _selectedCategoryMagasin ?? '',
        'type': _selectedCategoryMagasin ?? '',
        'image': _selectedImage ?? '',
        'photoUrl': _selectedImage ?? '',
        'employes': _affecterEmployers ? _selectedEmployers : [],
        'employers': _affecterEmployers ? _selectedEmployers : [],
        'nombreEmployes': _affecterEmployers ? _selectedEmployers.length : 0,
        'dateModification': DateTime.now(),
        'lastModified': DateTime.now(),
        'requiredUserType': 'CLASSIQUE',
        'categorieEtablissement': 'magasin',
      };

      await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasin.id)
          .update(updateData);

      if (mounted) {
        Map<String, dynamic> magasinData = {
          'id': widget.magasin.id,
          'nom': _nomController.text.trim(),
          'ville': _selectedVille ?? '',
          'typeMagasin': _selectedCategoryMagasin ?? '',
          'type': _selectedCategoryMagasin ?? '',
          'image': _selectedImage ?? '',
          'photoUrl': _selectedImage ?? '',
          'employes': _affecterEmployers ? _selectedEmployers : [],
          'employers': _affecterEmployers ? _selectedEmployers : [],
          'nombreEmployes': _affecterEmployers ? _selectedEmployers.length : 0,
          'requiredUserType': 'CLASSIQUE',
        };

        widget.magasinFormController?.refreshUsers();
        widget.onModified(magasinData);

        _showSuccessSnackBar('Magasin modifié avec succès !');

        debugPrint('✅ [TABLET] SAUVEGARDE TERMINÉE');
        _closePanel();
      }
    } catch (e) {
      debugPrint('❌ [TABLET] Erreur sauvegarde: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors de la mise à jour: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeAssignmentSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              children: [
                Icon(Icons.people_outline, color: AppColors.orange, size: 20),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AFFECTER DES EMPLOYÉS',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gris,
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.business_center,
                            size: 14,
                            color: Color(0xFF4CAF50),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Utilisateurs Classique',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF4CAF50),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _affecterEmployers,
                  onChanged: _selectedCategoryMagasin == null
                      ? null
                      : (value) {
                          setState(() {
                            _affecterEmployers = value;
                            if (!value) {
                              _selectedEmployers = [];
                            } else {
                              _loadUsersForMagasinType();
                            }
                          });
                        },
                  activeColor: AppColors.orange,
                ),
              ],
            ),
          ),
          if (_affecterEmployers && _selectedCategoryMagasin != null) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: _isLoadingUsers
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: CircularProgressIndicator(
                          color: AppColors.orange,
                        ),
                      ),
                    )
                  : _buildUserSelectionContent(),
            ),
          ] else if (_affecterEmployers &&
              _selectedCategoryMagasin == null) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[600], size: 24),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Veuillez d\'abord sélectionner un type de magasin',
                        style: TextStyle(fontSize: 13, color: Colors.blue),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUserSelectionContent() {
    List<User> allUsers = [..._assignedUsers, ..._availableUsers];

    if (allUsers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.orange[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.orange[200]!),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange[600], size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Aucun utilisateur Classique disponible.',
                style: TextStyle(fontSize: 12, color: Colors.orange[700]),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.business_center,
                size: 16,
                color: Color(0xFF4CAF50),
              ),
              const SizedBox(width: 8),
              Text(
                '${allUsers.length} utilisateur(s) Classique',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4CAF50),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.5,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: allUsers.length,
          itemBuilder: (context, index) {
            final user = allUsers[index];
            final isSelected = _selectedEmployers.contains(user.idUtilisateur);

            return ModelSelecteurUtilisateur(
              nom: user.nomUtilisateur,
              ville: user.ville,
              telephone: user.telephone,
              userTypeString: user.userType,
              avatar: CircleAvatar(
                backgroundImage:
                    user.photoUrl.isNotEmpty && user.photoUrl.startsWith('http')
                    ? NetworkImage(user.photoUrl) as ImageProvider
                    : const AssetImage('assets/images/3977410_14054.jpg'),
                backgroundColor: Colors.grey[200],
                child:
                    user.photoUrl.isEmpty || !user.photoUrl.startsWith('http')
                    ? Text(
                        user.nomUtilisateur.isNotEmpty
                            ? user.nomUtilisateur[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Color(0xFF4CAF50),
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedEmployers.remove(user.idUtilisateur);
                  } else {
                    _selectedEmployers.add(user.idUtilisateur);
                  }
                });
              },
            );
          },
        ),
      ],
    );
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
          width: MediaQuery.of(context).size.width * 0.9,
          child: Transform.translate(
            offset: Offset(
              MediaQuery.of(context).size.width * 0.5 * _animation.value,
              0,
            ),
            child: Material(
              elevation: 16,
              child: Container(color: Colors.white, child: child),
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey[50]!, Colors.white],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.gris, AppColors.gris.withOpacity(0.8)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gris.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'MODIFIER MAGASIN',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.magasin.nom,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 24,
                    ),
                    onPressed: _closePanel,
                  ),
                ],
              ),
            ),

            // Contenu
            Expanded(
              child: _isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(color: AppColors.orange),
                          const SizedBox(height: 16),
                          Text(
                            'Chargement des données...',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Informations de base
                            _buildSection(
                              title: 'Informations de base',
                              icon: Icons.info_outline,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _nomController,
                                  hint: 'Exemple : Magasin Centre-Ville',
                                  prefixIcon: Icons.store_outlined,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                ChampsSelectionAvecRecherche(
                                  availableOptions: _villes,
                                  selectedOption: _selectedVille,
                                  onOptionSelected: (value) {
                                    setState(() {
                                      _selectedVille = value;
                                    });
                                  },
                                  hint: 'Sélectionner une ville',
                                  searchHint: 'Rechercher une ville...',
                                  dialogTitle: 'Sélectionner une ville',
                                  prefixIcon: Icons.location_city_outlined,
                                  showSuffixIcon: false,
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Type de magasin
                            _buildSection(
                              title: 'Type de magasin',
                              icon: Icons.category_outlined,
                              children: [
                                SelectionTypeMagasin(
                                  selectedType: _selectedCategoryMagasin,
                                  onTypeSelected: (type) {
                                    setState(() {
                                      _selectedCategoryMagasin = type;
                                      _selectedEmployers = [];
                                      _availableUsers = [];
                                      _assignedUsers = [];

                                      if (_affecterEmployers && type != null) {
                                        _loadUsersForMagasinType();
                                      }
                                    });
                                  },
                                ),
                                if (_selectedCategoryMagasin != null) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.green[50],
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.green[200]!,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          _getMagasinTypeIcon(
                                            _selectedCategoryMagasin,
                                          ),
                                          color: Colors.green[600],
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _getTypeDescription(
                                              _selectedCategoryMagasin!,
                                            ),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.green[700],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Affectation des employés
                            _buildEmployeeAssignmentSection(),

                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
            ),

            // Boutons d'action
            Container(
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
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : _closePanel,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(
                            color: _isSaving
                                ? Colors.grey[300]!
                                : AppColors.gris,
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'ANNULER',
                          style: TextStyle(
                            color: _isSaving
                                ? Colors.grey[400]
                                : AppColors.gris,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveModifications,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isSaving
                              ? Colors.grey
                              : AppColors.vert,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isSaving) ...[
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ] else ...[
                              const Icon(
                                Icons.save_outlined,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              _isSaving ? 'SAUVEGARDE...' : 'MODIFIER',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
