import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/initialiser_produit_magasin.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_selecteur_utilisateur.dart';
import 'package:gestion_apps/com%20un/models/new_select_widget.dart';
import 'package:gestion_apps/variable/couleur.dart';

class MagasinFormController {
  Function? refreshUsersCallback;

  void refreshUsers() {
    if (refreshUsersCallback != null) {
      refreshUsersCallback!();
    }
  }
}

class AjouterMagasinPhone extends StatefulWidget {
  final Function() onMagasinSaved;
  final MagasinFormController controller;

  const AjouterMagasinPhone({
    super.key,
    required this.onMagasinSaved,
    required this.controller,
  });

  @override
  State<AjouterMagasinPhone> createState() => _AjouterMagasinPhoneState();
}

class _AjouterMagasinPhoneState extends State<AjouterMagasinPhone> {
  final TextEditingController _nomController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String? _selectedVille;
  String? _selectedCategoryMagasin;
  bool _migrerUtilisateur = false;
  List<String> _selectedEmployers = [];
  bool _isSaving = false;
  bool _isLoadingUsers = false;

  final DonneesTableau _donneesvilles = DonneesTableau();
  final DonneeUsers _donneeUsers = DonneeUsers();
  List<String> _villes = [];
  List<User> _availableUsers = [];

  final LimitsService _limitsService = LimitsService();
  final String _defaultAssetImage = 'assets/images/3977410_14054.jpg';

  @override
  void dispose() {
    _nomController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    widget.controller.refreshUsersCallback = _loadUsersBasedOnMagasinType;
    _initializeData();
    _migrateExistingUsers();
  }

  Future<User?> _getCurrentUser() async {
    try {
      final firebaseUser = auth.FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) return null;

      final userDoc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(firebaseUser.uid)
          .get();

      if (!userDoc.exists) return null;

      return User(
        idUtilisateur: firebaseUser.uid,
        nomUtilisateur: userDoc.data()?['nomUtilisateur'] ?? '',
        photoUrl: userDoc.data()?['photoUrl'] ?? '',
        rolesInternes: List<String>.from(
          userDoc.data()?['rolesInternes'] ?? [],
        ),
        rolesSuperUsers: List<String>.from(
          userDoc.data()?['rolesSuperUsers'] ?? [],
        ),
        telephone: userDoc.data()?['telephone'] ?? '',
        estEnLigne: userDoc.data()?['estEnLigne'] ?? false,
        estInterne: userDoc.data()?['estInterne'] ?? false,
        ville: userDoc.data()?['ville'] ?? '',
        rolesExternes: List<String>.from(
          userDoc.data()?['rolesExternes'] ?? [],
        ),
        password: "",
        date: userDoc.data()?['date'] != null
            ? Timestamp.fromDate(DateTime.parse(userDoc.data()?['date']))
            : Timestamp.fromDate(DateTime.now()),
        userType: userDoc.data()?['userType'],
      );
    } catch (e) {
      debugPrint('[MOBILE] Erreur récupération utilisateur actuel: $e');
      return null;
    }
  }

  /// Obtenir une description courte du type de magasin (adaptée mobile)
  String _getTypeDescriptionMobile(String type) {
    switch (type) {
      case 'Magasin Principal':
        return 'Siège • Gestion complète • Utilisateurs Classique';
      case 'Magasin Central':
        return 'Hub régional • Distribution • Utilisateurs Classique';
      case 'Sous magasin':
        return 'Point de vente local • Utilisateurs Classique';
      default:
        return 'Type de magasin non reconnu';
    }
  }

  /// Charger les utilisateurs Classique
  Future<void> _loadUsersBasedOnMagasinType() async {
    if (_selectedCategoryMagasin == null) {
      setState(() {
        _availableUsers = [];
      });
      return;
    }

    setState(() {
      _isLoadingUsers = true;
      _availableUsers = [];
      _selectedEmployers = [];
    });

    try {
      debugPrint('🔍 [MOBILE] Recherche utilisateurs Classique');

      final allInternalUsers = await _donneeUsers
          .getUtilisateursInternesNonAffectesAsync();

      final filteredUsers = allInternalUsers.where((user) {
        if (user == null) return false;
        final typedUser = user as User;
        return typedUser.userType == 'CLASSIQUE' ||
            typedUser.userType == null ||
            typedUser.userType == '';
      }).toList();

      setState(() {
        _availableUsers = filteredUsers;
        _isLoadingUsers = false;
      });

      debugPrint(
        '✅ [MOBILE] ${filteredUsers.length} utilisateurs Classique trouvés',
      );
    } catch (e) {
      debugPrint('❌ [MOBILE] Erreur chargement utilisateurs: $e');
      setState(() {
        _isLoadingUsers = false;
      });
      _showErrorSnackBar('Erreur lors du chargement des utilisateurs');
    }
  }

  /// Migrer les utilisateurs existants
  Future<void> _migrateExistingUsers() async {
    try {
      debugPrint('🔄 [MOBILE] Début migration utilisateurs...');

      final batch = FirebaseFirestore.instance.batch();
      final usersSnapshot = await FirebaseFirestore.instance
          .collection('appsusers')
          .get();

      int migratedCount = 0;

      for (var doc in usersSnapshot.docs) {
        final data = doc.data();

        if (!data.containsKey('userType') || data['userType'] == null) {
          batch.update(doc.reference, {
            'userType': 'CLASSIQUE',
            'isAffectedToMagasin': data['isAffectedToMagasin'] ?? false,
          });
          migratedCount++;
        }
      }

      if (migratedCount > 0) {
        await batch.commit();
        debugPrint(
          '✅ [MOBILE] Migration: $migratedCount utilisateurs mis à jour',
        );
      } else {
        debugPrint('ℹ️ [MOBILE] Aucune migration nécessaire');
      }
    } catch (e) {
      debugPrint('❌ [MOBILE] Erreur migration: $e');
    }
  }

  void _saveMagasin() async {
    bool canCreate = await _limitsService.canCreateStore(context);
    if (!canCreate) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_nomController.text.trim().isEmpty) {
      _showErrorSnackBar('Veuillez saisir le nom du magasin');
      return;
    }

    if (_selectedVille == null) {
      _showErrorSnackBar('Veuillez sélectionner une ville');
      return;
    }

    if (_selectedCategoryMagasin == null) {
      _showErrorSnackBar('Veuillez sélectionner un type de magasin');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final currentUser = await _getCurrentUser();
      if (currentUser == null) {
        _showErrorSnackBar(
          'Erreur: Impossible de récupérer l\'utilisateur actuel',
        );
        return;
      }

      // Créer le magasin
      final magasinRef = await FirebaseFirestore.instance
          .collection('magasins')
          .add({
            'nom': _nomController.text.trim(),
            'ville': _selectedVille,
            'typeMagasin': _selectedCategoryMagasin,
            'image': _defaultAssetImage,
            'createdBy': currentUser.idUtilisateur,
            'dateCreation': DateTime.now(),
            'employes': _selectedEmployers,
            'nombreEmployes': _selectedEmployers.length,
            'actif': true,
            'id': '',
            'produitsInitialises': false,
            'categorieEtablissement': 'magasin',
            'userTypeRequired': 'CLASSIQUE',
            'plateforme': 'mobile',
            'versionInterface': '2.0',
            'tailleEcran': 'phone',
          });

      await magasinRef.update({'id': magasinRef.id});

      // Traitement en arrière-plan
      await _processBackgroundTasks(magasinRef.id, _selectedCategoryMagasin!);

      _showSuccessSnackBar('Magasin créé avec succès !');
      _resetForm();
      widget.controller.refreshUsers();
      widget.onMagasinSaved();

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
    } catch (e) {
      debugPrint('❌ [MOBILE] Erreur enregistrement magasin: $e');
      _showErrorSnackBar('Erreur lors de l\'enregistrement: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _processBackgroundTasks(
    String magasinId,
    String typeMagasin,
  ) async {
    try {
      if (_selectedEmployers.isNotEmpty) {
        await _updateEmployeesAssignment(magasinId);
      }

      // Initialisation des produits pour tous les magasins
      debugPrint('🏪 [MOBILE] Initialisation produits pour $typeMagasin...');

      final gestionProduits = GestionProduitsMagasin();
      await gestionProduits.initialiserProduitsMagasin(magasinId);

      debugPrint('✅ [MOBILE] Produits initialisés avec succès');

      await FirebaseFirestore.instance
          .collection('magasins')
          .doc(magasinId)
          .update({
            'produitsInitialises': true,
            'dateInitialisationProduits': DateTime.now(),
            'statutInitialisation': 'succes',
            'plateforme': 'mobile',
          });

      debugPrint('✅ [MOBILE] Traitements en arrière-plan terminés');
    } catch (e) {
      debugPrint('❌ [MOBILE] Erreur traitements en arrière-plan: $e');

      try {
        await FirebaseFirestore.instance
            .collection('magasins')
            .doc(magasinId)
            .update({
              'produitsInitialises': false,
              'erreurInitialisation': e.toString(),
              'dateErreur': DateTime.now(),
              'statutInitialisation': 'echec',
              'plateformeErreur': 'mobile',
            });
      } catch (updateError) {
        debugPrint(
          '❌ [MOBILE] Impossible mise à jour statut erreur: $updateError',
        );
      }
    }
  }

  Future<void> _updateEmployeesAssignment(String magasinId) async {
    try {
      final batch = FirebaseFirestore.instance.batch();

      for (final employeId in _selectedEmployers) {
        final employeRef = FirebaseFirestore.instance
            .collection('appsusers')
            .doc(employeId);

        final employeDoc = await employeRef.get();

        if (employeDoc.exists) {
          List<String> magasins = [];
          if (employeDoc.data()!.containsKey('magasins')) {
            magasins = List<String>.from(employeDoc.data()!['magasins']);
          }

          if (!magasins.contains(magasinId)) {
            magasins.add(magasinId);

            batch.update(employeRef, {
              'magasins': magasins,
              'isAffectedToMagasin': true,
              'currentMagasinId': magasinId,
              'dateAffectation': DateTime.now(),
              'plateformeAffectation': 'mobile',
            });
          }
        }
      }

      await batch.commit();
      debugPrint('✅ [MOBILE] ${_selectedEmployers.length} employés affectés');
    } catch (e) {
      debugPrint('❌ [MOBILE] Erreur mise à jour employés: $e');
    }
  }

  void _resetForm() {
    if (mounted) {
      setState(() {
        _nomController.clear();
        _selectedVille = null;
        _selectedCategoryMagasin = null;
        _migrerUtilisateur = false;
        _selectedEmployers = [];
        _availableUsers = [];
      });
    }
  }

  Future<void> _initializeData() async {
    try {
      await _chargerVilles();
    } catch (e) {
      debugPrint('❌ [MOBILE] Erreur initialisation données: $e');
      if (mounted) {
        _showErrorSnackBar(
          'Erreur lors du chargement des données. Veuillez réessayer.',
        );
      }
    }
  }

  Future<void> _chargerVilles() async {
    try {
      _villes = _donneesvilles.ville;
    } catch (e) {
      debugPrint('❌ [MOBILE] Erreur chargement villes: $e');
      _villes = [];
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 14)),
              ),
            ],
          ),
          backgroundColor: Colors.red[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 14)),
              ),
            ],
          ),
          backgroundColor: Colors.green[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    }
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
            padding: const EdgeInsets.all(12),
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
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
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
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                Icon(Icons.people_outline, color: AppColors.orange, size: 18),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AFFECTER DES EMPLOYÉS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.gris,
                        ),
                      ),
                      SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.business_center,
                            size: 12,
                            color: Color(0xFF4CAF50),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Utilisateurs Classique',
                            style: TextStyle(
                              fontSize: 10,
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
                  value: _migrerUtilisateur,
                  onChanged: _selectedCategoryMagasin == null
                      ? null
                      : (value) {
                          setState(() {
                            _migrerUtilisateur = value;
                            if (!value) {
                              _selectedEmployers = [];
                            } else {
                              _loadUsersBasedOnMagasinType();
                            }
                          });
                        },
                  activeColor: AppColors.orange,
                ),
              ],
            ),
          ),
          if (_migrerUtilisateur && _selectedCategoryMagasin != null) ...[
            Padding(
              padding: const EdgeInsets.all(12),
              child: _isLoadingUsers
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(
                          color: AppColors.orange,
                        ),
                      ),
                    )
                  : _availableUsers.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.orange[600],
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Aucun utilisateur disponible',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange[800],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Aucun utilisateur Classique non affecté n\'est disponible.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.orange[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4CAF50).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.business_center,
                                size: 14,
                                color: Color(0xFF4CAF50),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${_availableUsers.length} utilisateur(s) Classique disponible(s)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4CAF50),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 1,
                                childAspectRatio: 1.5,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                          itemCount: _availableUsers.length,
                          itemBuilder: (context, index) {
                            final user = _availableUsers[index];
                            final isSelected = _selectedEmployers.contains(
                              user.idUtilisateur,
                            );

                            return ModelSelecteurUtilisateur(
                              nom: user.nomUtilisateur,
                              ville: user.ville,
                              telephone: user.telephone,
                              avatar: CircleAvatar(
                                radius: 20,
                                backgroundImage:
                                    user.photoUrl.isNotEmpty &&
                                        user.photoUrl.startsWith('http')
                                    ? NetworkImage(user.photoUrl)
                                          as ImageProvider
                                    : const AssetImage(
                                        'assets/images/3977410_14054.jpg',
                                      ),
                                backgroundColor: Colors.grey[200],
                                child:
                                    user.photoUrl.isEmpty ||
                                        !user.photoUrl.startsWith('http')
                                    ? Text(
                                        user.nomUtilisateur.isNotEmpty
                                            ? user.nomUtilisateur[0]
                                                  .toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          color: Color(0xFF4CAF50),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      )
                                    : null,
                              ),
                              isSelected: isSelected,
                              onTap: () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedEmployers.remove(
                                      user.idUtilisateur,
                                    );
                                  } else {
                                    _selectedEmployers.add(user.idUtilisateur);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ],
                    ),
            ),
          ] else if (_migrerUtilisateur &&
              _selectedCategoryMagasin == null) ...[
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[600], size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Veuillez d\'abord sélectionner un type de magasin',
                        style: TextStyle(fontSize: 11, color: Colors.blue),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ajouter un Magasin',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87, size: 24),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey[50]!, Colors.white],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En-tête
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.orange,
                        AppColors.orange.withOpacity(0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.orange.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.add_business,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NOUVEAU MAGASIN',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '3 types de magasins',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Informations de base
                _buildSection(
                  title: 'Informations de base',
                  icon: Icons.info_outline,
                  children: [
                    ModelChampsAvecSuffixe(
                      controller: _nomController,
                      hint: 'Nom du magasin',
                      prefixIcon: Icons.store_outlined,
                      onTap: () {},
                    ),
                    const SizedBox(height: 16),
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
                          if (_migrerUtilisateur && type != null) {
                            _loadUsersBasedOnMagasinType();
                          }
                        });
                      },
                    ),

                    if (_selectedCategoryMagasin != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green[200]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.point_of_sale,
                                  color: Colors.green[600],
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'MAGASIN DE VENTE',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green[700],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _getTypeDescriptionMobile(
                                _selectedCategoryMagasin!,
                              ),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.green[700],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                // Affectation des employés
                _buildEmployeeAssignmentSection(),

                const SizedBox(height: 32),

                // Boutons d'action
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.grey[200],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'ANNULER',
                          style: TextStyle(
                            color: AppColors.gris,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SafeActionButtons.custom(
                        text: _isSaving ? 'CRÉATION...' : 'CRÉER',
                        onPressed: () async {
                          if (!_isSaving) {
                            _saveMagasin();
                          }
                        },
                        color: _isSaving ? Colors.grey : AppColors.orange,
                        processingText: 'Création...',
                        icon: _isSaving
                            ? Icons.hourglass_empty
                            : Icons.add_business,
                        height: 42,
                        borderRadius: 8,
                        onError: (error) {
                          _showErrorSnackBar('Erreur: $error');
                        },
                        onSuccess: () {},
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
