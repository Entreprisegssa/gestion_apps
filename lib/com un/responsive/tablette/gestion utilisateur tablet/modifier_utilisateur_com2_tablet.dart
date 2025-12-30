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

// class ModifierUtilisateurCom2Tablet extends StatefulWidget {
//   final User utilisateur;
//   final Function(Map<String, dynamic>) onModified;
//   final VoidCallback onClose;

//   const ModifierUtilisateurCom2Tablet({
//     Key? key,
//     required this.utilisateur,
//     required this.onModified,
//     required this.onClose,
//   }) : super(key: key);

//   @override
//   State<ModifierUtilisateurCom2Tablet> createState() =>
//       _ModifierUtilisateurCom2TabletState();
// }

// class _ModifierUtilisateurCom2TabletState
//     extends State<ModifierUtilisateurCom2Tablet>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _animation;

//   // 🎨 COULEURS PREMIUM/COM POUR TABLET
//   static Color _premiumPrimaryColor = AppColors.orange;
//   static const Color _premiumAccentColor = Color(0xFFFF7043);
//   static const Color _premiumGradientColor = Color(0xFFFF5722);

//   // Contrôleurs des champs
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _phoneController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ DE MODIFICATION PREMIUM
//   final UnifiedUserModificationService _unifiedModificationService =
//       UnifiedUserModificationService();

//   // États du formulaire adaptés tablet
//   bool _phoneFieldReadOnly = true;
//   String? _selectedVille;
//   String? _selectedImage;
//   String? _initialImage;
//   bool _imageModified = false;
//   bool _affecterMagasin = false;
//   String? _selectedMagasin;
//   String? _ancienMagasinId;

//   // Variables de progression spécifiques tablet
//   bool _isModifying = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;
//   bool _showDetailedProgress = false;

//   // Rôles sélectionnés pour Premium
//   List<String> _selectedRolesInternes = [];
//   List<String> _selectedRolesExternes = [];
//   List<String> _selectedRolesSuperUsers = [];

//   // Instances des données spécialisées Premium
//   final DonneeUsers _dbUsers = DonneeUsers();
//     final DonneesMagasins _dbMagasins = DonneesMagasins();
//       final DonneesTableau _donneesvilles = DonneesTableau();
//         final DonneesRolesCom _donneesRolesCom = DonneesRolesCom();

//   // 🎯 LISTE COMPLÈTE POUR UTILISATEURS PREMIUM TABLET
//   List<Magasin> _magasins = [];
//   bool _isLoading = true;
//   String _loadingMessage = 'Chargement des magasins Premium...';

//   @override
//   void initState() {
//     super.initState();

//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 400), // Plus lent pour tablet
//     );

//     _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
//         CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

//     _animationController.forward();

//     // 🎯 CHARGER TOUS LES MAGASINS POUR UTILISATEURS PREMIUM TABLET
//     _chargerMagasinsPremium().then((_) {
//       _loadUserDataPremium();
//     });
//   }

//   // 🎯 CHARGER TOUS LES MAGASINS PREMIUM AVEC GESTION D'ERREURS TABLET
//   Future<void> _chargerMagasinsPremium() async {
//     setState(() {
//       _isLoading = true;
//       _loadingMessage = 'Chargement des magasins Premium...';
//     });

//     try {
//       await Future.delayed(const Duration(milliseconds: 600)); // UX tablet
//       final magasins = await _dbMagasins.getEntrepotsExportAsync();

//       setState(() {
//         _magasins = magasins;
//         _isLoading = false;
//         _loadingMessage = '';
//       });

//       print('🏪 ${_magasins.length} magasins Premium chargés pour tablet');
//     } catch (e) {
//       print('❌ Erreur chargement magasins Premium: $e');
//       setState(() {
//         _isLoading = false;
//         _loadingMessage = 'Erreur de chargement';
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

//     // Utiliser la même logique que la version desktop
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

//   // Fermer panneau avec animation tablet
//   void _closePanel() {
//     _animationController.reverse().then((_) {
//       widget.onClose();
//     });
//   } // 🎯 MÉTHODE PRINCIPALE MODIFICATION PREMIUM TABLET

//   Future<void> _saveModificationsPremium() async {
//     // Validations spécifiques utilisateurs Premium
//     if (_nomController.text.isEmpty || _selectedVille == null) {
//       _showErrorMessage(
//           'Veuillez remplir tous les champs obligatoires pour l\'utilisateur Premium');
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

//     // Validation magasin pour Premium
//     if (_affecterMagasin && _selectedMagasin == null) {
//       _showErrorMessage(
//           'Veuillez sélectionner un magasin pour cet utilisateur Premium');
//       return;
//     }

//     setState(() {
//       _isModifying = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Initialisation de la modification Premium...';
//       _showDetailedProgress = true;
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
//         _showSuccessMessage('✅ Utilisateur Premium modifié avec succès !');

//         // Callback avec données mises à jour
//         widget.onModified(result['userData']);

//         // Fermeture avec délai pour UX tablet
//         await Future.delayed(const Duration(milliseconds: 1500));
//         _closePanel();
//       } else {
//         _showErrorMessage('❌ ${result['message']}');
//       }
//     } catch (e) {
//       _showErrorMessage(
//           '❌ Erreur inattendue lors de la modification Premium: $e');
//       print('🚨 Erreur modification Premium: $e');
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isModifying = false;
//           _progressValue = 0.0;
//           _progressMessage = '';
//           _showDetailedProgress = false;
//         });
//       }
//     }
//   }

//   // Messages d'erreur stylisés pour tablet Premium
//   void _showErrorMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               Icon(Icons.error_outline, color: Colors.white, size: 24),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Text(
//                   message,
//                   style: const TextStyle(
//                       fontSize: 16, fontWeight: FontWeight.w500),
//                 ),
//               ),
//             ],
//           ),
//           backgroundColor: Colors.red.shade600,
//           behavior: SnackBarBehavior.floating,
//           shape:
//               RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//           duration: const Duration(seconds: 5),
//           margin: const EdgeInsets.all(16),
//         ),
//       );
//     }
//   }

//   // Messages de succès stylisés pour tablet Premium
//   void _showSuccessMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               Icon(Icons.check_circle_outline, color: Colors.white, size: 24),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Text(
//                   message,
//                   style: const TextStyle(
//                       fontSize: 16, fontWeight: FontWeight.w500),
//                 ),
//               ),
//             ],
//           ),
//           backgroundColor: Colors.green.shade600,
//           behavior: SnackBarBehavior.floating,
//           shape:
//               RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//           duration: const Duration(seconds: 4),
//           margin: const EdgeInsets.all(16),
//         ),
//       );
//     }
//   }

//   // 🎯 EN-TÊTE PREMIUM AVEC PROGRESSION DÉTAILLÉE TABLET
//   Widget _buildPremiumHeaderWithProgress() {
//     return Container(
//       padding: const EdgeInsets.all(24),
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
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(
//             color: _premiumPrimaryColor.withOpacity(0.4),
//             blurRadius: 15,
//             offset: const Offset(0, 8),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(16),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//                 child: Icon(
//                   _isModifying ? Icons.hourglass_empty : Icons.diamond,
//                   color: Colors.white,
//                   size: 32,
//                 ),
//               ),
//               const SizedBox(width: 20),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       _isModifying
//                           ? 'MODIFICATION PREMIUM EN COURS...'
//                           : 'MODIFIER UTILISATEUR PREMIUM',
//                       style: const TextStyle(
//                         fontSize: 22,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                         letterSpacing: 0.5,
//                       ),
//                     ),
//                     const SizedBox(height: 6),
//                     Text(
//                       _isModifying
//                           ? _progressMessage
//                           : 'Utilisateur: ${widget.utilisateur.nomUtilisateur}',
//                       style: TextStyle(
//                         fontSize: 15,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Premium pour tablet
//               Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(25),
//                   border: Border.all(
//                       color: Colors.white.withOpacity(0.3), width: 2),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(Icons.star, color: Colors.white, size: 16),
//                     const SizedBox(width: 6),
//                     const Text(
//                       'PREMIUM',
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                         letterSpacing: 1.2,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),

//           // Progression détaillée pour tablet Premium
//           if (_isModifying && _showDetailedProgress) ...[
//             const SizedBox(height: 20),
//             Column(
//               children: [
//                 Row(
//                   children: [
//                     Expanded(
//                       child: ClipRRect(
//                         borderRadius: BorderRadius.circular(10),
//                         child: LinearProgressIndicator(
//                           value: _progressValue,
//                           backgroundColor: Colors.white.withOpacity(0.3),
//                           valueColor:
//                               const AlwaysStoppedAnimation<Color>(Colors.white),
//                           minHeight: 8,
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 16),
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 12, vertical: 6),
//                       decoration: BoxDecoration(
//                         color: Colors.white.withOpacity(0.2),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       child: Text(
//                         '${(_progressValue * 100).toInt()}%',
//                         style: const TextStyle(
//                           fontSize: 14,
//                           color: Colors.white,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 12),
//                 Container(
//                   padding:
//                       const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                   decoration: BoxDecoration(
//                     color: Colors.white.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Row(
//                     children: [
//                       SizedBox(
//                         width: 16,
//                         height: 16,
//                         child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           valueColor:
//                               const AlwaysStoppedAnimation<Color>(Colors.white),
//                         ),
//                       ),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(
//                           _progressMessage,
//                           style: TextStyle(
//                             fontSize: 13,
//                             color: Colors.white.withOpacity(0.9),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   // 🎯 MÉTHODE POUR SECTIONS STYLÉES PREMIUM TABLET
//   Widget _buildPremiumSection({
//     required String title,
//     required IconData icon,
//     required List<Widget> children,
//     Widget? trailing,
//     Color? headerColor,
//     bool isDisabled = false,
//     bool isExpanded = false,
//   }) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 24),
//       decoration: BoxDecoration(
//         color: isDisabled ? Colors.grey.shade100 : Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(
//           color: isDisabled
//               ? Colors.grey.shade300
//               : _premiumPrimaryColor.withOpacity(0.1),
//           width: 2,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(isDisabled ? 0.02 : 0.06),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(20),
//             decoration: BoxDecoration(
//               color: headerColor ??
//                   (isDisabled
//                       ? Colors.grey.shade200
//                       : _premiumPrimaryColor.withOpacity(0.05)),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(16),
//                 topRight: Radius.circular(16),
//               ),
//               border: Border(
//                 bottom: BorderSide(
//                   color: isDisabled
//                       ? Colors.grey.shade300
//                       : _premiumPrimaryColor.withOpacity(0.1),
//                   width: 2,
//                 ),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: isDisabled
//                         ? Colors.grey.shade300
//                         : _premiumPrimaryColor.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Icon(
//                     icon,
//                     color: isDisabled
//                         ? Colors.grey.shade500
//                         : _premiumPrimaryColor,
//                     size: 24,
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 Expanded(
//                   child: Text(
//                     title,
//                     style: TextStyle(
//                       fontSize: 18,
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
//             padding: EdgeInsets.all(isExpanded ? 24 : 20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: children,
//             ),
//           ),
//         ],
//       ),
//     );
//   } // 🎯 SECTION MAGASINS PREMIUM POUR TABLET

//   Widget _buildPremiumMagasinSection() {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 24),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(
//           color: _premiumPrimaryColor.withOpacity(0.1),
//           width: 2,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.06),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(20),
//             decoration: BoxDecoration(
//               color: _premiumPrimaryColor.withOpacity(0.05),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(16),
//                 topRight: Radius.circular(16),
//               ),
//               border: Border(
//                 bottom: BorderSide(
//                   color: _premiumPrimaryColor.withOpacity(0.1),
//                   width: 2,
//                 ),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: _premiumPrimaryColor.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Icon(
//                     Icons.business_center,
//                     color: _premiumPrimaryColor,
//                     size: 24,
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 const Expanded(
//                   child: Text(
//                     'AFFECTATION À UN MAGASIN PREMIUM',
//                     style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.black87,
//                     ),
//                   ),
//                 ),
//                 // Switch plus grand pour tablet
//                 Transform.scale(
//                   scale: 1.2,
//                   child: Switch(
//                     value: _affecterMagasin,
//                     onChanged: (value) {
//                       setState(() {
//                         _affecterMagasin = value;
//                         if (!value) {
//                           _selectedMagasin = null;
//                         }
//                       });
//                     },
//                     activeColor: _premiumPrimaryColor,
//                     materialTapTargetSize: MaterialTapTargetSize.padded,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           if (_affecterMagasin) ...[
//             Padding(
//               padding: const EdgeInsets.all(24),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Message d'information Premium pour tablet
//                   Container(
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       gradient: LinearGradient(
//                         colors: [
//                           _premiumPrimaryColor.withOpacity(0.1),
//                           _premiumAccentColor.withOpacity(0.05),
//                         ],
//                       ),
//                       borderRadius: BorderRadius.circular(12),
//                       border: Border.all(
//                         color: _premiumPrimaryColor.withOpacity(0.3),
//                         width: 1.5,
//                       ),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.diamond,
//                           color: _premiumPrimaryColor,
//                           size: 24,
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: RichText(
//                             text: TextSpan(
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 color: _premiumPrimaryColor,
//                                 fontWeight: FontWeight.w500,
//                                 height: 1.4,
//                               ),
//                               children: [
//                                 const TextSpan(
//                                   text: 'Accès ',
//                                 ),
//                                 TextSpan(
//                                   text: 'Premium',
//                                   style: TextStyle(
//                                     fontWeight: FontWeight.bold,
//                                     color: _premiumPrimaryColor,
//                                   ),
//                                 ),
//                                 const TextSpan(
//                                   text:
//                                       ' : tous les types de magasins sont disponibles pour cet utilisateur privilégié.',
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                   const SizedBox(height: 20),

//                   // Chargement ou liste des magasins Premium
//                   if (_isLoading) ...[
//                     Container(
//                       padding: const EdgeInsets.all(32),
//                       decoration: BoxDecoration(
//                         color: Colors.grey.shade50,
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(color: Colors.grey.shade200),
//                       ),
//                       child: Column(
//                         children: [
//                           SizedBox(
//                             width: 32,
//                             height: 32,
//                             child: CircularProgressIndicator(
//                               strokeWidth: 3,
//                               valueColor: AlwaysStoppedAnimation<Color>(
//                                   _premiumPrimaryColor),
//                             ),
//                           ),
//                           const SizedBox(height: 16),
//                           Text(
//                             _loadingMessage,
//                             style: TextStyle(
//                               fontSize: 16,
//                               color: Colors.grey.shade700,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ] else if (_magasins.isEmpty) ...[
//                     Container(
//                       padding: const EdgeInsets.all(24),
//                       decoration: BoxDecoration(
//                         color: Colors.grey.shade50,
//                         borderRadius: BorderRadius.circular(12),
//                         border: Border.all(color: Colors.grey.shade200),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.warning_amber_outlined,
//                             color: Colors.orange.shade600,
//                             size: 28,
//                           ),
//                           const SizedBox(width: 16),
//                           Expanded(
//                             child: Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(
//                                   'Aucun magasin Premium disponible',
//                                   style: TextStyle(
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.bold,
//                                     color: Colors.grey.shade800,
//                                   ),
//                                 ),
//                                 const SizedBox(height: 4),
//                                 Text(
//                                   'Veuillez contacter l\'administrateur pour configurer des magasins.',
//                                   style: TextStyle(
//                                     fontSize: 14,
//                                     color: Colors.grey.shade600,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ] else ...[
//                     // En-tête de la liste des magasins Premium
//                     Row(
//                       children: [
//                         Icon(
//                           Icons.store,
//                           color: _premiumPrimaryColor,
//                           size: 20,
//                         ),
//                         const SizedBox(width: 8),
//                         Text(
//                           'Magasins Premium disponibles (${_magasins.length})',
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w700,
//                             color: Colors.grey.shade800,
//                           ),
//                         ),
//                         const Spacer(),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 8, vertical: 4),
//                           decoration: BoxDecoration(
//                             color: _premiumPrimaryColor.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           child: Text(
//                             'ACCÈS COMPLET',
//                             style: TextStyle(
//                               fontSize: 11,
//                               fontWeight: FontWeight.bold,
//                               color: _premiumPrimaryColor,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),

//                     const SizedBox(height: 16),

//                     // Grille des magasins optimisée pour tablet Premium
//                     GridView.builder(
//                       shrinkWrap: true,
//                       physics: const NeverScrollableScrollPhysics(),
//                       gridDelegate:
//                           const SliverGridDelegateWithFixedCrossAxisCount(
//                         crossAxisCount: 3, // Plus d'éléments sur tablet
//                         childAspectRatio: 1.3,
//                         crossAxisSpacing: 12,
//                         mainAxisSpacing: 12,
//                       ),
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
//                       const SizedBox(height: 16),
//                       Container(
//                         padding: const EdgeInsets.all(12),
//                         decoration: BoxDecoration(
//                           color: Colors.green.shade50,
//                           borderRadius: BorderRadius.circular(8),
//                           border: Border.all(color: Colors.green.shade200),
//                         ),
//                         child: Row(
//                           children: [
//                             Icon(
//                               Icons.check_circle_outline,
//                               color: Colors.green.shade600,
//                               size: 20,
//                             ),
//                             const SizedBox(width: 8),
//                             Expanded(
//                               child: Text(
//                                 'Magasin sélectionné: ${_magasins.firstWhere((m) => m.id == _selectedMagasin).nom}',
//                                 style: TextStyle(
//                                   fontSize: 14,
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
//     final double screenWidth = MediaQuery.of(context).size.width;
//     final double panelWidth = screenWidth * 0.9; // 75% pour tablet

//     return AnimatedBuilder(
//       animation: _animation,
//       builder: (context, child) {
//         return Stack(
//           children: [
//             // Overlay sombre avec animation Premium
//             if (_animation.value < 1.0)
//               Positioned.fill(
//                 child: Container(
//                   color: Colors.black.withOpacity(0.5 * (1 - _animation.value)),
//                   child: GestureDetector(
//                     onTap: _isModifying ? null : _closePanel,
//                   ),
//                 ),
//               ),

//             // Panneau principal avec animation
//             Positioned(
//               top: 0,
//               bottom: 0,
//               right: 0,
//               width: panelWidth,
//               child: Transform.translate(
//                 offset: Offset(
//                   panelWidth * _animation.value,
//                   0,
//                 ),
//                 child: Material(
//                   elevation: 24,
//                   shadowColor: _premiumPrimaryColor.withOpacity(0.3),
//                   child: Container(
//                     decoration: BoxDecoration(
//                       color: Colors.grey.shade50,
//                       boxShadow: [
//                         BoxShadow(
//                           color: _premiumPrimaryColor.withOpacity(0.1),
//                           blurRadius: 20,
//                           offset: const Offset(-5, 0),
//                         ),
//                       ],
//                     ),
//                     child: child,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // 🎯 EN-TÊTE PREMIUM AVEC PROGRESSION
//           Padding(
//             padding: const EdgeInsets.all(24),
//             child: _buildPremiumHeaderWithProgress(),
//           ),

//           // Contenu du formulaire avec scroll
//           Expanded(
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.symmetric(horizontal: 24),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Section Informations personnelles Premium
//                   _buildPremiumSection(
//                     title: 'Informations personnelles',
//                     icon: Icons.person_outline,
//                     isExpanded: true,
//                     children: [
//                       Row(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           // Photo de profil optimisée tablet Premium
//                           Column(
//                             children: [
//                               SizedBox(
//                                 width: 160,
//                                 height: 160,
//                                 child: Stack(
//                                   children: [
//                                     ImageForm(
//                                       initialImage: _selectedImage,
//                                       onImageSelected: (image) {
//                                         setState(() {
//                                           _selectedImage = image;
//                                           _imageModified = true;
//                                           print(
//                                               "Nouvelle image Premium sélectionnée: $image");
//                                         });
//                                       },
//                                       label: '',
//                                     ),
//                                     if (_imageModified)
//                                       Positioned(
//                                         right: 8,
//                                         top: 8,
//                                         child: Container(
//                                           padding: const EdgeInsets.all(6),
//                                           decoration: BoxDecoration(
//                                             color: _premiumPrimaryColor,
//                                             shape: BoxShape.circle,
//                                             boxShadow: [
//                                               BoxShadow(
//                                                 color: Colors.black
//                                                     .withOpacity(0.2),
//                                                 blurRadius: 4,
//                                                 offset: const Offset(0, 2),
//                                               ),
//                                             ],
//                                           ),
//                                           child: const Icon(
//                                             Icons.edit,
//                                             color: Colors.white,
//                                             size: 18,
//                                           ),
//                                         ),
//                                       ),
//                                   ],
//                                 ),
//                               ),
//                               const SizedBox(height: 12),
//                               Text(
//                                 'Photo de profil Premium',
//                                 style: TextStyle(
//                                   fontSize: 14,
//                                   color: Colors.grey.shade600,
//                                   fontWeight: FontWeight.w600,
//                                 ),
//                               ),
//                             ],
//                           ),

//                           const SizedBox(width: 32),

//                           // Champs d'information pour tablet Premium
//                           Expanded(
//                             child: Column(
//                               children: [
//                                 // Nom complet avec style tablet Premium
//                                 ModelChampsAvecSuffixe(
//                                   controller: _nomController,
//                                   hint: 'Nom de l\'utilisateur Premium',
//                                   prefixIcon: Icons.person_outline,
//                                   onTap: () {},
//                                 ),

//                                 const SizedBox(height: 20),

//                                 // Ligne téléphone et mot de passe
//                                 Row(
//                                   children: [
//                                     Expanded(
//                                       child: ModelChampsAvecSuffixe(
//                                         controller: _phoneController,
//                                         hint: 'Numéro de téléphone',
//                                         prefixIcon: Icons.phone,
//                                         keyboardType: TextInputType.phone,
//                                         onTap: () {},
//                                         readOnly: _phoneFieldReadOnly,
//                                         enabled: !_phoneFieldReadOnly,
//                                       ),
//                                     ),
//                                     const SizedBox(width: 20),
//                                     Expanded(
//                                       child: ModelChampsAvecSuffixe(
//                                         controller: _passwordController,
//                                         hint:
//                                             'Nouveau mot de passe (optionnel)',
//                                         prefixIcon: Icons.lock_outline,
//                                         onTap: () {},
//                                       ),
//                                     ),
//                                   ],
//                                 ),

//                                 const SizedBox(height: 20),

//                                 // Sélection de ville avec style tablet Premium
//                                 ChampsSelectionAvecRecherche(
//                                   availableOptions: _villes,
//                                   selectedOption: _selectedVille,
//                                   onOptionSelected: (value) {
//                                     setState(() {
//                                       _selectedVille = value;
//                                     });
//                                   },
//                                   hint: 'Sélectionner une ville',
//                                   searchHint: 'Rechercher une ville...',
//                                   dialogTitle: 'Sélectionner une ville',
//                                   prefixIcon: Icons.location_city,
//                                   showSuffixIcon: false,
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),

//                   // Section Affectation Magasin Premium
//                   _buildPremiumMagasinSection(),

//                   // Section Attribution de rôles Premium
//                   _buildPremiumSection(
//                     title: 'Attribution de rôles Premium',
//                     icon: Icons.admin_panel_settings_outlined,
//                     headerColor: _premiumPrimaryColor.withOpacity(0.08),
//                     isExpanded: true,
//                     children: [
//                       // Message d'information spécifique Premium pour tablet
//                       Container(
//                         padding: const EdgeInsets.all(16),
//                         decoration: BoxDecoration(
//                           gradient: LinearGradient(
//                             colors: [
//                               _premiumPrimaryColor.withOpacity(0.05),
//                               _premiumAccentColor.withOpacity(0.03),
//                             ],
//                           ),
//                           borderRadius: BorderRadius.circular(12),
//                           border: Border.all(
//                             color: _premiumPrimaryColor.withOpacity(0.2),
//                             width: 1.5,
//                           ),
//                         ),
//                         child: Row(
//                           children: [
//                             Icon(
//                               Icons.star,
//                               color: _premiumPrimaryColor,
//                               size: 20,
//                             ),
//                             const SizedBox(width: 12),
//                             Expanded(
//                               child: RichText(
//                                 text: TextSpan(
//                                   style: TextStyle(
//                                     fontSize: 13,
//                                     color: _premiumPrimaryColor,
//                                     fontWeight: FontWeight.w500,
//                                     height: 1.4,
//                                   ),
//                                   children: [
//                                     const TextSpan(
//                                       text: 'Les utilisateurs ',
//                                     ),
//                                     TextSpan(
//                                       text: 'Premium',
//                                       style: TextStyle(
//                                         fontWeight: FontWeight.bold,
//                                         color: _premiumPrimaryColor,
//                                       ),
//                                     ),
//                                     const TextSpan(
//                                       text:
//                                           ' bénéficient d\'un accès étendu et de privilèges spéciaux. Sélectionnez les rôles appropriés.',
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),

//                       const SizedBox(height: 20),

//                       // 🎯 SECTIONS DE RÔLES PREMIUM POUR TABLET
//                       ModelSectionRoles(
//                         title: 'Rôles internes Premium',
//                         roles: _donneesRolesCom
//                             .getNomsRolesParCategorie('interne'),
//                         selectedRoles: _selectedRolesInternes,
//                         onRolesChanged: (roles) {
//                           setState(() {
//                             _selectedRolesInternes = roles;
//                           });
//                         },
//                         backgroundColor: Colors.white,
//                       ),

//                       const SizedBox(height: 16),

//                       // ModelSectionRoles(
//                       //   title: 'Rôles externes Premium',
//                       //   roles: _donneesRolesCom
//                       //       .getNomsRolesParCategorie('externe'),
//                       //   selectedRoles: _selectedRolesExternes,
//                       //   onRolesChanged: (roles) {
//                       //     setState(() {
//                       //       _selectedRolesExternes = roles;
//                       //     });
//                       //   },
//                       //   backgroundColor: Colors.white,
//                       // ),

//                       // const SizedBox(height: 16),

//                       // ModelSectionRoles(
//                       //   title: 'Rôles super utilisateurs Premium',
//                       //   roles: _donneesRolesCom
//                       //       .getNomsRolesParCategorie('superuser'),
//                       //   selectedRoles: _selectedRolesSuperUsers,
//                       //   onRolesChanged: (roles) {
//                       //     setState(() {
//                       //       _selectedRolesSuperUsers = roles;
//                       //     });
//                       //   },
//                       //   backgroundColor: Colors.white,
//                       // ),
//                     ],
//                   ),

//                   const SizedBox(height: 40),
//                 ],
//               ),
//             ),
//           ),

//           // Boutons d'action pour tablet Premium
//           Container(
//             padding: const EdgeInsets.all(24),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               border: Border(
//                 top: BorderSide(
//                   color: Colors.grey.shade200,
//                   width: 2,
//                 ),
//               ),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.05),
//                   blurRadius: 10,
//                   spreadRadius: 1,
//                   offset: const Offset(0, -2),
//                 ),
//               ],
//             ),
//             child: Row(
//               children: [
//                 // Bouton annuler pour tablet Premium
//                 Expanded(
//                   child: OutlinedButton.icon(
//                     onPressed: _isModifying ? null : _closePanel,
//                     icon: Icon(
//                       Icons.close,
//                       color: _isModifying
//                           ? Colors.grey.shade400
//                           : Colors.grey.shade600,
//                       size: 20,
//                     ),
//                     label: Text(
//                       'ANNULER',
//                       style: TextStyle(
//                         color: _isModifying
//                             ? Colors.grey.shade400
//                             : Colors.grey.shade600,
//                         fontWeight: FontWeight.bold,
//                         fontSize: 16,
//                       ),
//                     ),
//                     style: OutlinedButton.styleFrom(
//                       padding: const EdgeInsets.symmetric(vertical: 18),
//                       side: BorderSide(
//                         color: _isModifying
//                             ? Colors.grey.shade300
//                             : Colors.grey.shade400,
//                         width: 2,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                     ),
//                   ),
//                 ),

//                 const SizedBox(width: 20),

//                 // Bouton modifier pour tablet Premium
//                 Expanded(
//                   flex: 2,
//                   child: SafeActionButtons.custom(
//                     text: _isModifying
//                         ? 'MODIFICATION...'
//                         : 'MODIFIER UTILISATEUR',
//                     onPressed: _saveModificationsPremium,
//                     color: _isModifying
//                         ? Colors.grey.shade400
//                         : _premiumPrimaryColor,
//                     processingText: 'Modification Premium en cours...',
//                     icon: _isModifying ? Icons.hourglass_empty : Icons.diamond,
//                     height: 54,
//                     borderRadius: 12,
//                     onError: (error) {
//                       _showErrorMessage(
//                           'Erreur lors de la modification Premium: $error');
//                     },
//                     onSuccess: () {
//                       // Les actions de succès sont déjà incluses dans _saveModificationsPremium
//                     },
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
