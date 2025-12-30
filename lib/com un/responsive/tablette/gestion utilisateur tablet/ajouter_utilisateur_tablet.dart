import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_roles.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/magasin_service.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_magasin_gestion_user.dart';
import 'package:gestion_apps/com%20un/models/model_selection_roles.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/user_save_global_function.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AjouterUtilisateurTablet extends StatefulWidget {
  final Function(Map<String, dynamic>)? onUserAdded;

  const AjouterUtilisateurTablet({Key? key, this.onUserAdded})
    : super(key: key);

  @override
  State<AjouterUtilisateurTablet> createState() =>
      _AjouterUtilisateurTabletState();
}

class _AjouterUtilisateurTabletState extends State<AjouterUtilisateurTablet> {
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Service unifié
  final UnifiedUserCreationService _unifiedService =
      UnifiedUserCreationService();

  // Services
  final MagasinService _magasinService = MagasinService();
  final LimitsService _limitsService = LimitsService();
  final NotificationService _notificationService = NotificationService();

  // Instances des bases de données
  final DonneesMagasins _dbMagasins = DonneesMagasins();
  final DonneesRoles _dbRoles = DonneesRoles();
  final DonneesTableau _donneesvilles = DonneesTableau();

  // États du formulaire
  String? _selectedVille;
  String? _selectedImage;
  bool _affecterMagasin = false;
  String? _selectedMagasin;
  List<Magasin> _magasins = <Magasin>[];

  // États de progression
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;

  // Rôles sélectionnés
  List<String> _selectedRolesInternes = <String>[];
  List<String> _selectedRolesExternes = <String>[];
  List<String> _selectedRolesSuperUsers = <String>[];

  @override
  void initState() {
    super.initState();
    _selectedRolesInternes = <String>[];
    _selectedRolesExternes = <String>[];
    _selectedRolesSuperUsers = <String>[];
    _magasins = <Magasin>[];
    _chargerMagasins();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _chargerMagasins() async {
    try {
      final List<Magasin> magasins = await _dbMagasins
          .getMagasinsDeVenteAsync();
      if (mounted) {
        setState(() {
          _magasins = magasins ?? <Magasin>[];
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des magasins: $e');
      if (mounted) {
        setState(() {
          _magasins = <Magasin>[];
        });
        _showErrorMessage('Erreur lors du chargement des magasins');
      }
    }
  }

  void _showErrorMessage(String message) {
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
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _showSuccessMessage(String message) {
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
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _resetForm() {
    _nomController.clear();
    _phoneController.clear();
    _passwordController.clear();
    setState(() {
      _selectedVille = null;
      _selectedImage = null;
      _affecterMagasin = false;
      _selectedMagasin = null;
      _selectedRolesInternes = <String>[];
      _selectedRolesExternes = <String>[];
      _selectedRolesSuperUsers = <String>[];
    });
  }

  bool _validateForm() {
    if (_nomController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty ||
        _selectedVille == null) {
      _showErrorMessage('Veuillez remplir tous les champs obligatoires');
      return false;
    }

    final List<String> allSelectedRoles = <String>[
      ...(_selectedRolesInternes ?? <String>[]),
      ...(_selectedRolesExternes ?? <String>[]),
      ...(_selectedRolesSuperUsers ?? <String>[]),
    ];

    if (allSelectedRoles.isEmpty) {
      _showErrorMessage('Veuillez sélectionner au moins un rôle');
      return false;
    }

    if (_affecterMagasin &&
        (_selectedMagasin == null || _selectedMagasin!.isEmpty)) {
      _showErrorMessage(
        'Veuillez sélectionner un magasin ou désactiver l\'affectation',
      );
      return false;
    }

    if (_passwordController.text.trim().length < 6) {
      _showErrorMessage('Le mot de passe doit contenir au moins 6 caractères');
      return false;
    }

    final phonePattern = RegExp(r'^\d{8,15}$');
    if (!phonePattern.hasMatch(
      _phoneController.text.trim().replaceAll(' ', ''),
    )) {
      _showErrorMessage('Veuillez entrer un numéro de téléphone valide');
      return false;
    }

    return true;
  }

  // En-tête compact
  Widget _buildCompactHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.vert, AppColors.vert.withOpacity(0.8)],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.vert.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _isCreating ? Icons.hourglass_empty : Icons.person_add,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isCreating ? 'CRÉATION EN COURS' : 'NOUVEL UTILISATEUR',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isCreating
                          ? _progressMessage
                          : 'Ajoutez un nouvel utilisateur',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isCreating) ...[
            const SizedBox(height: 12),
            Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _progressValue,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${(_progressValue * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Section compacte
  Widget _buildTabletSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
    Color? headerColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: headerColor ?? Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, color: AppColors.vert, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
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

  // Section magasin
  Widget _buildMagasinSectionTablet() {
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.vert.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.store_outlined,
                    color: AppColors.vert,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'AFFECTATION À UN MAGASIN',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Switch(
                  value: _affecterMagasin,
                  onChanged: (value) {
                    setState(() {
                      _affecterMagasin = value;
                      if (!value) {
                        _selectedMagasin = null;
                      }
                    });
                  },
                  activeColor: AppColors.vert,
                ),
              ],
            ),
          ),
          if (_affecterMagasin) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_magasins.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.grey[600],
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Aucun magasin disponible. Créez d\'abord des magasins.',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Sélectionnez un magasin :',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 1.3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: _magasins.length,
                      itemBuilder: (context, index) {
                        final magasin = _magasins[index];
                        final isSelected = _selectedMagasin == magasin.id;

                        return ModelMagasinGestionUser(
                          ville: magasin.ville,
                          nomMagasin: magasin.nom,
                          isSelected: isSelected,
                          onTap: () {
                            setState(() {
                              _selectedMagasin = isSelected ? null : magasin.id;
                            });
                          },
                          typeMagasin: magasin.type,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Résumé des rôles
  Widget _buildRolesSummaryTablet() {
    final int totalRoles =
        (_selectedRolesInternes?.length ?? 0) +
        (_selectedRolesExternes?.length ?? 0) +
        (_selectedRolesSuperUsers?.length ?? 0);

    if (totalRoles == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: Colors.green[600], size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$totalRoles rôle(s) sélectionné(s)',
              style: TextStyle(
                fontSize: 11,
                color: Colors.green[700],
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.green[100],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'I:${_selectedRolesInternes?.length ?? 0} E:${_selectedRolesExternes?.length ?? 0} S:${_selectedRolesSuperUsers?.length ?? 0}',
              style: TextStyle(
                fontSize: 9,
                color: Colors.green[800],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Bouton création
  Widget _buildCreateButtonTablet() {
    return Container(
      height: 48,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: _isCreating
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.vert, AppColors.vert.withOpacity(0.8)],
              ),
        color: _isCreating ? Colors.grey[400] : null,
        boxShadow: _isCreating
            ? null
            : [
                BoxShadow(
                  color: AppColors.vert.withOpacity(0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _isCreating ? null : _createUserOptimized,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isCreating) ...[
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else ...[
                  const Icon(Icons.person_add, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(
                  _isCreating ? 'CRÉATION...' : 'CRÉER UTILISATEUR',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Méthode de création
  Future<void> _createUserOptimized() async {
    bool canCreate = await _limitsService.canCreateUser(context);
    if (!canCreate) return;

    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      final List<String> allSelectedRoles = <String>[
        ...(_selectedRolesInternes ?? <String>[]),
        ...(_selectedRolesExternes ?? <String>[]),
        ...(_selectedRolesSuperUsers ?? <String>[]),
      ];

      final result = await _unifiedService.createUserOneClick(
        name: _nomController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text.trim(),
        ville: _selectedVille!,
        roles: allSelectedRoles,
        userType: UserType.classique,
        magasinId: _affecterMagasin ? _selectedMagasin : null,
        selectedImage: _selectedImage,
        context: context,
        additionalData: {
          'createdFrom': 'tablet',
          'estInterne': _affecterMagasin,
          'isAffectedToMagasin': _affecterMagasin,
        },
        onProgress: (message, progress) {
          if (mounted) {
            setState(() {
              _progressMessage = message;
              _progressValue = progress;
            });
          }
        },
      );

      if (result['success'] == true) {
        _showSuccessMessage('Utilisateur créé avec succès !');

        if (widget.onUserAdded != null) {
          final Map<String, dynamic> formattedUserData = {
            'id': result['userData']?['id'] ?? '',
            'nomUtilisateur':
                result['userData']?['nomUtilisateur'] ??
                _nomController.text.trim(),
            'phone':
                result['userData']?['phone'] ?? _phoneController.text.trim(),
            'ville': result['userData']?['ville'] ?? _selectedVille,
            'password':
                result['userData']?['password'] ??
                _passwordController.text.trim(),
            'photoUrl': result['userData']?['photoUrl'] ?? _selectedImage ?? '',
            'isAffectedToMagasin': _affecterMagasin,
            'selectedMagasin': _affecterMagasin ? _selectedMagasin : null,
            'roles': allSelectedRoles,
            'estInterne': _affecterMagasin,
            'estEnLigne': false,
            'createdFrom': 'tablet',
          };

          widget.onUserAdded!(formattedUserData);
        }

        _resetForm();
        Navigator.of(context).pop();
      } else {
        _showErrorMessage(result['message'] ?? 'Erreur lors de la création');
      }
    } catch (e) {
      print('Erreur dans _createUserOptimized: $e');
      _showErrorMessage('Erreur inattendue: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
          _progressValue = 0.0;
          _progressMessage = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<String> _villes = _donneesvilles.ville;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ajouter un Utilisateur',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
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
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCompactHeader(),
              const SizedBox(height: 24),

              // Informations personnelles
              _buildTabletSection(
                title: 'Informations personnelles',
                icon: Icons.person_outline,
                children: [
                  Center(
                    child: SizedBox(
                      width: 120,
                      height: 120,
                      child: ImageForm(
                        initialImage: _selectedImage,
                        onImageSelected: (image) {
                          setState(() {
                            _selectedImage = image;
                          });
                        },
                        label: '',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ModelChampsAvecSuffixe(
                    controller: _nomController,
                    hint: 'Nom complet de l\'utilisateur',
                    prefixIcon: Icons.person_outline,
                    onTap: () {},
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ModelChampsAvecSuffixe(
                          controller: _phoneController,
                          hint: 'Téléphone',
                          prefixIcon: Icons.phone,
                          keyboardType: TextInputType.phone,
                          onTap: () {},
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ModelChampsAvecSuffixe(
                          controller: _passwordController,
                          hint: 'Mot de passe',
                          prefixIcon: Icons.lock_outline,
                          onTap: () {},
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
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
                    prefixIcon: Icons.location_city,
                    showSuffixIcon: false,
                  ),
                ],
              ),

              const SizedBox(height: 16),
              _buildMagasinSectionTablet(),

              const SizedBox(height: 16),

              // Attribution des rôles
              _buildTabletSection(
                title: 'Attribution des rôles',
                icon: Icons.admin_panel_settings_outlined,
                children: [
                  ModelSectionRoles(
                    title: 'User interne',
                    roles:
                        _dbRoles.getNomsRolesParCategorie('interne') ??
                        <String>[],
                    selectedRoles: _selectedRolesInternes,
                    onRolesChanged: (List<String> roles) {
                      setState(() {
                        _selectedRolesInternes = List<String>.from(
                          roles ?? <String>[],
                        );
                      });
                    },
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  ModelSectionRoles(
                    title: 'User externe',
                    roles:
                        _dbRoles.getNomsRolesParCategorie('externe') ??
                        <String>[],
                    selectedRoles: _selectedRolesExternes,
                    onRolesChanged: (List<String> roles) {
                      setState(() {
                        _selectedRolesExternes = List<String>.from(
                          roles ?? <String>[],
                        );
                      });
                    },
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  ModelSectionRoles(
                    title: 'Super users',
                    roles:
                        _dbRoles.getNomsRolesParCategorie('interne_super') ??
                        <String>[],
                    selectedRoles: _selectedRolesSuperUsers,
                    onRolesChanged: (List<String> roles) {
                      setState(() {
                        _selectedRolesSuperUsers = List<String>.from(
                          roles ?? <String>[],
                        );
                      });
                    },
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  _buildRolesSummaryTablet(),
                ],
              ),

              const SizedBox(height: 24),

              // Boutons
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _isCreating
                          ? null
                          : () => Navigator.pop(context),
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
                  Expanded(flex: 2, child: _buildCreateButtonTablet()),
                ],
              ),

              if (_isCreating) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue[600],
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Création en cours... Veuillez patienter.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w500,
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
      ),
    );
  }
}
