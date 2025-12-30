// responsive/telephone/gestion_utilisateur/ajouter_utilisateur_phone.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
import 'package:gestion_apps/com%20un/data/donnees_roles.dart'
    show DonneesRoles;
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/ilhami_user_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/magasin_service.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/com%20un/models/model_magasin_gestion_user.dart';
import 'package:gestion_apps/com%20un/models/model_selection_roles.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/user_save_global_function.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AjouterUtilisateurPhone extends StatefulWidget {
  final Function(Map<String, dynamic>)? onUserAdded;

  const AjouterUtilisateurPhone({super.key, this.onUserAdded});

  @override
  State<AjouterUtilisateurPhone> createState() =>
      _AjouterUtilisateurPhoneState();
}

class _AjouterUtilisateurPhoneState extends State<AjouterUtilisateurPhone>
    with TickerProviderStateMixin {
  // Contrôleurs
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
  final AppsUserService _userService = AppsUserService();

  // Instances des bases de données
  final DonneesMagasins _dbMagasins = DonneesMagasins();
  final DonneesRoles _dbRoles = DonneesRoles();
  final DonneesTableau _donneesvilles = DonneesTableau();
  static final Color errorBorderColor = Colors.red[300]!;
  static final Color errorTextColor = Colors.red[600]!;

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
  bool _showProgress = false;

  // Animations
  late AnimationController _slideController;
  late AnimationController _fadeController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  // Rôles sélectionnés
  List<String> _selectedRolesInternes = <String>[];
  List<String> _selectedRolesExternes = <String>[];
  List<String> _selectedRolesSuperUsers = <String>[];

  // États de validation
  bool _isFormValid = false;
  bool _hasTriedToSubmit = false;
  Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();

    _selectedRolesInternes = <String>[];
    _selectedRolesExternes = <String>[];
    _selectedRolesSuperUsers = <String>[];
    _magasins = <Magasin>[];

    // Initialisation des animations
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideController.forward();
    _fadeController.forward();

    _chargerMagasins();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _slideController.dispose();
    _fadeController.dispose();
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
      _selectedRolesInternes = <String>[];
      _selectedRolesExternes = <String>[];
      _selectedRolesSuperUsers = <String>[];
      _fieldErrors.clear();
      _isFormValid = false;
    });
  }

  bool _validateForm() {
    final errors = <String, String>{};

    if (_nomController.text.trim().isEmpty) {
      errors['nom'] = 'Le nom est requis';
    } else if (_nomController.text.trim().length < 2) {
      errors['nom'] = 'Le nom doit contenir au moins 2 caractères';
    }

    if (_phoneController.text.trim().isEmpty) {
      errors['phone'] = 'Le téléphone est requis';
    } else {
      final phonePattern = RegExp(r'^\d{8,15}$');
      if (!phonePattern.hasMatch(
        _phoneController.text.trim().replaceAll(' ', ''),
      )) {
        errors['phone'] = 'Numéro de téléphone invalide';
      }
    }

    if (_passwordController.text.trim().isEmpty) {
      errors['password'] = 'Le mot de passe est requis';
    } else if (_passwordController.text.trim().length < 6) {
      errors['password'] = 'Minimum 6 caractères';
    }

    if (_selectedVille == null) {
      errors['ville'] = 'La ville est requise';
    }

    final List<String> allSelectedRoles = <String>[
      ...(_selectedRolesInternes ?? <String>[]),
      ...(_selectedRolesExternes ?? <String>[]),
      ...(_selectedRolesSuperUsers ?? <String>[]),
    ];

    if (allSelectedRoles.isEmpty) {
      errors['roles'] = 'Au moins un rôle est requis';
    }

    if (_affecterMagasin &&
        (_selectedMagasin == null || _selectedMagasin!.isEmpty)) {
      errors['magasin'] =
          'Sélectionnez un magasin ou désactivez l\'affectation';
    }

    setState(() {
      _fieldErrors = errors;
      _isFormValid = errors.isEmpty;
    });

    if (errors.isNotEmpty) {
      String firstError = errors.values.first;
      _showErrorMessage(firstError);
      return false;
    }

    return true;
  }

  Widget _buildMobileHeader() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.vert, AppColors.vert.withOpacity(0.8)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.vert.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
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
                        fontSize: 16,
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
            const SizedBox(height: 16),
            Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progressValue,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(_progressValue * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 12,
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

  Widget _buildMobileSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
    Color? headerColor,
    bool isExpanded = true,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: headerColor ?? Colors.grey[50],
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
                  child: Icon(icon, color: AppColors.vert, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.gris,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          if (isExpanded)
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

  Widget _buildMagasinSectionMobile() {
    return _buildMobileSection(
      title: 'AFFECTATION À UN MAGASIN',
      icon: Icons.store_outlined,
      headerColor: AppColors.orange.withOpacity(0.1),
      trailing: Switch(
        value: _affecterMagasin,
        onChanged: (value) {
          setState(() {
            _affecterMagasin = value;
            if (!value) {
              _selectedMagasin = null;
            }
            _validateForm();
          });
        },
        activeColor: AppColors.orange,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      isExpanded: _affecterMagasin,
      children: [
        if (_magasins.isEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey[600], size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Aucun magasin disponible.\nCréez d\'abord des magasins.',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Text(
            'Sélectionnez un magasin :',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_magasins.length, (index) {
            final magasin = _magasins[index];
            final isSelected = _selectedMagasin == magasin.id;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ModelMagasinGestionUser(
                ville: magasin.ville,
                nomMagasin: magasin.nom,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    _selectedMagasin = isSelected ? null : magasin.id;
                    _validateForm();
                  });
                },
                typeMagasin: magasin.type,
              ),
            );
          }),
        ],
        if (_fieldErrors.containsKey('magasin')) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.red[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red[600], size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _fieldErrors['magasin']!,
                    style: TextStyle(fontSize: 11, color: Colors.red[700]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRolesSummaryMobile() {
    final int totalRoles =
        (_selectedRolesInternes?.length ?? 0) +
        (_selectedRolesExternes?.length ?? 0) +
        (_selectedRolesSuperUsers?.length ?? 0);

    if (totalRoles == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green[50]!, Colors.green[100]!.withOpacity(0.5)],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.green[600],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$totalRoles rôle(s) sélectionné(s)',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.green[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildRoleChip(
                'Internes',
                _selectedRolesInternes?.length ?? 0,
                Colors.blue,
              ),
              _buildRoleChip(
                'Externes',
                _selectedRolesExternes?.length ?? 0,
                Colors.orange,
              ),
              _buildRoleChip(
                'Super',
                _selectedRolesSuperUsers?.length ?? 0,
                Colors.purple,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoleChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildValidatedField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String fieldKey,
    TextInputType? keyboardType,
    bool obscureText = false,
    VoidCallback? onChanged,
  }) {
    final hasError = _fieldErrors.containsKey(fieldKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ModelChampsAvecSuffixe(
          controller: controller,
          hint: hint,
          prefixIcon: icon,
          keyboardType: keyboardType ?? TextInputType.text,
          obscureText: obscureText,
          onTap: () {},
          onChanged: (value) {
            _validateForm();
            if (onChanged != null) onChanged();
          },
          borderColor: hasError
              ? (Colors.red[300] ?? Colors.red)
              : Colors.transparent, // ✅ FIX
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              _fieldErrors[fieldKey]!,
              style: TextStyle(
                fontSize: 11,
                color: Colors.red[600] ?? Colors.red, // ✅ FIX aussi ici
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCreateButtonMobile() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 50,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: _isCreating || !_isFormValid
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.vert, AppColors.vert.withOpacity(0.8)],
              ),
        color: (_isCreating || !_isFormValid) ? Colors.grey[400] : null,
        boxShadow: (_isCreating || !_isFormValid)
            ? null
            : [
                BoxShadow(
                  color: AppColors.vert.withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: (_isCreating || !_isFormValid) ? null : _createUserMobile,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isCreating) ...[
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                ] else ...[
                  const Icon(Icons.person_add, color: Colors.white, size: 22),
                  const SizedBox(width: 12),
                ],
                Text(
                  _isCreating ? 'CRÉATION...' : 'CRÉER UTILISATEUR',
                  style: const TextStyle(
                    fontSize: 13,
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

  Future<void> _createUserMobile() async {
    if (!_isFormValid) {
      _showErrorMessage('Veuillez corriger les erreurs du formulaire');
      return;
    }

    bool canCreate = await _limitsService.canCreateUser(context);
    if (!canCreate) return;

    setState(() {
      _isCreating = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
      _showProgress = true;
    });

    try {
      setState(() {
        _progressMessage = 'Préparation des données...';
        _progressValue = 0.2;
      });

      final List<String> allSelectedRoles = <String>[
        ...(_selectedRolesInternes ?? <String>[]),
        ...(_selectedRolesExternes ?? <String>[]),
        ...(_selectedRolesSuperUsers ?? <String>[]),
      ];

      if (!mounted) return;

      setState(() {
        _progressMessage = 'Création de l\'utilisateur...';
        _progressValue = 0.5;
      });

      final Map<String, dynamic> result = await _unifiedService
          .createUserOneClick(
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
              'createdFrom': 'mobile',
              'estInterne': _affecterMagasin,
              'isAffectedToMagasin': _affecterMagasin,
            },
            onProgress: (String message, double progress) {
              if (mounted) {
                setState(() {
                  _progressMessage = message;
                  _progressValue = progress;
                });
              }
            },
          );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() {
          _progressMessage = 'Finalisation...';
          _progressValue = 0.9;
        });

        setState(() {
          _progressMessage = 'Utilisateur créé !';
          _progressValue = 1.0;
        });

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
            'createdFrom': 'mobile',
            'userType': 'Classique',
          };

          widget.onUserAdded!(formattedUserData);
        }

        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          _showSuccessMessage('Utilisateur créé avec succès !');
          _resetForm();
          Navigator.of(context).pop();
        }
      } else {
        final String errorMessage =
            result['message'] ?? 'Erreur lors de la création';
        _showErrorMessage(errorMessage);
      }
    } catch (e) {
      print('Erreur dans _createUserMobile: $e');
      _showErrorMessage('Erreur inattendue: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
          _progressValue = 0.0;
          _progressMessage = '';
          _showProgress = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<String> _villes = _donneesvilles.ville;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Nouvel Utilisateur',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: _isCreating ? null : () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_isFormValid)
            Container(
              margin: const EdgeInsets.only(right: 16),
              child: Icon(
                Icons.check_circle,
                color: Colors.green[600],
                size: 24,
              ),
            ),
        ],
      ),
      body: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMobileHeader(),
                const SizedBox(height: 20),
                _buildMobileSection(
                  title: 'Informations personnelles',
                  icon: Icons.person_outline,
                  children: [
                    Center(
                      child: SizedBox(
                        child: ImageForm(
                          height: 130,
                          width: 130,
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
                    const SizedBox(height: 10),
                    _buildValidatedField(
                      controller: _nomController,
                      hint: 'Nom complet de l\'utilisateur',
                      icon: Icons.person_outline,
                      fieldKey: 'nom',
                    ),
                    const SizedBox(height: 16),
                    _buildValidatedField(
                      controller: _phoneController,
                      hint: 'Téléphone',
                      icon: Icons.phone,
                      fieldKey: 'phone',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    _buildValidatedField(
                      controller: _passwordController,
                      hint: 'Mot de passe (min. 6 caractères)',
                      icon: Icons.lock_outline,
                      fieldKey: 'password',
                      obscureText: true,
                    ),
                    const SizedBox(height: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ChampsSelectionAvecRecherche(
                          availableOptions: _villes,
                          selectedOption: _selectedVille,
                          onOptionSelected: (value) {
                            setState(() {
                              _selectedVille = value;
                              _validateForm();
                            });
                          },
                          hint: 'Sélectionner une ville',
                          searchHint: 'Rechercher une ville...',
                          dialogTitle: 'Sélectionner une ville',
                          prefixIcon: Icons.location_city,
                          showSuffixIcon: false,
                        ),
                        if (_fieldErrors.containsKey('ville')) ...[
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(
                              _fieldErrors['ville']!,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.red[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildMagasinSectionMobile(),
                const SizedBox(height: 16),
                _buildMobileSection(
                  title: 'Attribution des rôles',
                  icon: Icons.admin_panel_settings_outlined,
                  headerColor: AppColors.orange.withOpacity(0.1),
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
                          _validateForm();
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
                          _validateForm();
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
                          _validateForm();
                        });
                      },
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: 12),
                    _buildRolesSummaryMobile(),
                    if (_fieldErrors.containsKey('roles')) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.red[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red[600],
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _fieldErrors['roles']!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.red[700],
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
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: _isCreating
                            ? null
                            : () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.grey[200],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: _buildCreateButtonMobile()),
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
                              fontSize: 12,
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w500,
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
        ),
      ),
    );
  }
}
