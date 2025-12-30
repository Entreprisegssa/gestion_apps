// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
// import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
// import 'package:gestion_apps/com%20un/data/donnees_magasin_gestion_users.dart';
// import 'package:gestion_apps/com%20un/data/donnees_roles.dart';
// import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
// import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
// import 'package:gestion_apps/com%20un/models/image_form.dart';
// import 'package:gestion_apps/com%20un/models/model_bouton.dart';
// import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
// import 'package:gestion_apps/com%20un/models/model_magasin_gestion_user.dart';
// import 'package:gestion_apps/com%20un/models/model_selection_roles.dart';
// import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/user_update_function.dart';

// import 'package:gestion_apps/variable/couleur.dart';

// class ModifierUtilisateurCom2Phone extends StatefulWidget {
//   final User utilisateur;
//   final Function(Map<String, dynamic>) onModified;
//   final VoidCallback onClose;

//   const ModifierUtilisateurCom2Phone({
//     Key? key,
//     required this.utilisateur,
//     required this.onModified,
//     required this.onClose,
//   }) : super(key: key);

//   @override
//   State<ModifierUtilisateurCom2Phone> createState() =>
//       _ModifierUtilisateurCom2PhoneState();
// }

// class _ModifierUtilisateurCom2PhoneState
//     extends State<ModifierUtilisateurCom2Phone>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _slideAnimation;

//   // 🎨 COULEURS PREMIUM/COM POUR PHONE
//   static Color _premiumPrimaryColor = AppColors.orange;
//   static const Color _premiumAccentColor = Color(0xFFFF7043);
//   static const Color _premiumGradientColor = Color(0xFFFF5722);
//   static const Color _premiumLightColor = Color(0xFFFFF3E0);

//   // Contrôleurs des champs
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _phoneController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ DE MODIFICATION PREMIUM
//   final UnifiedUserModificationService _unifiedModificationService =
//       UnifiedUserModificationService();

//   // États du formulaire adaptés phone
//   bool _phoneFieldReadOnly = true;
//   String? _selectedVille;
//   String? _selectedImage;
//   String? _initialImage;
//   bool _imageModified = false;
//   bool _affecterMagasin = false;
//   String? _selectedMagasin;
//   String? _ancienMagasinId;

//   // Variables de progression compactes phone
//   bool _isModifying = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;

//   // Rôles sélectionnés pour Premium
//   List<String> _selectedRolesInternes = [];
//   List<String> _selectedRolesExternes = [];
//   List<String> _selectedRolesSuperUsers = [];

//   // Instances des données spécialisées Premium
//   final DonneeUsers _dbUsers = DonneeUsers();
//   final DonneesMagasins _dbMagasins = DonneesMagasins();
//   final DonneesTableau _donneesvilles = DonneesTableau();
//   final DonneesRolesCom _donneesRolesCom = DonneesRolesCom();

//   // 🎯 LISTE COMPLÈTE POUR UTILISATEURS PREMIUM PHONE
//   List<Magasin> _magasins = [];
//   bool _isLoading = true;
//   String _loadingMessage = 'Chargement Premium...';

//   @override
//   void initState() {
//     super.initState();

//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(
//           milliseconds: 450), // Légèrement plus lent pour Premium
//     );

//     _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
//         CurvedAnimation(
//             parent: _animationController, curve: Curves.easeOutCubic));

//     _animationController.forward();

//     // 🎯 CHARGER TOUS LES MAGASINS POUR UTILISATEURS PREMIUM PHONE
//     _chargerMagasinsPremium().then((_) {
//       _loadUserDataPremium();
//     });
//   }

//   // 🎯 CHARGER TOUS LES MAGASINS PREMIUM AVEC UX PHONE
//   Future<void> _chargerMagasinsPremium() async {
//     setState(() {
//       _isLoading = true;
//       _loadingMessage = 'Chargement Premium...';
//     });

//     try {
//       await Future.delayed(const Duration(milliseconds: 400)); // UX phone
//       final magasins = await _dbMagasins.getEntrepotsExportAsync();

//       setState(() {
//         _magasins = magasins;
//         _isLoading = false;
//         _loadingMessage = '';
//       });

//       print('🏪 ${_magasins.length} magasins Premium chargés pour phone');
//     } catch (e) {
//       print('❌ Erreur chargement magasins Premium: $e');
//       setState(() {
//         _isLoading = false;
//         _loadingMessage = 'Erreur';
//       });

//       if (mounted) {
//         _showErrorMessage('Impossible de charger les magasins Premium');
//       }
//     }
//   }

//   // Charger les données utilisateur Premium
//   void _loadUserDataPremium() {
//     _nomController.text = widget.utilisateur.nomUtilisateur;
//     _phoneController.text = widget.utilisateur.telephone ?? '';

//     setState(() {
//       _selectedVille = widget.utilisateur.ville;
//       _selectedImage = widget.utilisateur.photoUrl;
//       _initialImage = widget.utilisateur.photoUrl;
//       _selectedRolesInternes = List.from(widget.utilisateur.rolesInternes);
//       _selectedRolesExternes = List.from(widget.utilisateur.rolesExternes);
//       _selectedRolesSuperUsers = List.from(widget.utilisateur.rolesSuperUsers);

//       // Détection magasin actuel pour utilisateur Premium
//       String? userMagasinId = _detectCurrentMagasin();

//       if (userMagasinId != null) {
//         bool magasinExists = _magasins.any((m) => m.id == userMagasinId);
//         if (magasinExists) {
//           _selectedMagasin = userMagasinId;
//           _ancienMagasinId = userMagasinId;
//           _affecterMagasin = true;
//           print('🏪 Magasin Premium détecté: $userMagasinId');
//         }
//       }
//     });
//   }

//   // Détecter le magasin actuel de l'utilisateur Premium
//   String? _detectCurrentMagasin() {
//     // Vérifier magasinId direct
//     if (widget.utilisateur.magasinId != null) {
//       return widget.utilisateur.magasinId;
//     }

//     // Utiliser la même logique que la version tablet
//     if (widget.utilisateur.magasin != null &&
//         widget.utilisateur.magasin.isNotEmpty) {
//       try {
//         if (widget.utilisateur.magasin.first is String) {
//           return widget.utilisateur.magasin.first as String?;
//         } else if (widget.utilisateur.magasin.first is Map ||
//             widget.utilisateur.magasin.first is Object) {
//           return widget.utilisateur.magasin.first.id;
//         }
//       } catch (e) {
//         print('❌ Erreur extraction ID magasin Premium: $e');
//       }
//     }

//     return null;
//   }

//   @override
//   void dispose() {
//     _animationController.dispose();
//     _nomController.dispose();
//     _phoneController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }

//   // Fermer le bottom sheet avec animation Premium
//   void _closeBottomSheet() {
//     _animationController.reverse().then((_) {
//       Navigator.of(context).pop();
//     });
//   } // 🎯 MÉTHODE PRINCIPALE MODIFICATION PREMIUM PHONE

//   Future<void> _saveModificationsPremium() async {
//     // Validations spécifiques utilisateurs Premium
//     if (_nomController.text.isEmpty || _selectedVille == null) {
//       _showErrorMessage(
//           'Veuillez remplir tous les champs obligatoires Premium');
//       return;
//     }

//     // Vérification rôles Premium
//     List<String> allRolesPremium = [
//       ..._selectedRolesInternes,
//       ..._selectedRolesExternes,
//       ..._selectedRolesSuperUsers
//     ];

//     if (allRolesPremium.isEmpty) {
//       _showErrorMessage('Veuillez sélectionner au moins un rôle Premium');
//       return;
//     }

//     setState(() {
//       _isModifying = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Modification Premium...';
//     });

//     try {
//       // 🎯 UTILISATION DU SERVICE UNIFIÉ SPÉCIALISÉ PREMIUM
//       final result = await _unifiedModificationService.modifyPremiumUser(
//         originalUser: widget.utilisateur,
//         name: _nomController.text.trim(),
//         phone: _phoneController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRolesPremium,
//         magasinId: _affecterMagasin ? _selectedMagasin : null,
//         selectedImage: _selectedImage,
//         newPassword: _passwordController.text.isNotEmpty
//             ? _passwordController.text
//             : null,
//         imageModified: _imageModified,
//         ancienMagasinId: _ancienMagasinId,
//         context: context,
//         onProgress: (message, progress) {
//           if (mounted) {
//             setState(() {
//               _progressMessage = message;
//               _progressValue = progress;
//             });
//           }
//         },
//       );

//       if (result['success']) {
//         _showSuccessMessage('✅ Utilisateur Premium modifié !');
//         widget.onModified(result['userData']);

//         // Fermeture avec délai UX Premium
//         await Future.delayed(const Duration(milliseconds: 1200));
//         _closeBottomSheet();
//       } else {
//         _showErrorMessage('❌ ${result['message']}');
//       }
//     } catch (e) {
//       _showErrorMessage('❌ Erreur Premium: $e');
//       print('🚨 Erreur modification Premium: $e');
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isModifying = false;
//           _progressValue = 0.0;
//           _progressMessage = '';
//         });
//       }
//     }
//   }

//   // Messages d'erreur stylisés Premium phone
//   void _showErrorMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               Icon(Icons.error_outline, color: Colors.white, size: 20),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   message,
//                   style: const TextStyle(
//                       fontSize: 14, fontWeight: FontWeight.w500),
//                 ),
//               ),
//             ],
//           ),
//           backgroundColor: Colors.red.shade600,
//           behavior: SnackBarBehavior.floating,
//           shape:
//               RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//           duration: const Duration(seconds: 4),
//           margin: const EdgeInsets.all(12),
//         ),
//       );
//     }
//   }

//   // Messages de succès stylisés Premium phone
//   void _showSuccessMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: Text(
//                   message,
//                   style: const TextStyle(
//                       fontSize: 14, fontWeight: FontWeight.w500),
//                 ),
//               ),
//             ],
//           ),
//           backgroundColor: Colors.green.shade600,
//           behavior: SnackBarBehavior.floating,
//           shape:
//               RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//           duration: const Duration(seconds: 3),
//           margin: const EdgeInsets.all(12),
//         ),
//       );
//     }
//   }

//   // 🎯 EN-TÊTE PREMIUM COMPACT AVEC PROGRESSION PHONE
//   Widget _buildPremiumCompactHeader() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             _premiumPrimaryColor,
//             _premiumAccentColor,
//             _premiumGradientColor,
//           ],
//         ),
//         borderRadius: const BorderRadius.only(
//           topLeft: Radius.circular(20),
//           topRight: Radius.circular(20),
//         ),
//       ),
//       child: Column(
//         children: [
//           // Poignée du bottom sheet Premium
//           Center(
//             child: Container(
//               margin: const EdgeInsets.only(bottom: 12),
//               width: 40,
//               height: 4,
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.6),
//                 borderRadius: BorderRadius.circular(2),
//               ),
//             ),
//           ),

//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Icon(
//                   _isModifying ? Icons.hourglass_empty : Icons.diamond,
//                   color: Colors.white,
//                   size: 22,
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       _isModifying ? 'MODIFICATION...' : 'MODIFIER PREMIUM',
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                         letterSpacing: 0.5,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       _isModifying
//                           ? _progressMessage
//                           : widget.utilisateur.nomUtilisateur,
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Premium compact
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12),
//                   border: Border.all(color: Colors.white.withOpacity(0.3)),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(Icons.star, color: Colors.white, size: 12),
//                     const SizedBox(width: 4),
//                     const Text(
//                       'PREMIUM',
//                       style: TextStyle(
//                         fontSize: 10,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                         letterSpacing: 0.8,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),

//           // Progression Premium compacte
//           if (_isModifying) ...[
//             const SizedBox(height: 12),
//             Column(
//               children: [
//                 ClipRRect(
//                   borderRadius: BorderRadius.circular(6),
//                   child: LinearProgressIndicator(
//                     value: _progressValue,
//                     backgroundColor: Colors.white.withOpacity(0.3),
//                     valueColor:
//                         const AlwaysStoppedAnimation<Color>(Colors.white),
//                     minHeight: 4,
//                   ),
//                 ),
//                 const SizedBox(height: 6),
//                 Row(
//                   children: [
//                     SizedBox(
//                       width: 12,
//                       height: 12,
//                       child: CircularProgressIndicator(
//                         strokeWidth: 1.5,
//                         valueColor:
//                             const AlwaysStoppedAnimation<Color>(Colors.white),
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     Text(
//                       '${(_progressValue * 100).toInt()}%',
//                       style: TextStyle(
//                         fontSize: 11,
//                         color: Colors.white.withOpacity(0.9),
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   // 🎯 MÉTHODE POUR SECTIONS COMPACTES PREMIUM PHONE
//   Widget _buildPremiumCompactSection({
//     required String title,
//     required IconData icon,
//     required List<Widget> children,
//     Widget? trailing,
//     Color? headerColor,
//     bool isDisabled = false,
//   }) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: isDisabled ? Colors.grey.shade100 : Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(
//           color: isDisabled
//               ? Colors.grey.shade300
//               : _premiumPrimaryColor.withOpacity(0.15),
//           width: 1.5,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(isDisabled ? 0.02 : 0.04),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: headerColor ??
//                   (isDisabled
//                       ? Colors.grey.shade200
//                       : _premiumPrimaryColor.withOpacity(0.06)),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(
//                   color: isDisabled
//                       ? Colors.grey.shade300
//                       : _premiumPrimaryColor.withOpacity(0.15),
//                   width: 1,
//                 ),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(6),
//                   decoration: BoxDecoration(
//                     color: isDisabled
//                         ? Colors.grey.shade300
//                         : _premiumPrimaryColor.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     icon,
//                     color: isDisabled
//                         ? Colors.grey.shade500
//                         : _premiumPrimaryColor,
//                     size: 18,
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text(
//                     title,
//                     style: TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.bold,
//                       color: isDisabled ? Colors.grey.shade600 : Colors.black87,
//                     ),
//                   ),
//                 ),
//                 if (trailing != null) trailing,
//               ],
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(12),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: children,
//             ),
//           ),
//         ],
//       ),
//     );
//   } // 🎯 SECTION MAGASINS PREMIUM COMPACTE PHONE

//   Widget _buildPremiumCompactMagasinSection() {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(
//           color: _premiumPrimaryColor.withOpacity(0.15),
//           width: 1.5,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.04),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//               color: _premiumPrimaryColor.withOpacity(0.06),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(
//                   color: _premiumPrimaryColor.withOpacity(0.15),
//                   width: 1,
//                 ),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(6),
//                   decoration: BoxDecoration(
//                     color: _premiumPrimaryColor.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     Icons.business_center,
//                     color: _premiumPrimaryColor,
//                     size: 18,
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 const Expanded(
//                   child: Text(
//                     'MAGASIN PREMIUM',
//                     style: TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.black87,
//                     ),
//                   ),
//                 ),
//                 Switch.adaptive(
//                   value: _affecterMagasin,
//                   onChanged: (value) {
//                     setState(() {
//                       _affecterMagasin = value;
//                       if (!value) {
//                         _selectedMagasin = null;
//                       }
//                     });
//                   },
//                   activeColor: _premiumPrimaryColor,
//                 ),
//               ],
//             ),
//           ),
//           if (_affecterMagasin) ...[
//             Padding(
//               padding: const EdgeInsets.all(12),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Message Premium compact
//                   Container(
//                     padding: const EdgeInsets.all(10),
//                     decoration: BoxDecoration(
//                       gradient: LinearGradient(
//                         colors: [
//                           _premiumPrimaryColor.withOpacity(0.1),
//                           _premiumAccentColor.withOpacity(0.05),
//                         ],
//                       ),
//                       borderRadius: BorderRadius.circular(8),
//                       border: Border.all(
//                         color: _premiumPrimaryColor.withOpacity(0.3),
//                         width: 1,
//                       ),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.diamond,
//                           color: _premiumPrimaryColor,
//                           size: 16,
//                         ),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Accès Premium : tous les magasins disponibles',
//                             style: TextStyle(
//                               fontSize: 11,
//                               color: _premiumPrimaryColor,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                   const SizedBox(height: 12),

//                   // Chargement ou liste Premium
//                   if (_isLoading) ...[
//                     Container(
//                       padding: const EdgeInsets.all(20),
//                       decoration: BoxDecoration(
//                         color: Colors.grey.shade50,
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       child: Column(
//                         children: [
//                           SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(
//                               strokeWidth: 2,
//                               valueColor: AlwaysStoppedAnimation<Color>(
//                                   _premiumPrimaryColor),
//                             ),
//                           ),
//                           const SizedBox(height: 8),
//                           Text(
//                             _loadingMessage,
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: Colors.grey.shade600,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ] else if (_magasins.isEmpty) ...[
//                     Container(
//                       padding: const EdgeInsets.all(12),
//                       decoration: BoxDecoration(
//                         color: Colors.grey.shade50,
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.warning_amber_outlined,
//                             color: Colors.orange.shade600,
//                             size: 20,
//                           ),
//                           const SizedBox(width: 8),
//                           Expanded(
//                             child: Text(
//                               'Aucun magasin Premium disponible',
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 color: Colors.grey.shade700,
//                                 fontWeight: FontWeight.w500,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ] else ...[
//                     // En-tête liste Premium
//                     Row(
//                       children: [
//                         Icon(
//                           Icons.store,
//                           color: _premiumPrimaryColor,
//                           size: 16,
//                         ),
//                         const SizedBox(width: 6),
//                         Text(
//                           'Magasins Premium (${_magasins.length})',
//                           style: TextStyle(
//                             fontSize: 13,
//                             fontWeight: FontWeight.w700,
//                             color: Colors.grey.shade800,
//                           ),
//                         ),
//                         const Spacer(),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 6, vertical: 2),
//                           decoration: BoxDecoration(
//                             color: _premiumPrimaryColor.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Text(
//                             'COMPLET',
//                             style: TextStyle(
//                               fontSize: 9,
//                               fontWeight: FontWeight.bold,
//                               color: _premiumPrimaryColor,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),

//                     const SizedBox(height: 10),

//                     // Grille compacte pour phone
//                     ListView.builder(
//                       shrinkWrap: true,
//                       physics: const NeverScrollableScrollPhysics(),
//                       itemCount: _magasins.length,
//                       itemBuilder: (context, index) {
//                         final magasin = _magasins[index];
//                         final isSelected = _selectedMagasin == magasin.id;

//                         return ModelMagasinGestionUser(
//                           ville: magasin.ville,
//                           nomMagasin: magasin.nom,
//                           typeMagasin: magasin.type,
//                           isSelected: isSelected,
//                           onTap: () {
//                             setState(() {
//                               _selectedMagasin = isSelected ? null : magasin.id;
//                             });
//                           },
//                         );
//                       },
//                     ),

//                     if (_selectedMagasin != null) ...[
//                       const SizedBox(height: 10),
//                       Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           color: Colors.green.shade50,
//                           borderRadius: BorderRadius.circular(6),
//                           border: Border.all(color: Colors.green.shade200),
//                         ),
//                         child: Row(
//                           children: [
//                             Icon(
//                               Icons.check_circle_outline,
//                               color: Colors.green.shade600,
//                               size: 16,
//                             ),
//                             const SizedBox(width: 6),
//                             Expanded(
//                               child: Text(
//                                 'Sélectionné: ${_magasins.firstWhere((m) => m.id == _selectedMagasin).nom}',
//                                 style: TextStyle(
//                                   fontSize: 11,
//                                   color: Colors.green.shade700,
//                                   fontWeight: FontWeight.w500,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ],
//                 ],
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final List<String> _villes = _donneesvilles.ville;

//     return AnimatedBuilder(
//       animation: _slideAnimation,
//       builder: (context, child) {
//         return Transform.translate(
//           offset: Offset(
//             0,
//             MediaQuery.of(context).size.height * _slideAnimation.value,
//           ),
//           child: DraggableScrollableSheet(
//             initialChildSize: 0.95,
//             minChildSize: 0.5,
//             maxChildSize: 0.95,
//             expand: false,
//             builder: (context, scrollController) {
//               return Container(
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: const BorderRadius.only(
//                     topLeft: Radius.circular(20),
//                     topRight: Radius.circular(20),
//                   ),
//                   boxShadow: [
//                     BoxShadow(
//                       color: _premiumPrimaryColor.withOpacity(0.1),
//                       blurRadius: 20,
//                       offset: const Offset(0, -5),
//                     ),
//                   ],
//                 ),
//                 child: Column(
//                   children: [
//                     // 🎯 EN-TÊTE PREMIUM COMPACT
//                     _buildPremiumCompactHeader(),

//                     // Contenu scrollable
//                     Expanded(
//                       child: SingleChildScrollView(
//                         controller: scrollController,
//                         padding: const EdgeInsets.all(16),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             // Section Informations personnelles Premium
//                             _buildPremiumCompactSection(
//                               title: 'Informations personnelles',
//                               icon: Icons.person_outline,
//                               children: [
//                                 // Photo centrée pour phone
//                                 Center(
//                                   child: Stack(
//                                     children: [
//                                       ImageForm(
//                                         width: 130,
//                                         height: 130,
//                                         initialImage: _selectedImage,
//                                         onImageSelected: (image) {
//                                           setState(() {
//                                             _selectedImage = image;
//                                             _imageModified = true;
//                                           });
//                                         },
//                                         label: '',
//                                       ),
//                                       if (_imageModified)
//                                         Positioned(
//                                           right: 4,
//                                           top: 4,
//                                           child: Container(
//                                             padding: const EdgeInsets.all(4),
//                                             decoration: BoxDecoration(
//                                               color: _premiumPrimaryColor,
//                                               shape: BoxShape.circle,
//                                             ),
//                                             child: const Icon(
//                                               Icons.edit,
//                                               color: Colors.white,
//                                               size: 12,
//                                             ),
//                                           ),
//                                         ),
//                                     ],
//                                   ),
//                                 ),

//                                 const SizedBox(height: 5),

//                                 // Champs empilés verticalement pour phone
//                                 ModelChampsAvecSuffixe(
//                                   controller: _nomController,
//                                   hint: 'Nom utilisateur Premium',
//                                   prefixIcon: Icons.person_outline,
//                                   onTap: () {},
//                                 ),

//                                 const SizedBox(height: 12),

//                                 ModelChampsAvecSuffixe(
//                                   controller: _phoneController,
//                                   hint: 'Numéro de téléphone',
//                                   prefixIcon: Icons.phone,
//                                   keyboardType: TextInputType.phone,
//                                   onTap: () {},
//                                   readOnly: _phoneFieldReadOnly,
//                                   enabled: !_phoneFieldReadOnly,
//                                 ),

//                                 const SizedBox(height: 12),

//                                 ModelChampsAvecSuffixe(
//                                   controller: _passwordController,
//                                   hint: 'Nouveau mot de passe',
//                                   prefixIcon: Icons.lock_outline,
//                                   onTap: () {},
//                                 ),

//                                 const SizedBox(height: 12),

//                                 ChampsSelectionAvecRecherche(
//                                   availableOptions: _villes,
//                                   selectedOption: _selectedVille,
//                                   onOptionSelected: (value) {
//                                     setState(() {
//                                       _selectedVille = value;
//                                     });
//                                   },
//                                   hint: 'Sélectionner une ville',
//                                   searchHint: 'Rechercher...',
//                                   dialogTitle: 'Ville',
//                                   prefixIcon: Icons.location_city,
//                                   showSuffixIcon: false,
//                                 ),
//                               ],
//                             ),

//                             // Section Magasin Premium
//                             _buildPremiumCompactMagasinSection(),

//                             // Section Rôles Premium
//                             _buildPremiumCompactSection(
//                               title: 'Rôles Premium',
//                               icon: Icons.admin_panel_settings_outlined,
//                               headerColor:
//                                   _premiumPrimaryColor.withOpacity(0.08),
//                               children: [
//                                 Container(
//                                   padding: const EdgeInsets.all(8),
//                                   decoration: BoxDecoration(
//                                     gradient: LinearGradient(
//                                       colors: [
//                                         _premiumPrimaryColor.withOpacity(0.05),
//                                         _premiumAccentColor.withOpacity(0.03),
//                                       ],
//                                     ),
//                                     borderRadius: BorderRadius.circular(8),
//                                     border: Border.all(
//                                       color:
//                                           _premiumPrimaryColor.withOpacity(0.2),
//                                     ),
//                                   ),
//                                   child: Row(
//                                     children: [
//                                       Icon(
//                                         Icons.star,
//                                         color: _premiumPrimaryColor,
//                                         size: 16,
//                                       ),
//                                       const SizedBox(width: 8),
//                                       Expanded(
//                                         child: Text(
//                                           'Privilèges Premium étendus',
//                                           style: TextStyle(
//                                             fontSize: 11,
//                                             color: _premiumPrimaryColor,
//                                             fontWeight: FontWeight.w600,
//                                           ),
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                                 const SizedBox(height: 12),
//                                 ModelSectionRoles(
//                                   title: 'Rôles internes Premium',
//                                   roles: _donneesRolesCom
//                                       .getNomsRolesParCategorie('interne'),
//                                   selectedRoles: _selectedRolesInternes,
//                                   onRolesChanged: (roles) {
//                                     setState(() {
//                                       _selectedRolesInternes = roles;
//                                     });
//                                   },
//                                   backgroundColor: Colors.white,
//                                 ),
//                               ],
//                             ),

//                             const SizedBox(height: 20),
//                           ],
//                         ),
//                       ),
//                     ),

//                     // Boutons d'action Premium compacts
//                     Container(
//                       padding: const EdgeInsets.all(16),
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                         border: Border(
//                           top: BorderSide(
//                             color: Colors.grey.shade200,
//                             width: 1,
//                           ),
//                         ),
//                       ),
//                       child: Row(
//                         children: [
//                           // Bouton annuler
//                           Expanded(
//                             child: OutlinedButton(
//                               onPressed:
//                                   _isModifying ? null : _closeBottomSheet,
//                               style: OutlinedButton.styleFrom(
//                                 padding:
//                                     const EdgeInsets.symmetric(vertical: 14),
//                                 side: BorderSide(
//                                   color: _isModifying
//                                       ? Colors.grey.shade300
//                                       : Colors.grey.shade400,
//                                 ),
//                                 shape: RoundedRectangleBorder(
//                                   borderRadius: BorderRadius.circular(8),
//                                 ),
//                               ),
//                               child: Text(
//                                 'ANNULER',
//                                 style: TextStyle(
//                                   color: _isModifying
//                                       ? Colors.grey.shade400
//                                       : Colors.grey.shade600,
//                                   fontWeight: FontWeight.w600,
//                                   fontSize: 13,
//                                 ),
//                               ),
//                             ),
//                           ),

//                           const SizedBox(width: 12),

//                           // Bouton modifier Premium
//                           Expanded(
//                             flex: 2,
//                             child: SafeActionButtons.custom(
//                               text: _isModifying
//                                   ? 'MODIFICATION...'
//                                   : 'MODIFIER PREMIUM',
//                               onPressed: _saveModificationsPremium,
//                               color: _isModifying
//                                   ? Colors.grey.shade400
//                                   : _premiumPrimaryColor,
//                               processingText: 'Modification...',
//                               icon: _isModifying
//                                   ? Icons.hourglass_empty
//                                   : Icons.diamond,
//                               height: 44,
//                               borderRadius: 8,
//                               onError: (error) {
//                                 _showErrorMessage('Erreur Premium: $error');
//                               },
//                               onSuccess: () {
//                                 // Géré dans _saveModificationsPremium
//                               },
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//         );
//       },
//     );
//   }
// }
