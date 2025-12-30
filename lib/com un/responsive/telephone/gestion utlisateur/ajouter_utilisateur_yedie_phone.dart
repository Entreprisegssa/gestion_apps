// // responsive/telephone/gestion_utilisateur/ajouter_utilisateur_yedie_phone.dart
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

// class AjouterUtilisateurYediePhone extends StatefulWidget {
//   final Function(Map<String, dynamic>)? onUserAdded;
//   final String? selectedUserType;

//   const AjouterUtilisateurYediePhone({
//     super.key,
//     this.onUserAdded,
//     this.selectedUserType,
//   });

//   @override
//   State<AjouterUtilisateurYediePhone> createState() =>
//       _AjouterUtilisateurYediePhoneState();
// }

// class _AjouterUtilisateurYediePhoneState
//     extends State<AjouterUtilisateurYediePhone> with TickerProviderStateMixin {
//   // ===== CONTRÔLEURS YÉDIÉ =====
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _telephoneController = TextEditingController();
//   final TextEditingController _motDePasseController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ RÉUTILISÉ ADAPTÉ MOBILE YÉDIÉ
//   final UnifiedUserCreationService _unifiedService =
//       UnifiedUserCreationService();

//   // ===== INSTANCES DES BASES DE DONNÉES YÉDIÉ =====
//   final DonneesRolesYedie _donneesRoles = DonneesRolesYedie();
//   final DonneesTableau _donneesvilles = DonneesTableau();
//   final DonneesMagasins _dbMagasins = DonneesMagasins();

//   // ===== ÉTATS DU FORMULAIRE MOBILE YÉDIÉ =====
//   String? _selectedVille;
//   String? _selectedImage;
//   bool _affecterEntrepot = false;
//   String? _selectedEntrepot;
//   List<Magasin> _entrepotsExport = <Magasin>[];
//   List<String> _rolesInternesSelectionnes = <String>[];
//   List<String> _rolesExternesSelectionnes = <String>[];
//   final LimitsService _limitsService = LimitsService();
//   // 🎯 ÉTATS POUR LA PROGRESSION MOBILE YÉDIÉ
//   bool _isCreating = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;
//   bool _showProgress = false;

//   // 🎯 ANIMATIONS MOBILES YÉDIÉ
//   late AnimationController _slideController;
//   late AnimationController _fadeController;
//   late AnimationController _pulseController;
//   late Animation<Offset> _slideAnimation;
//   late Animation<double> _fadeAnimation;
//   late Animation<double> _pulseAnimation;

//   // ===== ÉTATS DE VALIDATION MOBILE YÉDIÉ =====
//   bool _isFormValid = false;
//   Map<String, String> _fieldErrors = {};

//   // 🎯 CONFIGURATION YÉDIÉ MOBILE
//   UserTypeConfig get _yedieConfig => UserTypeConfig.configs[UserType.yedie]!;

//   @override
//   void initState() {
//     super.initState();

//     // 🎯 INITIALISATION EXPLICITE DES LISTES YÉDIÉ
//     _entrepotsExport = <Magasin>[];
//     _rolesInternesSelectionnes = <String>[];
//     _rolesExternesSelectionnes = <String>[];

//     // 🎯 INITIALISATION DES ANIMATIONS MOBILES YÉDIÉ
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

//     _chargerEntrepotsExport();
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

//   // ===== MÉTHODES UTILITAIRES ADAPTÉES MOBILE YÉDIÉ =====
//   Future<void> _chargerEntrepotsExport() async {
//     try {
//       final List<Magasin> entrepots =
//           await _dbMagasins.getEntrepotsDeStockageAsync();
//       if (mounted) {
//         setState(() {
//           _entrepotsExport = entrepots ?? <Magasin>[];
//         });
//       }
//     } catch (e) {
//       print('Erreur chargement entrepôts Yédié: $e');
//       if (mounted) {
//         setState(() {
//           _entrepotsExport = <Magasin>[];
//         });
//         _showErrorMessage('Erreur lors du chargement des entrepôts');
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
//           backgroundColor: AppColors.vert,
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
//       _rolesExternesSelectionnes = <String>[];
//       _affecterEntrepot = false;
//       _selectedEntrepot = null;
//       _fieldErrors.clear();
//       _isFormValid = false;
//     });
//   }

//   // 🎯 VALIDATION MOBILE YÉDIÉ TEMPS RÉEL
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
//     final List<String> rolesExternes = _rolesExternesSelectionnes ?? <String>[];

//     if (rolesInternes.isEmpty && rolesExternes.isEmpty) {
//       errors['roles'] = 'Au moins un rôle Yédié est requis';
//     }

//     if (_affecterEntrepot &&
//         (_selectedEntrepot == null || _selectedEntrepot!.isEmpty)) {
//       errors['entrepot'] =
//           'Sélectionnez un entrepôt ou désactivez l\'affectation';
//     }

//     setState(() {
//       _fieldErrors = errors;
//       _isFormValid = errors.isEmpty;
//     });
//   }

//   // 🎯 DONNÉES SPÉCIFIQUES YÉDIÉ MOBILE
//   Map<String, dynamic> _getYedieSpecificDataMobile() {
//     return {
//       'typeYedie': true,
//       'accesEntrepot': true,
//       'gestionExport': true,
//       'privilegesSpeciaux': <String>[
//         'acces_entrepot_export',
//         'gestion_stock_yedie',
//         'export_international',
//         'mobile_warehouse_management'
//       ],
//       'entrepotAffecte': _selectedEntrepot,
//       'niveauAcces': 'yedie_premium_mobile',
//       'createdFrom': 'mobile',
//       'formationRequise': true,
//       'estInterne': _affecterEntrepot,
//       'isAffectedToMagasin': _affecterEntrepot,
//       'mobileOptimized': true,
//       'platform': 'yedie_mobile',
//     };
//   } // ===== INTERFACE UTILISATEUR MOBILE YÉDIÉ OPTIMISÉE =====

//   /// En-tête mobile Yédié avec progression et branding vert
//   Widget _buildMobileHeaderYedie() {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 300),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             AppColors.vert,
//             AppColors.vert.withOpacity(0.8),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.vert.withOpacity(0.4),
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
//                         : Icons.local_shipping_outlined,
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
//                           ? 'CRÉATION YÉDIÉ EN COURS...'
//                           : 'NOUVEL UTILISATEUR YÉDIÉ',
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
//                           : 'Entrepôts & Export - Mobile',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Yédié Mobile
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: Colors.white.withOpacity(0.3)),
//                 ),
//                 child: const Text(
//                   'YÉDIÉ',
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

//   /// Section mobile Yédié avec style uniforme vert
//   Widget _buildMobileSectionYedie({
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
//         border: Border.all(color: AppColors.vert.withOpacity(0.2)),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.vert.withOpacity(0.1),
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
//               color: headerColor ?? AppColors.vert.withOpacity(0.1),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(color: AppColors.vert.withOpacity(0.2)),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(8),
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     icon,
//                     color: AppColors.vert,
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
//                       color: AppColors.vert.withOpacity(0.9),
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

//   /// Section affectation entrepôt Yédié mobile
//   Widget _buildEntrepotSectionYedieMobile() {
//     return _buildMobileSectionYedie(
//       title: 'AFFECTATION À UN ENTREPÔT',
//       icon: Icons.local_shipping_outlined,
//       trailing: Switch(
//         value: _affecterEntrepot,
//         onChanged: (value) {
//           setState(() {
//             _affecterEntrepot = value;
//             if (!value) {
//               _selectedEntrepot = null;
//             }
//             _validateForm();
//           });
//         },
//         activeColor: AppColors.vert,
//         materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//       ),
//       isExpanded: _affecterEntrepot,
//       children: [
//         // Information spéciale Yédié Mobile
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             color: AppColors.vert.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(8),
//             border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//           ),
//           child: Row(
//             children: [
//               Icon(
//                 Icons.local_shipping,
//                 color: AppColors.vert,
//                 size: 18,
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   'Yédié Mobile: Gestion entrepôt optimisée mobile',
//                   style: TextStyle(
//                     fontSize: 11,
//                     color: AppColors.vert.withOpacity(0.9),
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),

//         const SizedBox(height: 12),

//         if (_entrepotsExport.isEmpty) ...[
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
//                     'Aucun entrepôt disponible.\nCréez d\'abord des entrepôts.',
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
//             'Sélectionnez un entrepôt :',
//             style: TextStyle(
//               fontSize: 13,
//               fontWeight: FontWeight.w600,
//               color: Colors.grey.shade700,
//             ),
//           ),
//           const SizedBox(height: 12),

//           // 🎯 LISTE VERTICALE POUR MOBILE YÉDIÉ
//           ...List.generate(_entrepotsExport.length, (index) {
//             final entrepot = _entrepotsExport[index];
//             final isSelected = _selectedEntrepot == entrepot.id;

//             return Padding(
//               padding: const EdgeInsets.only(bottom: 8),
//               child: ModelMagasinGestionUser(
//                 ville: entrepot.ville,
//                 nomMagasin: entrepot.nom,
//                 isSelected: isSelected,
//                 onTap: () {
//                   setState(() {
//                     _selectedEntrepot = isSelected ? null : entrepot.id;
//                     _validateForm();
//                   });
//                 },
//                 typeMagasin: entrepot.type,
//               ),
//             );
//           }),
//         ],

//         // Message d'erreur entrepôt
//         if (_fieldErrors.containsKey('entrepot')) ...[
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
//                     _fieldErrors['entrepot']!,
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

//   /// Résumé des rôles Yédié mobile avec style spécialisé
//   Widget _buildRolesSummaryYedieMobile() {
//     final int totalRolesInternes = _rolesInternesSelectionnes?.length ?? 0;
//     final int totalRolesExternes = _rolesExternesSelectionnes?.length ?? 0;
//     final int totalRoles = totalRolesInternes + totalRolesExternes;

//     if (totalRoles == 0) return const SizedBox.shrink();

//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             AppColors.vert.withOpacity(0.1),
//             AppColors.vert.withOpacity(0.05),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(6),
//                 decoration: BoxDecoration(
//                   color: AppColors.vert,
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: const Icon(
//                   Icons.local_shipping,
//                   color: Colors.white,
//                   size: 16,
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   '$totalRoles rôle(s) Yédié sélectionné(s)',
//                   style: TextStyle(
//                     fontSize: 13,
//                     color: AppColors.vert.withOpacity(0.9),
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 8),
//           Row(
//             children: [
//               if (totalRolesInternes > 0)
//                 Container(
//                   padding:
//                       const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//                   ),
//                   child: Text(
//                     'Internes: $totalRolesInternes',
//                     style: TextStyle(
//                       fontSize: 10,
//                       color: AppColors.vert.withOpacity(0.9),
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               if (totalRolesInternes > 0 && totalRolesExternes > 0)
//                 const SizedBox(width: 8),
//               if (totalRolesExternes > 0)
//                 Container(
//                   padding:
//                       const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.15),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.vert.withOpacity(0.25)),
//                   ),
//                   child: Text(
//                     'Externes: $totalRolesExternes',
//                     style: TextStyle(
//                       fontSize: 10,
//                       color: AppColors.vert.withOpacity(0.8),
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   /// Champ avec validation mobile Yédié
//   Widget _buildValidatedFieldYedie({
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
//           borderColor:
//               hasError ? Colors.red.shade300 : AppColors.vert.withOpacity(0.3),
//           focusedBorderColor: hasError ? Colors.red.shade400 : AppColors.vert,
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

//   /// Bouton création Yédié mobile stylé avec animations
//   Widget _buildCreateButtonYedieMobile() {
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
//                   AppColors.vert,
//                   AppColors.vert.withOpacity(0.8),
//                 ],
//               ),
//         color: (_isCreating || !_isFormValid) ? Colors.grey.shade400 : null,
//         boxShadow: (_isCreating || !_isFormValid)
//             ? null
//             : [
//                 BoxShadow(
//                   color: AppColors.vert.withOpacity(0.4),
//                   blurRadius: 8,
//                   offset: const Offset(0, 4),
//                 ),
//               ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           borderRadius: BorderRadius.circular(12),
//           onTap: (_isCreating || !_isFormValid) ? null : _createUserYedieMobile,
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
//                   _isCreating ? 'CRÉATION YÉDIÉ...' : 'CRÉER UTILISATEUR',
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
//   } // ===== MÉTHODE PRINCIPALE - CRÉATION YÉDIÉ MOBILE =====

//   Future<void> _createUserYedieMobile() async {
//     if (!_isFormValid) {
//       _showErrorMessage('Veuillez corriger les erreurs du formulaire');
//       return;
//     }
//      bool canCreate = await _limitsService.canCreateUser(context);
//     if (!canCreate) {
//       // La fonction canCreateProduct affichera automatiquement une alerte animée
//       return;
//     }

//     setState(() {
//       _isCreating = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Initialisation Yédié Mobile...';
//       _showProgress = true;
//     });

//     try {
//       // 🎯 PROGRESSION : Préparation des données Yédié
//       setState(() {
//         _progressMessage = 'Préparation des données Yédié...';
//         _progressValue = 0.2;
//       });

//       final List<String> allRoles = <String>[
//         ...(_rolesInternesSelectionnes ?? <String>[]),
//         ...(_rolesExternesSelectionnes ?? <String>[])
//       ];

//       if (!mounted) return;

//       // 🎯 PROGRESSION : Création de l'utilisateur Yédié
//       setState(() {
//         _progressMessage = 'Création de l\'utilisateur Yédié...';
//         _progressValue = 0.5;
//       });

//       final Map<String, dynamic> result =
//           await _unifiedService.createUserOneClick(
//         name: _nomController.text.trim(),
//         phone: _telephoneController.text.trim(),
//         password: _motDePasseController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRoles,
//         userType: UserType.yedie, // YÉDIÉ TYPE MOBILE
//         magasinId: _affecterEntrepot ? _selectedEntrepot : null,
//         selectedImage: _selectedImage,
//         context: context,
//         additionalData: _getYedieSpecificDataMobile(),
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
//         // 🎯 PROGRESSION : Finalisation Yédié
//         setState(() {
//           _progressMessage = 'Finalisation Yédié Mobile...';
//           _progressValue = 0.9;
//         });

//         String userId = result['userData']?['id'] ?? '';

//         // 🎯 PROGRESSION : Succès
//         setState(() {
//           _progressMessage = 'Utilisateur Yédié créé !';
//           _progressValue = 1.0;
//         });

//         // Données formatées pour le callback Yédié Mobile
//         final Map<String, dynamic> formattedUserDataYedie = {
//           'id': userId,
//           'nomUtilisateur': result['userData']?['nomUtilisateur'] ??
//               _nomController.text.trim(),
//           'phone':
//               result['userData']?['phone'] ?? _telephoneController.text.trim(),
//           'ville': result['userData']?['ville'] ?? _selectedVille,
//           'password': result['userData']?['password'] ??
//               _motDePasseController.text.trim(),
//           'photoUrl': result['userData']?['photoUrl'] ?? _selectedImage ?? '',
//           'isAffectedToMagasin': _affecterEntrepot,
//           'selectedMagasin': _affecterEntrepot ? _selectedEntrepot : null,
//           'roles': allRoles,
//           'estInterne': _affecterEntrepot,
//           'estEnLigne': false,
//           'userType': 'yedie',
//           'accesEntrepot': true,
//           'gestionExport': true,
//           'createdFrom': 'mobile',
//           'privilegesSpeciaux': [
//             'acces_entrepot_export',
//             'gestion_stock_yedie',
//             'export_international',
//             'mobile_warehouse_management'
//           ],
//           'entrepotAffecte': _selectedEntrepot,
//           'niveauAcces': 'yedie_premium_mobile',
//           'formationRequise': true,
//           'mobileOptimized': true,
//           'platform': 'yedie_mobile',
//           'createdAt': DateTime.now().toIso8601String(),
//         };

//         await Future.delayed(const Duration(milliseconds: 500));

//         if (mounted) {
//           _showSuccessMessage('Utilisateur Yédié créé avec succès ! 🚛');

//           if (widget.onUserAdded != null) {
//             widget.onUserAdded!(formattedUserDataYedie);
//           }

//           _resetForm();
//           Navigator.of(context).pop();
//         }
//       } else {
//         final String errorMessage =
//             result['message'] ?? 'Erreur lors de la création Yédié';
//         _showErrorMessage(errorMessage);
//       }
//     } catch (e) {
//       print('Erreur dans _createUserYedieMobile: $e');
//       _showErrorMessage('Erreur inattendue Yédié: ${e.toString()}');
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

//   // ===== BUILD METHOD PRINCIPAL MOBILE YÉDIÉ =====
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
//                 color: AppColors.vert.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(6),
//               ),
//               child: Icon(
//                 Icons.local_shipping_outlined,
//                 color: AppColors.vert,
//                 size: 18,
//               ),
//             ),
//             const SizedBox(width: 8),
//             const Text(
//               'Nouvel Utilisateur Yédié',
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
//           // Badge validation Yédié
//           Container(
//             margin: const EdgeInsets.only(right: 16),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 if (_isFormValid)
//                   Icon(
//                     Icons.check_circle,
//                     color: AppColors.vert,
//                     size: 20,
//                   ),
//                 const SizedBox(width: 4),
//                 Container(
//                   padding:
//                       const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(10),
//                     border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//                   ),
//                   child: Text(
//                     widget.selectedUserType ?? 'YÉDIÉ',
//                     style: TextStyle(
//                       fontSize: 9,
//                       fontWeight: FontWeight.bold,
//                       color: AppColors.vert,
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
//                 // En-tête Yédié avec progression
//                 _buildMobileHeaderYedie(),

//                 const SizedBox(height: 20),

//                 // Section Informations personnelles Yédié
//                 _buildMobileSectionYedie(
//                   title: 'INFORMATIONS PERSONNELLES',
//                   icon: Icons.person_outline,
//                   children: [
//                     // Photo de profil centrée Yédié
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

//                     const SizedBox(height: 20),

//                     // Nom complet Yédié
//                     _buildValidatedFieldYedie(
//                       controller: _nomController,
//                       hint: 'Nom et prénom (Ex: Jean Kouassi)',
//                       icon: Icons.person_outline,
//                       fieldKey: 'nom',
//                     ),

//                     const SizedBox(height: 16),

//                     // Téléphone Yédié
//                     _buildValidatedFieldYedie(
//                       controller: _telephoneController,
//                       hint: '07 79 37 29 68',
//                       icon: Icons.phone,
//                       fieldKey: 'telephone',
//                       keyboardType: TextInputType.phone,
//                     ),

//                     const SizedBox(height: 16),

//                     // Mot de passe Yédié
//                     _buildValidatedFieldYedie(
//                       controller: _motDePasseController,
//                       hint: 'Mot de passe (min. 6 caractères)',
//                       icon: Icons.lock_outline,
//                       fieldKey: 'password',
//                       obscureText: true,
//                     ),

//                     const SizedBox(height: 16),

//                     // Sélection de ville Yédié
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

//                 // Section affectation entrepôt Yédié
//                 _buildEntrepotSectionYedieMobile(),

//                 const SizedBox(height: 16),

//                 // Section rôles Yédié spécialisés
//                 _buildMobileSectionYedie(
//                   title: 'RÔLES YÉDIÉ SPÉCIALISÉS',
//                   icon: Icons.admin_panel_settings_outlined,
//                   children: [
//                     // Information spéciale Yédié Mobile
//                     Container(
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         gradient: LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: [
//                             AppColors.vert.withOpacity(0.1),
//                             AppColors.vert.withOpacity(0.05),
//                           ],
//                         ),
//                         borderRadius: BorderRadius.circular(8),
//                         border:
//                             Border.all(color: AppColors.vert.withOpacity(0.3)),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.stars,
//                             color: AppColors.vert,
//                             size: 18,
//                           ),
//                           const SizedBox(width: 8),
//                           Expanded(
//                             child: Text(
//                               'Rôles Gestion Entrepôts & Export (Mobile)',
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 color: AppColors.vert.withOpacity(0.9),
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),

//                     const SizedBox(height: 16),

//                     // Container pour les rôles Yédié Mobile
//                     Container(
//                       decoration: BoxDecoration(
//                         color: AppColors.vert.withOpacity(0.05),
//                         borderRadius: BorderRadius.circular(10),
//                         border:
//                             Border.all(color: AppColors.vert.withOpacity(0.2)),
//                       ),
//                       child: ModelSectionRoles(
//                         title: 'Sélectionner les rôles Yédié',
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

//                     // Résumé des rôles sélectionnés Yédié
//                     _buildRolesSummaryYedieMobile(),

//                     // Message d'erreur rôles Yédié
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
//                       child: _buildCreateButtonYedieMobile(),
//                     ),
//                   ],
//                 ),

//                 // Message d'aide si en cours de création Yédié
//                 if (_isCreating) ...[
//                   const SizedBox(height: 16),
//                   Container(
//                     padding: const EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       color: AppColors.vert.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                       border:
//                           Border.all(color: AppColors.vert.withOpacity(0.3)),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.info_outline,
//                           color: AppColors.vert,
//                           size: 18,
//                         ),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Création utilisateur Yédié en cours... Ne fermez pas l\'application.',
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: AppColors.vert.withOpacity(0.9),
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],

//                 // Informations supplémentaires Yédié Mobile
//                 if (!_isCreating) ...[
//                   const SizedBox(height: 20),
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       gradient: LinearGradient(
//                         begin: Alignment.topLeft,
//                         end: Alignment.bottomRight,
//                         colors: [
//                           AppColors.vert.withOpacity(0.05),
//                           Colors.transparent,
//                         ],
//                       ),
//                       borderRadius: BorderRadius.circular(12),
//                       border:
//                           Border.all(color: AppColors.vert.withOpacity(0.2)),
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.smartphone,
//                               color: AppColors.vert,
//                               size: 18,
//                             ),
//                             const SizedBox(width: 8),
//                             Text(
//                               'Utilisateurs Yédié Mobile',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.bold,
//                                 color: AppColors.vert,
//                               ),
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           '• Gestion entrepôt mobile optimisée\n'
//                           '• Suivi stock en temps réel\n'
//                           '• Opérations export simplifiées\n'
//                           '• Notifications logistiques\n'
//                           '• Rapports mobiles détaillés',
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
