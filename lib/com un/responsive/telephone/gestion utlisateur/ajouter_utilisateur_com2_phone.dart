// // responsive/telephone/gestion_utilisateur/ajouter_utilisateur_com2_phone.dart
// import 'package:flutter/material.dart';
// import 'package:gestion_apps/admingssa/services%20permissions/servive_limits.dart';
// import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
// import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
// import 'package:gestion_apps/com%20un/data/donnees_roles.dart';
// import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
// import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
// import 'package:gestion_apps/com%20un/models/image_form.dart';
// import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
// import 'package:gestion_apps/com%20un/models/model_magasin_gestion_user.dart';
// import 'package:gestion_apps/com%20un/models/model_selection_roles.dart';
// import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/user_save_global_function.dart';

// import 'package:gestion_apps/variable/couleur.dart';

// class AjouterUtilisateurCom2Phone extends StatefulWidget {
//   final Function(Map<String, dynamic>)? onUserAdded;
//   final String? selectedUserType;

//   const AjouterUtilisateurCom2Phone({
//     super.key,
//     this.onUserAdded,
//     this.selectedUserType,
//   });

//   @override
//   State<AjouterUtilisateurCom2Phone> createState() =>
//       _AjouterUtilisateurCom2PhoneState();
// }

// class _AjouterUtilisateurCom2PhoneState
//     extends State<AjouterUtilisateurCom2Phone> with TickerProviderStateMixin {
//   // ===== CONTRÔLEURS =====
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _telephoneController = TextEditingController();
//   final TextEditingController _motDePasseController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ RÉUTILISÉ ADAPTÉ MOBILE COM
//   final UnifiedUserCreationService _unifiedService =
//       UnifiedUserCreationService();

//   // ===== INSTANCES DES BASES DE DONNÉES COM =====
//   final DonneesRolesCom _donneesRoles = DonneesRolesCom();
//     final DonneesTableau _donneesvilles = DonneesTableau();
//       final DonneesMagasins _dbMagasins = DonneesMagasins();
//         final LimitsService _limitsService = LimitsService();

//   // ===== ÉTATS DU FORMULAIRE MOBILE COM =====
//   String? _selectedVille;
//   String? _selectedImage;
//   bool _affecterMagasin = false;
//   String? _selectedMagasin;
//     List<Magasin> _magasins = <Magasin>[];
//   List<String> _rolesInternesSelectionnes = <String>[];

//   // 🎯 ÉTATS POUR LA PROGRESSION MOBILE COM
//   bool _isCreating = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;
//   bool _showProgress = false;

//   // 🎯 ANIMATIONS MOBILES COM
//   late AnimationController _slideController;
//   late AnimationController _fadeController;
//   late AnimationController _pulseController;
//   late Animation<Offset> _slideAnimation;
//   late Animation<double> _fadeAnimation;
//   late Animation<double> _pulseAnimation;

//   // ===== ÉTATS DE VALIDATION MOBILE COM =====
//   bool _isFormValid = false;
//   Map<String, String> _fieldErrors = {};

//   @override
//   void initState() {
//     super.initState();

//     // 🎯 INITIALISATION EXPLICITE DES LISTES MOBILE COM
//     _magasins = <Magasin>[];
//     _rolesInternesSelectionnes = <String>[];

//     // 🎯 INITIALISATION DES ANIMATIONS MOBILES COM
//     _slideController = AnimationController(
//       duration: const Duration(milliseconds: 800),
//       vsync: this,
//     );
//     _fadeController = AnimationController(
//       duration: const Duration(milliseconds: 600),
//       vsync: this,
//     );
//     _pulseController = AnimationController(
//       duration: const Duration(milliseconds: 1500),
//       vsync: this,
//     );

//     _slideAnimation = Tween<Offset>(
//       begin: const Offset(0.0, 0.4),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(
//       parent: _slideController,
//       curve: Curves.easeOutCubic,
//     ));

//     _fadeAnimation = Tween<double>(
//       begin: 0.0,
//       end: 1.0,
//     ).animate(CurvedAnimation(
//       parent: _fadeController,
//       curve: Curves.easeInOut,
//     ));

//     _pulseAnimation = Tween<double>(
//       begin: 0.95,
//       end: 1.05,
//     ).animate(CurvedAnimation(
//       parent: _pulseController,
//       curve: Curves.easeInOut,
//     ));

//     // Démarrer les animations
//     _slideController.forward();
//     _fadeController.forward();
//     _pulseController.repeat(reverse: true);

//     _chargerMagasins();
//   }

//   @override
//   void dispose() {
//     _nomController.dispose();
//     _telephoneController.dispose();
//     _motDePasseController.dispose();
//     _slideController.dispose();
//     _fadeController.dispose();
//     _pulseController.dispose();
//     super.dispose();
//   }

//   // ===== MÉTHODES UTILITAIRES ADAPTÉES MOBILE COM =====
//   Future<void> _chargerMagasins() async {
//     try {
//       final List<Magasin> magasins =
//           await _dbMagasins.getEntrepotsExportAsync();
//       if (mounted) {
//         setState(() {
//           _magasins = magasins ?? <Magasin>[];
//         });
//       }
//     } catch (e) {
//       print('Erreur chargement magasins Com: $e');
//       if (mounted) {
//         setState(() {
//           _magasins = <Magasin>[];
//         });
//         _showErrorMessage('Erreur lors du chargement des magasins');
//       }
//     }
//   }

//   void _showErrorMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               const Icon(Icons.error_outline, color: Colors.white, size: 20),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   message,
//                   style: const TextStyle(fontSize: 14),
//                 ),
//               ),
//             ],
//           ),
//           backgroundColor: Colors.red.shade600,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           duration: const Duration(seconds: 4),
//           margin: const EdgeInsets.all(16),
//         ),
//       );
//     }
//   }

//   void _showSuccessMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               const Icon(Icons.check_circle_outline,
//                   color: Colors.white, size: 20),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   message,
//                   style: const TextStyle(fontSize: 14),
//                 ),
//               ),
//             ],
//           ),
//           backgroundColor: AppColors.orange,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           duration: const Duration(seconds: 3),
//           margin: const EdgeInsets.all(16),
//         ),
//       );
//     }
//   }

//   void _resetForm() {
//     _nomController.clear();
//     _telephoneController.clear();
//     _motDePasseController.clear();
//     setState(() {
//       _selectedVille = null;
//       _selectedImage = null;
//       _rolesInternesSelectionnes = <String>[];
//       _affecterMagasin = false;
//       _selectedMagasin = null;
//       _fieldErrors.clear();
//       _isFormValid = false;
//     });
//   }

//   // 🎯 VALIDATION MOBILE COM TEMPS RÉEL
//   void _validateForm() {
//     final errors = <String, String>{};

//     if (_nomController.text.trim().isEmpty) {
//       errors['nom'] = 'Le nom est requis';
//     } else if (_nomController.text.trim().length < 2) {
//       errors['nom'] = 'Le nom doit contenir au moins 2 caractères';
//     }

//     if (_telephoneController.text.trim().isEmpty) {
//       errors['telephone'] = 'Le téléphone est requis';
//     } else {
//       final phonePattern = RegExp(r'^\d{8,15}$');
//       if (!phonePattern
//           .hasMatch(_telephoneController.text.trim().replaceAll(' ', ''))) {
//         errors['telephone'] = 'Numéro de téléphone invalide';
//       }
//     }

//     if (_motDePasseController.text.trim().isEmpty) {
//       errors['password'] = 'Le mot de passe est requis';
//     } else if (_motDePasseController.text.trim().length < 6) {
//       errors['password'] = 'Minimum 6 caractères';
//     }

//     if (_selectedVille == null) {
//       errors['ville'] = 'La ville est requise';
//     }

//     final List<String> rolesInternes = _rolesInternesSelectionnes ?? <String>[];
//     if (rolesInternes.isEmpty) {
//       errors['roles'] = 'Au moins un rôle Com est requis';
//     }

//     if (_affecterMagasin &&
//         (_selectedMagasin == null || _selectedMagasin!.isEmpty)) {
//       errors['magasin'] =
//           'Sélectionnez un magasin ou désactivez l\'affectation';
//     }

//     setState(() {
//       _fieldErrors = errors;
//       _isFormValid = errors.isEmpty;
//     });
//   }

//   // 🎯 DONNÉES SPÉCIFIQUES COM MOBILE
//   Map<String, dynamic> _getComSpecificDataMobile() {
//     return {
//       'typeCom': true,
//       'specialization': 'com',
//       'canAccessWarehouse': false,
//       'isAffectedToMagasin': _affecterMagasin,
//       'comPrivileges': <String>[
//         'communication_management',
//         'marketing_access',
//         'customer_relations',
//         'social_media_management',
//         'mobile_campaigns'
//       ],
//       'accessLevel': 'com_premium_mobile',
//       'departement': 'communication',
//       'createdFrom': 'mobile',
//       'needsTraining': true,
//       'mobileOptimized': true,
//       'platform': 'commodities_2_mobile',
//     };
//   } // ===== INTERFACE UTILISATEUR MOBILE COM OPTIMISÉE =====

//   /// En-tête mobile Com avec progression et branding
//   Widget _buildMobileHeaderCom() {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 300),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             AppColors.orange,
//             AppColors.orange.withOpacity(0.8),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.orange.withOpacity(0.4),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               ScaleTransition(
//                 scale: _pulseAnimation,
//                 child: Container(
//                   padding: const EdgeInsets.all(10),
//                   decoration: BoxDecoration(
//                     color: Colors.white.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Icon(
//                     _isCreating
//                         ? Icons.hourglass_empty
//                         : Icons.campaign_outlined,
//                     color: Colors.white,
//                     size: 24,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       _isCreating
//                           ? 'CRÉATION COM EN COURS...'
//                           : 'NOUVEL UTILISATEUR COM',
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       _isCreating
//                           ? _progressMessage
//                           : 'Communication & Marketing - Mobile',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Com Mobile
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: Colors.white.withOpacity(0.3)),
//                 ),
//                 child: const Text(
//                   'COM 2',
//                   style: TextStyle(
//                     fontSize: 10,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.white,
//                     letterSpacing: 0.5,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           if (_isCreating) ...[
//             const SizedBox(height: 16),
//             Column(
//               children: [
//                 ClipRRect(
//                   borderRadius: BorderRadius.circular(8),
//                   child: LinearProgressIndicator(
//                     value: _progressValue,
//                     backgroundColor: Colors.white.withOpacity(0.3),
//                     valueColor:
//                         const AlwaysStoppedAnimation<Color>(Colors.white),
//                     minHeight: 6,
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 Text(
//                   '${(_progressValue * 100).toInt()}%',
//                   style: TextStyle(
//                     fontSize: 12,
//                     color: Colors.white.withOpacity(0.9),
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   /// Section mobile Com avec style uniforme orange
//   Widget _buildMobileSectionCom({
//     required String title,
//     required IconData icon,
//     required List<Widget> children,
//     Widget? trailing,
//     Color? headerColor,
//     bool isExpanded = true,
//   }) {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 300),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: AppColors.orange.withOpacity(0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.orange.withOpacity(0.1),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             decoration: BoxDecoration(
//               color: headerColor ?? AppColors.orange.withOpacity(0.1),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(color: AppColors.orange.withOpacity(0.2)),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(8),
//                   decoration: BoxDecoration(
//                     color: AppColors.orange.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     icon,
//                     color: AppColors.orange,
//                     size: 20,
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(
//                     title,
//                     style: TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.bold,
//                       color: AppColors.orange.withOpacity(0.9),
//                     ),
//                   ),
//                 ),
//                 if (trailing != null) trailing,
//               ],
//             ),
//           ),
//           if (isExpanded)
//             Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: children,
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   /// Section affectation magasin Com mobile
//   Widget _buildMagasinSectionComMobile() {
//     return _buildMobileSectionCom(
//       title: 'AFFECTATION À UN MAGASIN',
//       icon: Icons.store_outlined,
//       trailing: Switch(
//         value: _affecterMagasin,
//         onChanged: (value) {
//           setState(() {
//             _affecterMagasin = value;
//             if (!value) {
//               _selectedMagasin = null;
//             }
//             _validateForm();
//           });
//         },
//         activeColor: AppColors.orange,
//         materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//       ),
//       isExpanded: _affecterMagasin,
//       children: [
//         // Information spéciale Com Mobile
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             color: AppColors.orange.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(8),
//             border: Border.all(color: AppColors.orange.withOpacity(0.3)),
//           ),
//           child: Row(
//             children: [
//               Icon(
//                 Icons.campaign,
//                 color: AppColors.orange,
//                 size: 18,
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   'Com Mobile: Gestion communication locale optimisée mobile',
//                   style: TextStyle(
//                     fontSize: 11,
//                     color: AppColors.orange.withOpacity(0.9),
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),

//         const SizedBox(height: 12),

//         if (_magasins.isEmpty) ...[
//           Container(
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.grey.shade50,
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Colors.grey.shade200),
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.info_outline,
//                   color: Colors.grey.shade600,
//                   size: 20,
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(
//                     'Aucun magasin disponible.\nCréez d\'abord des magasins.',
//                     style: TextStyle(
//                       fontSize: 12,
//                       color: Colors.grey.shade700,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ] else ...[
//           Text(
//             'Sélectionnez un magasin :',
//             style: TextStyle(
//               fontSize: 13,
//               fontWeight: FontWeight.w600,
//               color: Colors.grey.shade700,
//             ),
//           ),
//           const SizedBox(height: 12),

//           // 🎯 LISTE VERTICALE POUR MOBILE COM
//           ...List.generate(_magasins.length, (index) {
//             final magasin = _magasins[index];
//             final isSelected = _selectedMagasin == magasin.id;

//             return Padding(
//               padding: const EdgeInsets.only(bottom: 8),
//               child: ModelMagasinGestionUser(
//                 ville: magasin.ville,
//                 nomMagasin: magasin.nom,
//                 isSelected: isSelected,
//                 onTap: () {
//                   setState(() {
//                     _selectedMagasin = isSelected ? null : magasin.id;
//                     _validateForm();
//                   });
//                 },
//                 typeMagasin: magasin.type,
//               ),
//             );
//           }),
//         ],

//         // Message d'erreur magasin
//         if (_fieldErrors.containsKey('magasin')) ...[
//           const SizedBox(height: 8),
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: Colors.red.shade50,
//               borderRadius: BorderRadius.circular(6),
//               border: Border.all(color: Colors.red.shade200),
//             ),
//             child: Row(
//               children: [
//                 Icon(Icons.error_outline, color: Colors.red.shade600, size: 16),
//                 const SizedBox(width: 6),
//                 Expanded(
//                   child: Text(
//                     _fieldErrors['magasin']!,
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: Colors.red.shade700,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ],
//     );
//   }

//   /// Résumé des rôles Com mobile avec style spécialisé
//   Widget _buildRolesSummaryComMobile() {
//     final int totalRoles = _rolesInternesSelectionnes?.length ?? 0;

//     if (totalRoles == 0) return const SizedBox.shrink();

//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             AppColors.orange.withOpacity(0.1),
//             AppColors.orange.withOpacity(0.05),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(color: AppColors.orange.withOpacity(0.3)),
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(6),
//                 decoration: BoxDecoration(
//                   color: AppColors.orange,
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: const Icon(
//                   Icons.campaign,
//                   color: Colors.white,
//                   size: 16,
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   '$totalRoles rôle(s) Com sélectionné(s)',
//                   style: TextStyle(
//                     fontSize: 13,
//                     color: AppColors.orange.withOpacity(0.9),
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//             decoration: BoxDecoration(
//               color: AppColors.orange.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: AppColors.orange.withOpacity(0.3)),
//             ),
//             child: Text(
//               'Communication & Marketing: $totalRoles',
//               style: TextStyle(
//                 fontSize: 11,
//                 color: AppColors.orange.withOpacity(0.9),
//                 fontWeight: FontWeight.w600,
//                 letterSpacing: 0.3,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   /// Champ avec validation mobile Com
//   Widget _buildValidatedFieldCom({
//     required TextEditingController controller,
//     required String hint,
//     required IconData icon,
//     required String fieldKey,
//     TextInputType? keyboardType,
//     bool obscureText = false,
//     VoidCallback? onChanged,
//   }) {
//     final hasError = _fieldErrors.containsKey(fieldKey);

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         ModelChampsAvecSuffixe(
//           controller: controller,
//           hint: hint,
//           prefixIcon: icon,
//           keyboardType: keyboardType ?? TextInputType.text,
//           obscureText: obscureText,
//           onTap: () {},
//           onChanged: (value) {
//             _validateForm();
//             if (onChanged != null) onChanged();
//           },
//           borderColor: hasError
//               ? Colors.red.shade300
//               : AppColors.orange.withOpacity(0.3),
//           focusedBorderColor: hasError ? Colors.red.shade400 : AppColors.orange,
//         ),
//         if (hasError) ...[
//           const SizedBox(height: 4),
//           Padding(
//             padding: const EdgeInsets.only(left: 12),
//             child: Text(
//               _fieldErrors[fieldKey]!,
//               style: TextStyle(
//                 fontSize: 11,
//                 color: Colors.red.shade600,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//           ),
//         ],
//       ],
//     );
//   }

//   /// Bouton création Com mobile stylé avec animations
//   Widget _buildCreateButtonComMobile() {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 200),
//       height: 50,
//       width: double.infinity,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(12),
//         gradient: _isCreating || !_isFormValid
//             ? null
//             : LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [
//                   AppColors.orange,
//                   AppColors.orange.withOpacity(0.8),
//                 ],
//               ),
//         color: (_isCreating || !_isFormValid) ? Colors.grey.shade400 : null,
//         boxShadow: (_isCreating || !_isFormValid)
//             ? null
//             : [
//                 BoxShadow(
//                   color: AppColors.orange.withOpacity(0.4),
//                   blurRadius: 8,
//                   offset: const Offset(0, 4),
//                 ),
//               ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           borderRadius: BorderRadius.circular(12),
//           onTap: (_isCreating || !_isFormValid) ? null : _createUserComMobile,
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 if (_isCreating) ...[
//                   const SizedBox(
//                     width: 20,
//                     height: 20,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                 ] else ...[
//                   const Icon(Icons.person_add_alt_1,
//                       color: Colors.white, size: 22),
//                   const SizedBox(width: 12),
//                 ],
//                 Text(
//                   _isCreating ? 'CRÉATION COM...' : 'CRÉER UTILISATEUR',
//                   style: const TextStyle(
//                     fontSize: 13,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.white,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   } // ===== MÉTHODE PRINCIPALE - CRÉATION COM MOBILE =====

//   Future<void> _createUserComMobile() async {
//      bool canCreate = await _limitsService.canCreateUser(context);
//     if (!canCreate) {
//       // La fonction canCreateProduct affichera automatiquement une alerte animée
//       return;
//     }
//     if (!_isFormValid) {
//       _showErrorMessage('Veuillez corriger les erreurs du formulaire');
//       return;
//     }

//     setState(() {
//       _isCreating = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Initialisation Com Mobile...';
//       _showProgress = true;
//     });

//     try {
//       // 🎯 PROGRESSION : Préparation des données Com
//       setState(() {
//         _progressMessage = 'Préparation des données Com...';
//         _progressValue = 0.2;
//       });

//       final List<String> allRoles =
//           List<String>.from(_rolesInternesSelectionnes ?? <String>[]);

//       if (!mounted) return;

//       // 🎯 PROGRESSION : Création de l'utilisateur Com
//       setState(() {
//         _progressMessage = 'Création de l\'utilisateur Com...';
//         _progressValue = 0.5;
//       });

//       final Map<String, dynamic> result =
//           await _unifiedService.createUserOneClick(
//         name: _nomController.text.trim(),
//         phone: _telephoneController.text.trim(),
//         password: _motDePasseController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRoles,
//         userType: UserType.premium, // COM = PREMIUM TYPE MOBILE
//         magasinId: _affecterMagasin ? _selectedMagasin : null,
//         selectedImage: _selectedImage,
//         context: context,
//         additionalData: _getComSpecificDataMobile(),
//         onProgress: (String message, double progress) {
//           if (mounted) {
//             setState(() {
//               _progressMessage = message;
//               _progressValue = progress;
//             });
//           }
//         },
//       );

//       if (!mounted) return;

//       if (result['success'] == true) {
//         // 🎯 PROGRESSION : Finalisation Com
//         setState(() {
//           _progressMessage = 'Finalisation Com Mobile...';
//           _progressValue = 0.9;
//         });

//         String userId = result['userData']?['id'] ?? '';

//         // 🎯 PROGRESSION : Succès
//         setState(() {
//           _progressMessage = 'Utilisateur Com créé !';
//           _progressValue = 1.0;
//         });

//         // Données formatées pour le callback Com Mobile
//         final Map<String, dynamic> formattedUserDataCom = {
//           'id': userId,
//           'nomUtilisateur': result['userData']?['nomUtilisateur'] ??
//               _nomController.text.trim(),
//           'phone':
//               result['userData']?['phone'] ?? _telephoneController.text.trim(),
//           'ville': result['userData']?['ville'] ?? _selectedVille,
//           'password': result['userData']?['password'] ??
//               _motDePasseController.text.trim(),
//           'photoUrl': result['userData']?['photoUrl'] ?? _selectedImage ?? '',
//           'isAffectedToMagasin': _affecterMagasin,
//           'selectedMagasin': _affecterMagasin ? _selectedMagasin : null,
//           'roles': allRoles,
//           'estInterne': _affecterMagasin,
//           'estEnLigne': false,
//           'userType': 'com',
//           'specialization': 'communication',
//           'departement': 'communication',
//           'createdFrom': 'mobile',
//           'comPrivileges': [
//             'communication_management',
//             'marketing_access',
//             'customer_relations',
//             'social_media_management',
//             'mobile_campaigns'
//           ],
//           'accessLevel': 'com_premium_mobile',
//           'needsTraining': true,
//           'mobileOptimized': true,
//           'platform': 'commodities_2_mobile',
//           'createdAt': DateTime.now().toIso8601String(),
//         };

//         await Future.delayed(const Duration(milliseconds: 500));

//         if (mounted) {
//           _showSuccessMessage('Utilisateur Com créé avec succès ! 🚀');

//           if (widget.onUserAdded != null) {
//             widget.onUserAdded!(formattedUserDataCom);
//           }

//           _resetForm();
//           Navigator.of(context).pop();
//         }
//       } else {
//         final String errorMessage =
//             result['message'] ?? 'Erreur lors de la création Com';
//         _showErrorMessage(errorMessage);
//       }
//     } catch (e) {
//       print('Erreur dans _createUserComMobile: $e');
//       _showErrorMessage('Erreur inattendue Com: ${e.toString()}');
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isCreating = false;
//           _progressValue = 0.0;
//           _progressMessage = '';
//           _showProgress = false;
//         });
//       }
//     }
//   }

//   // ===== BUILD METHOD PRINCIPAL MOBILE COM =====
//   @override
//   Widget build(BuildContext context) {
//     final List<String> _villes = _donneesvilles.ville;

//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(
//         title: Row(
//           children: [
//             Container(
//               padding: const EdgeInsets.all(6),
//               decoration: BoxDecoration(
//                 color: AppColors.orange.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(6),
//               ),
//               child: Icon(
//                 Icons.campaign_outlined,
//                 color: AppColors.orange,
//                 size: 18,
//               ),
//             ),
//             const SizedBox(width: 8),
//             const Text(
//               'Nouvel Utilisateur Com',
//               style: TextStyle(
//                 color: Colors.black87,
//                 fontSize: 16,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//           ],
//         ),
//         backgroundColor: Colors.white,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.black87),
//           onPressed: _isCreating ? null : () => Navigator.of(context).pop(),
//         ),
//         actions: [
//           // Badge validation Com
//           Container(
//             margin: const EdgeInsets.only(right: 16),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 if (_isFormValid)
//                   Icon(
//                     Icons.check_circle,
//                     color: AppColors.orange,
//                     size: 20,
//                   ),
//                 const SizedBox(width: 4),
//                 Container(
//                   padding:
//                       const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                   decoration: BoxDecoration(
//                     color: AppColors.orange.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(10),
//                     border:
//                         Border.all(color: AppColors.orange.withOpacity(0.3)),
//                   ),
//                   child: Text(
//                     widget.selectedUserType ?? 'COM 2',
//                     style: TextStyle(
//                       fontSize: 9,
//                       fontWeight: FontWeight.bold,
//                       color: AppColors.orange,
//                       letterSpacing: 0.5,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//       body: SlideTransition(
//         position: _slideAnimation,
//         child: FadeTransition(
//           opacity: _fadeAnimation,
//           child: SingleChildScrollView(
//             physics: const BouncingScrollPhysics(),
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // En-tête Com avec progression
//                 _buildMobileHeaderCom(),

//                 const SizedBox(height: 20),

//                 // Section Informations personnelles Com
//                 _buildMobileSectionCom(
//                   title: 'INFORMATIONS PERSONNELLES',
//                   icon: Icons.person_outline,
//                   children: [
//                     // Photo de profil centrée Com
//                     Center(
//                       child: SizedBox(
//                         child: ImageForm(
//                           height: 130,
//                           width: 130,
//                           initialImage: _selectedImage,
//                           onImageSelected: (image) {
//                             setState(() {
//                               _selectedImage = image;
//                             });
//                           },
//                           label: '',
//                         ),
//                       ),
//                     ),

//                     const SizedBox(height: 10),

//                     // Nom complet Com
//                     _buildValidatedFieldCom(
//                       controller: _nomController,
//                       hint: 'Nom et prénom (Ex: Marie Dubois)',
//                       icon: Icons.person_outline,
//                       fieldKey: 'nom',
//                     ),

//                     const SizedBox(height: 16),

//                     // Téléphone Com
//                     _buildValidatedFieldCom(
//                       controller: _telephoneController,
//                       hint: '07 79 37 29 68',
//                       icon: Icons.phone,
//                       fieldKey: 'telephone',
//                       keyboardType: TextInputType.phone,
//                     ),

//                     const SizedBox(height: 16),

//                     // Mot de passe Com
//                     _buildValidatedFieldCom(
//                       controller: _motDePasseController,
//                       hint: 'Mot de passe (min. 6 caractères)',
//                       icon: Icons.lock_outline,
//                       fieldKey: 'password',
//                       obscureText: true,
//                     ),

//                     const SizedBox(height: 16),

//                     // Sélection de ville Com
//                     Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         ChampsSelectionAvecRecherche(
//                           availableOptions: _villes,
//                           selectedOption: _selectedVille,
//                           onOptionSelected: (value) {
//                             setState(() {
//                               _selectedVille = value;
//                               _validateForm();
//                             });
//                           },
//                           hint: 'Sélectionner une ville',
//                           searchHint: 'Rechercher une ville...',
//                           dialogTitle: 'Sélectionner une ville',
//                           prefixIcon: Icons.location_city,
//                           showSuffixIcon: false,
//                         ),
//                         if (_fieldErrors.containsKey('ville')) ...[
//                           const SizedBox(height: 4),
//                           Padding(
//                             padding: const EdgeInsets.only(left: 12),
//                             child: Text(
//                               _fieldErrors['ville']!,
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 color: Colors.red.shade600,
//                                 fontWeight: FontWeight.w500,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ],
//                     ),
//                   ],
//                 ),

//                 const SizedBox(height: 16),

//                 // Section affectation magasin Com
//                 _buildMagasinSectionComMobile(),

//                 const SizedBox(height: 16),

//                 // Section rôles Com spécialisés
//                 _buildMobileSectionCom(
//                   title: 'RÔLES COM SPÉCIALISÉS',
//                   icon: Icons.admin_panel_settings_outlined,
//                   children: [
//                     // Information spéciale Com Mobile
//                     Container(
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: [
//                             AppColors.orange.withOpacity(0.1),
//                             AppColors.orange.withOpacity(0.05),
//                           ],
//                         ),
//                         borderRadius: BorderRadius.circular(8),
//                         border: Border.all(
//                             color: AppColors.orange.withOpacity(0.3)),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.campaign,
//                             color: AppColors.orange,
//                             size: 18,
//                           ),
//                           const SizedBox(width: 8),
//                           Expanded(
//                             child: Text(
//                               'Rôles Communication & Marketing (Mobile)',
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 color: AppColors.orange.withOpacity(0.9),
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),

//                     const SizedBox(height: 16),

//                     // Container pour les rôles Com Mobile
//                     Container(
//                       decoration: BoxDecoration(
//                         color: AppColors.orange.withOpacity(0.05),
//                         borderRadius: BorderRadius.circular(10),
//                         border: Border.all(
//                             color: AppColors.orange.withOpacity(0.2)),
//                       ),
//                       child: ModelSectionRoles(
//                         title: 'Sélectionner les rôles Com',
//                         roles:
//                             _donneesRoles.getNomsRolesParCategorie('interne') ??
//                                 <String>[],
//                         selectedRoles: _rolesInternesSelectionnes,
//                         onRolesChanged: (List<String> roles) {
//                           setState(() {
//                             _rolesInternesSelectionnes =
//                                 List<String>.from(roles ?? <String>[]);
//                             _validateForm();
//                           });
//                         },
//                         backgroundColor: Colors.transparent,
//                       ),
//                     ),

//                     const SizedBox(height: 12),

//                     // Résumé des rôles sélectionnés Com
//                     _buildRolesSummaryComMobile(),

//                     // Message d'erreur rôles Com
//                     if (_fieldErrors.containsKey('roles')) ...[
//                       const SizedBox(height: 8),
//                       Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           color: Colors.red.shade50,
//                           borderRadius: BorderRadius.circular(6),
//                           border: Border.all(color: Colors.red.shade200),
//                         ),
//                         child: Row(
//                           children: [
//                             Icon(Icons.error_outline,
//                                 color: Colors.red.shade600, size: 16),
//                             const SizedBox(width: 6),
//                             Expanded(
//                               child: Text(
//                                 _fieldErrors['roles']!,
//                                 style: TextStyle(
//                                   fontSize: 11,
//                                   color: Colors.red.shade700,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ],
//                 ),

//                 const SizedBox(height: 24),

//                 // Boutons d'action
//                 Row(
//                   children: [
//                     Expanded(
//                       child: TextButton(
//                         onPressed:
//                             _isCreating ? null : () => Navigator.pop(context),
//                         style: TextButton.styleFrom(
//                           padding: const EdgeInsets.symmetric(vertical: 16),
//                           backgroundColor: Colors.grey[200],
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                         ),
//                         child: const Text(
//                           'ANNULER',
//                           style: TextStyle(
//                             color: AppColors.gris,
//                             fontWeight: FontWeight.bold,
//                             fontSize: 13,
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 16),
//                     Expanded(
//                       flex: 2,
//                       child: _buildCreateButtonComMobile(),
//                     ),
//                   ],
//                 ),

//                 // Message d'aide si en cours de création Com
//                 if (_isCreating) ...[
//                   const SizedBox(height: 16),
//                   Container(
//                     padding: const EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       color: AppColors.orange.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                       border:
//                           Border.all(color: AppColors.orange.withOpacity(0.3)),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.info_outline,
//                           color: AppColors.orange,
//                           size: 18,
//                         ),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Création utilisateur Com en cours... Ne fermez pas l\'application.',
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: AppColors.orange.withOpacity(0.9),
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],

//                 // Informations supplémentaires Com Mobile
//                 if (!_isCreating) ...[
//                   const SizedBox(height: 20),
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       gradient: LinearGradient(
//                         begin: Alignment.topLeft,
//                         end: Alignment.bottomRight,
//                         colors: [
//                           AppColors.orange.withOpacity(0.05),
//                           Colors.transparent,
//                         ],
//                       ),
//                       borderRadius: BorderRadius.circular(12),
//                       border:
//                           Border.all(color: AppColors.orange.withOpacity(0.2)),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.smartphone,
//                               color: AppColors.orange,
//                               size: 18,
//                             ),
//                             const SizedBox(width: 8),
//                             Text(
//                               'Utilisateurs Com Mobile',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.bold,
//                                 color: AppColors.orange,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           '• Interface mobile optimisée\n'
//                           '• Campagnes marketing mobiles\n'
//                           '• Notifications push intégrées\n'
//                           '• Analytics temps réel\n'
//                           '• Gestion réseaux sociaux mobile',
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: Colors.grey.shade600,
//                             height: 1.4,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],

//                 // Padding supplémentaire pour le scroll
//                 const SizedBox(height: 20),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
