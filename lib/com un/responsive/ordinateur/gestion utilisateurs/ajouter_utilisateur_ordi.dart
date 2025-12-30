// widgets/formulaire_ajout_utilisateur.dart
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_roles.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_magasin_gestion_user.dart';
import 'package:gestion_apps/com%20un/models/model_selection_roles.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/user_save_global_function.dart';
import 'package:gestion_apps/variable/couleur.dart';

class FormulaireAjoutUtilisateur extends StatefulWidget {
  final Function(Map<String, dynamic>) onUserSaved;

  const FormulaireAjoutUtilisateur({super.key, required this.onUserSaved});

  @override
  State<FormulaireAjoutUtilisateur> createState() =>
      _FormulaireAjoutUtilisateurState();
}

class _FormulaireAjoutUtilisateurState
    extends State<FormulaireAjoutUtilisateur> {
  // ===== CONTRÔLEURS ET SERVICES =====
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final UnifiedUserCreationService _unifiedService =
      UnifiedUserCreationService();
  final DonneesMagasins _dbMagasins = DonneesMagasins();
  final DonneesRoles _dbRoles = DonneesRoles();
  final DonneesTableau _donneesvilles = DonneesTableau();
  final LimitsService _limitsService = LimitsService();

  // États
  String? _selectedVille;
  String? _selectedImage;
  bool _affecterMagasin = false;
  String? _selectedMagasin;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;

  List<Magasin> _magasins = [];
  List<String> _selectedRolesInternes = [];
  List<String> _selectedRolesExternes = [];
  List<String> _selectedRolesSuperUsers = [];

  @override
  void initState() {
    super.initState();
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
      final magasins = await _dbMagasins.getMagasinsDeVenteAsync();
      setState(() {
        _magasins = magasins;
      });
    } catch (e) {
      print('Erreur chargement magasins: $e');
    }
  }

  // ===== CRÉATION D'UTILISATEUR =====
  Future<void> _createUser() async {
    bool canCreate = await _limitsService.canCreateUser(context);
    if (!canCreate) return;

    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation de la création...';
    });

    try {
      final List<String> allSelectedRoles = [
        ..._selectedRolesInternes,
        ..._selectedRolesExternes,
        ..._selectedRolesSuperUsers,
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
          'niveau': 'standard',
          'dateCreation': DateTime.now().toIso8601String(),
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

      if (result['success']) {
        _showSuccessMessage('Utilisateur créé avec succès !');
        widget.onUserSaved(result['userData']);
        _resetForm();
      } else {
        _showErrorMessage(result['message']);
      }
    } catch (e) {
      _showErrorMessage('Erreur inattendue: $e');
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

  bool _validateForm() {
    if (_nomController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty ||
        _selectedVille == null) {
      _showErrorMessage('Veuillez remplir tous les champs obligatoires');
      return false;
    }

    final List<String> allSelectedRoles = [
      ..._selectedRolesInternes,
      ..._selectedRolesExternes,
      ..._selectedRolesSuperUsers,
    ];

    if (allSelectedRoles.isEmpty) {
      _showErrorMessage('Veuillez sélectionner au moins un rôle');
      return false;
    }

    if (_affecterMagasin && _selectedMagasin == null) {
      _showErrorMessage(
        'Veuillez sélectionner un magasin ou désactiver l\'affectation',
      );
      return false;
    }

    return true;
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 14)),
              ),
            ],
          ),
          backgroundColor: Colors.red[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.all(16),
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
              const SizedBox(width: 12),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 14)),
              ),
            ],
          ),
          backgroundColor: Colors.green[600],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.all(16),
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
      _selectedRolesInternes = [];
      _selectedRolesExternes = [];
      _selectedRolesSuperUsers = [];
    });
  }

  // ===== WIDGETS DE CONSTRUCTION =====

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.vert, AppColors.vert.withOpacity(0.85)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.vert.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Titre et icône
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isCreating
                      ? Icons.hourglass_empty
                      : Icons.person_add_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isCreating ? 'CRÉATION EN COURS' : 'NOUVEL UTILISATEUR',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isCreating
                          ? _progressMessage
                          : 'Ajoutez un nouvel utilisateur à votre système',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.95),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Barre de progression
          if (_isCreating) ...[
            const SizedBox(height: 20),
            Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: _progressValue,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progression',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${(_progressValue * 100).toInt()}%',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
    Color? iconColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête de section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (iconColor ?? AppColors.vert).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? AppColors.vert,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),

          // Contenu de section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection() {
    final List<String> _villes = _donneesvilles.ville;

    return _buildSection(
      title: 'Informations personnelles',
      icon: Icons.account_circle_outlined,
      iconColor: Colors.blue[600],
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo de profil
            Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: 150,
                    height: 150,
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
                const SizedBox(height: 8),
                Text(
                  'Photo de profil',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '(Optionnel)',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),

            const SizedBox(width: 28),

            // Champs d'information
            Expanded(
              child: Column(
                children: [
                  // Nom complet
                  ModelChampsAvecSuffixe(
                    controller: _nomController,
                    hint: 'Nom complet de l\'utilisateur',
                    prefixIcon: Icons.person_outline,
                    onTap: () {},
                  ),

                  const SizedBox(height: 18),

                  // Ligne téléphone et mot de passe
                  Row(
                    children: [
                      Expanded(
                        child: ModelChampsAvecSuffixe(
                          controller: _phoneController,
                          hint: 'Numéro de téléphone',
                          prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          onTap: () {},
                        ),
                      ),
                      const SizedBox(width: 16),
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

                  const SizedBox(height: 18),

                  // Sélection de ville
                  ChampsSelectionAvecRecherche(
                    availableOptions: _villes,
                    selectedOption: _selectedVille,
                    onOptionSelected: (value) {
                      setState(() {
                        _selectedVille = value;
                      });
                    },
                    hint: 'Sélectionner la ville de résidence',
                    searchHint: 'Rechercher une ville...',
                    dialogTitle: 'Choisir une ville',
                    prefixIcon: Icons.location_on_outlined,
                    showSuffixIcon: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMagasinSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // En-tête avec switch
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.store_outlined,
                    color: AppColors.orange,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Affectation à un magasin',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Assigner l\'utilisateur à un point de vente',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.9,
                  child: Switch(
                    value: _affecterMagasin,
                    onChanged: (value) {
                      setState(() {
                        _affecterMagasin = value;
                        if (!value) {
                          _selectedMagasin = null;
                        }
                      });
                    },
                    activeColor: AppColors.orange,
                  ),
                ),
              ],
            ),
          ),

          // Contenu conditionnel
          if (_affecterMagasin) ...[
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_magasins.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.orange[700],
                            size: 28,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Aucun magasin disponible',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange[900],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Veuillez créer au moins un magasin avant d\'affecter des utilisateurs.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.orange[800],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Sélectionnez le magasin d\'affectation :',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 1.4,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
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

  Widget _buildRolesSection() {
    return _buildSection(
      title: 'Attribution des rôles et permissions',
      icon: Icons.admin_panel_settings_outlined,
      iconColor: Colors.purple[600],
      children: [
        // Description
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.purple[50],
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.purple[200]!),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.purple[700], size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sélectionnez les rôles qui définiront les permissions de l\'utilisateur',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.purple[800],
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Rôles internes et externes
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: ModelSectionRoles(
                  title: 'Utilisateur interne',
                  roles: _dbRoles.getNomsRolesParCategorie('interne'),
                  selectedRoles: _selectedRolesInternes,
                  onRolesChanged: (roles) {
                    setState(() {
                      _selectedRolesInternes = roles;
                    });
                  },
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: ModelSectionRoles(
                  title: 'Utilisateur externe',
                  roles: _dbRoles.getNomsRolesParCategorie('externe'),
                  selectedRoles: _selectedRolesExternes,
                  onRolesChanged: (roles) {
                    setState(() {
                      _selectedRolesExternes = roles;
                    });
                  },
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Super utilisateurs
        Container(
          decoration: BoxDecoration(
            color: Colors.purple[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.purple[200]!),
          ),
          child: ModelSectionRoles(
            title: 'Super utilisateurs',
            roles: _dbRoles.getNomsRolesParCategorie('interne_super'),
            selectedRoles: _selectedRolesSuperUsers,
            onRolesChanged: (roles) {
              setState(() {
                _selectedRolesSuperUsers = roles;
              });
            },
            backgroundColor: Colors.transparent,
          ),
        ),

        const SizedBox(height: 16),

        // Résumé des rôles
        _buildRolesSummary(),
      ],
    );
  }

  Widget _buildRolesSummary() {
    final totalRoles =
        _selectedRolesInternes.length +
        _selectedRolesExternes.length +
        _selectedRolesSuperUsers.length;

    if (totalRoles == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: Colors.green[700],
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$totalRoles rôle${totalRoles > 1 ? 's' : ''} sélectionné${totalRoles > 1 ? 's' : ''}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.green[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildRoleBadge(
                'Internes',
                _selectedRolesInternes.length,
                Colors.blue,
              ),
              const SizedBox(width: 8),
              _buildRoleBadge(
                'Externes',
                _selectedRolesExternes.length,
                Colors.green,
              ),
              const SizedBox(width: 8),
              _buildRoleBadge(
                'Super',
                _selectedRolesSuperUsers.length,
                Colors.purple,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoleBadge(String label, int count, MaterialColor color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color[200],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  color: color[900],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateButton() {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: _isCreating
            ? LinearGradient(colors: [Colors.grey[400]!, Colors.grey[500]!])
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.green[600]!, Colors.green[700]!],
              ),
        boxShadow: _isCreating
            ? null
            : [
                BoxShadow(
                  color: Colors.green.withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _isCreating ? null : _createUser,
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isCreating) ...[
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'CRÉATION EN COURS...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ] else ...[
                  const Icon(
                    Icons.person_add_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'CRÉER L\'UTILISATEUR',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.grey[50]!, Colors.white],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
            _buildHeader(),

            const SizedBox(height: 32),

            // Section informations personnelles
            _buildPersonalInfoSection(),

            const SizedBox(height: 24),

            // Section affectation magasin
            _buildMagasinSection(),

            const SizedBox(height: 24),

            // Section rôles
            _buildRolesSection(),

            const SizedBox(height: 40),

            // Bouton de création
            _buildCreateButton(),

            // Message d'aide pendant la création
            if (_isCreating) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700], size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Création en cours... Veuillez patienter et ne pas fermer cette page.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blue[800],
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
