// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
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

// class ModifierUtilisateurYediePhone extends StatefulWidget {
//   final User utilisateur;
//   final Function(Map<String, dynamic>) onModified;
//   final VoidCallback onClose;

//   const ModifierUtilisateurYediePhone({
//     Key? key,
//     required this.utilisateur,
//     required this.onModified,
//     required this.onClose,
//   }) : super(key: key);

//   @override
//   State<ModifierUtilisateurYediePhone> createState() =>
//       _ModifierUtilisateurYediePhoneState();
// }

// class _ModifierUtilisateurYediePhoneState
//     extends State<ModifierUtilisateurYediePhone>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _slideAnimation;

//   // 🎨 COULEURS YEDIE POUR PHONE
//   static const Color _yediePrimaryColor = Color(0xFF37474F);
//   static const Color _yedieAccentColor = Color(0xFF546E7A);
//   static const Color _yedieLightColor = Color(0xFFF5F5F5);

//   // Contrôleurs des champs
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _phoneController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ DE MODIFICATION YEDIE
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

//   // Rôles sélectionnés pour Yedie
//   List<String> _selectedRolesInternes = [];
//   List<String> _selectedRolesExternes = [];
//   List<String> _selectedRolesSuperUsers = [];

//   // Instances des données spécialisées Yedie
//   DonneesMagasins get _dbMagasins => DonneesMagasins();
//    final DonneesTableau _donneesvilles = DonneesTableau();
//    final DonneesRolesYedie _donneesRolesYedie = DonneesRolesYedie();

//   // 🎯 LISTE D'ENTREPÔTS POUR UTILISATEURS YEDIE PHONE
//   List<Magasin> _magasins = [];
//   bool _isLoading = true;
//   String _loadingMessage = 'Chargement Yedie...';

//   @override
//   void initState() {
//     super.initState();

//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 400), // UX fluide pour Yedie
//     );

//     _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
//         CurvedAnimation(
//             parent: _animationController, curve: Curves.easeOutCubic));

//     _animationController.forward();

//     // 🎯 CHARGER LES ENTREPÔTS POUR UTILISATEURS YEDIE PHONE
//     _chargerEntrepotsYedie().then((_) {
//       _loadUserDataYedie();
//     });
//   }

//   // 🎯 CHARGER ENTREPÔTS YEDIE AVEC UX PHONE
//   Future<void> _chargerEntrepotsYedie() async {
//     setState(() {
//       _isLoading = true;
//       _loadingMessage = 'Chargement Yedie...';
//     });

//     try {
//       await Future.delayed(const Duration(milliseconds: 350)); // UX phone
//       final entrepots = await _dbMagasins.getEntrepotsDeStockageAsync();

//       setState(() {
//         _magasins = entrepots;
//         _isLoading = false;
//         _loadingMessage = '';
//       });

//       print('🏭 ${_magasins.length} entrepôts Yedie chargés pour phone');
//     } catch (e) {
//       print('❌ Erreur chargement entrepôts Yedie: $e');
//       setState(() {
//         _isLoading = false;
//         _loadingMessage = 'Erreur';
//       });

//       if (mounted) {
//         _showErrorMessage('Impossible de charger les entrepôts Yedie');
//       }
//     }
//   }

//   // Charger les données utilisateur Yedie
//   void _loadUserDataYedie() {
//     _nomController.text = widget.utilisateur.nomUtilisateur;
//     _phoneController.text = widget.utilisateur.telephone ?? '';

//     setState(() {
//       _selectedVille = widget.utilisateur.ville;
//       _selectedImage = widget.utilisateur.photoUrl;
//       _initialImage = widget.utilisateur.photoUrl;
//       _selectedRolesInternes = List.from(widget.utilisateur.rolesInternes);
//       _selectedRolesExternes = List.from(widget.utilisateur.rolesExternes);
//       _selectedRolesSuperUsers = List.from(widget.utilisateur.rolesSuperUsers);

//       // Détection entrepôt actuel pour utilisateur Yedie
//       String? userEntrepotId = _detectCurrentEntrepot();

//       if (userEntrepotId != null) {
//         bool entrepotExists = _magasins.any((e) => e.id == userEntrepotId);
//         if (entrepotExists) {
//           _selectedMagasin = userEntrepotId;
//           _ancienMagasinId = userEntrepotId;
//           _affecterMagasin = true;
//           print('🏭 Entrepôt Yedie détecté: $userEntrepotId');
//         }
//       }
//     });
//   }

//   // Détecter l'entrepôt actuel de l'utilisateur Yedie
//   String? _detectCurrentEntrepot() {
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
//         print('❌ Erreur extraction ID entrepôt Yedie: $e');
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

//   // Fermer le bottom sheet avec animation Yedie
//   void _closeBottomSheet() {
//     _animationController.reverse().then((_) {
//       Navigator.of(context).pop();
//     });
//   } // 🎯 MÉTHODE PRINCIPALE MODIFICATION YEDIE PHONE

//   Future<void> _saveModificationsYedie() async {
//     // Validations spécifiques utilisateurs Yedie
//     if (_nomController.text.isEmpty || _selectedVille == null) {
//       _showErrorMessage('Veuillez remplir tous les champs obligatoires Yedie');
//       return;
//     }

//     // Vérification rôles Yedie
//     List<String> allRolesYedie = [
//       ..._selectedRolesInternes,
//       ..._selectedRolesExternes,
//       ..._selectedRolesSuperUsers
//     ];

//     if (allRolesYedie.isEmpty) {
//       _showErrorMessage('Veuillez sélectionner au moins un rôle Yedie');
//       return;
//     }

//     setState(() {
//       _isModifying = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Modification Yedie...';
//     });

//     try {
//       // 🎯 UTILISATION DU SERVICE UNIFIÉ SPÉCIALISÉ YEDIE
//       final result = await _unifiedModificationService.modifyYedieUser(
//         originalUser: widget.utilisateur,
//         name: _nomController.text.trim(),
//         phone: _phoneController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRolesYedie,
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
//         _showSuccessMessage('✅ Utilisateur Yedie modifié !');
//         widget.onModified(result['userData']);

//         // Fermeture avec délai UX Yedie
//         await Future.delayed(const Duration(milliseconds: 1100));
//         _closeBottomSheet();
//       } else {
//         _showErrorMessage('❌ ${result['message']}');
//       }
//     } catch (e) {
//       _showErrorMessage('❌ Erreur Yedie: $e');
//       print('🚨 Erreur modification Yedie: $e');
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

//   // Messages d'erreur stylisés Yedie phone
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

//   // Messages de succès stylisés Yedie phone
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

//   // 🎯 EN-TÊTE YEDIE COMPACT AVEC PROGRESSION PHONE
//   Widget _buildYedieCompactHeader() {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             _yediePrimaryColor,
//             _yedieAccentColor,
//           ],
//         ),
//         borderRadius: const BorderRadius.only(
//           topLeft: Radius.circular(20),
//           topRight: Radius.circular(20),
//         ),
//       ),
//       child: Column(
//         children: [
//           // Poignée du bottom sheet Yedie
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
//                   _isModifying ? Icons.hourglass_empty : Icons.warehouse,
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
//                       _isModifying ? 'MODIFICATION...' : 'MODIFIER YEDIE',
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
//               // Badge Yedie compact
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
//                     Icon(Icons.warehouse, color: Colors.white, size: 12),
//                     const SizedBox(width: 4),
//                     const Text(
//                       'YEDIE',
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

//           // Progression Yedie compacte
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

//   // 🎯 MÉTHODE POUR SECTIONS COMPACTES YEDIE PHONE
//   Widget _buildYedieCompactSection({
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
//               : _yediePrimaryColor.withOpacity(0.15),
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
//                       : _yediePrimaryColor.withOpacity(0.06)),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(
//                   color: isDisabled
//                       ? Colors.grey.shade300
//                       : _yediePrimaryColor.withOpacity(0.15),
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
//                         : _yediePrimaryColor.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     icon,
//                     color:
//                         isDisabled ? Colors.grey.shade500 : _yediePrimaryColor,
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
//   } // 🎯 SECTION ENTREPÔTS YEDIE COMPACTE PHONE

//   Widget _buildYedieCompactEntrepotSection() {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(
//           color: _yediePrimaryColor.withOpacity(0.15),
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
//               color: _yediePrimaryColor.withOpacity(0.06),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(
//                   color: _yediePrimaryColor.withOpacity(0.15),
//                   width: 1,
//                 ),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(6),
//                   decoration: BoxDecoration(
//                     color: _yediePrimaryColor.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     Icons.warehouse_outlined,
//                     color: _yediePrimaryColor,
//                     size: 18,
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 const Expanded(
//                   child: Text(
//                     'ENTREPÔT YEDIE',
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
//                   activeColor: _yediePrimaryColor,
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
//                   // Message Yedie compact
//                   Container(
//                     padding: const EdgeInsets.all(10),
//                     decoration: BoxDecoration(
//                       color: _yediePrimaryColor.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                       border: Border.all(
//                         color: _yediePrimaryColor.withOpacity(0.3),
//                         width: 1,
//                       ),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.info_outline,
//                           color: _yediePrimaryColor,
//                           size: 16,
//                         ),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Entrepôts Yedie spécialisés stockage',
//                             style: TextStyle(
//                               fontSize: 11,
//                               color: _yediePrimaryColor,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                   const SizedBox(height: 12),

//                   // Chargement ou liste Yedie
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
//                                   _yediePrimaryColor),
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
//                               'Aucun entrepôt Yedie disponible',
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
//                     // En-tête liste Yedie
//                     Row(
//                       children: [
//                         Icon(
//                           Icons.warehouse,
//                           color: _yediePrimaryColor,
//                           size: 16,
//                         ),
//                         const SizedBox(width: 6),
//                         Text(
//                           'Entrepôts Yedie (${_magasins.length})',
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
//                             color: _yediePrimaryColor.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Text(
//                             'STOCKAGE',
//                             style: TextStyle(
//                               fontSize: 9,
//                               fontWeight: FontWeight.bold,
//                               color: _yediePrimaryColor,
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

//                         return Container(
//                           margin: const EdgeInsets.only(bottom: 8),
//                           child: ModelMagasinGestionUser(
//                             ville: magasin.ville,
//                             nomMagasin: magasin.nom,
//                             typeMagasin: magasin.type,
//                             isSelected: isSelected,
//                             onTap: () {
//                               setState(() {
//                                 _selectedMagasin =
//                                     isSelected ? null : magasin.id;
//                               });
//                             },
//                           ),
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
//                                 'Sélectionné: ${_magasins.firstWhere((e) => e.id == _selectedMagasin).nom}',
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
//                       color: _yediePrimaryColor.withOpacity(0.1),
//                       blurRadius: 20,
//                       offset: const Offset(0, -5),
//                     ),
//                   ],
//                 ),
//                 child: Column(
//                   children: [
//                     // 🎯 EN-TÊTE YEDIE COMPACT
//                     _buildYedieCompactHeader(),

//                     // Contenu scrollable
//                     Expanded(
//                       child: SingleChildScrollView(
//                         controller: scrollController,
//                         padding: const EdgeInsets.all(16),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             // Section Informations personnelles Yedie
//                             _buildYedieCompactSection(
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
//                                               color: _yediePrimaryColor,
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

//                                 const SizedBox(height: 16),

//                                 // Champs empilés verticalement pour phone
//                                 ModelChampsAvecSuffixe(
//                                   controller: _nomController,
//                                   hint: 'Nom utilisateur Yedie',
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

//                             // Section Entrepôt Yedie
//                             _buildYedieCompactEntrepotSection(),

//                             // Section Rôles Yedie
//                             _buildYedieCompactSection(
//                               title: 'Rôles Yedie',
//                               icon: Icons.admin_panel_settings_outlined,
//                               headerColor: _yediePrimaryColor.withOpacity(0.08),
//                               children: [
//                                 Container(
//                                   padding: const EdgeInsets.all(8),
//                                   decoration: BoxDecoration(
//                                     color: _yediePrimaryColor.withOpacity(0.05),
//                                     borderRadius: BorderRadius.circular(8),
//                                     border: Border.all(
//                                       color:
//                                           _yediePrimaryColor.withOpacity(0.2),
//                                     ),
//                                   ),
//                                   child: Row(
//                                     children: [
//                                       Icon(
//                                         Icons.info_outline,
//                                         color: _yediePrimaryColor,
//                                         size: 16,
//                                       ),
//                                       const SizedBox(width: 8),
//                                       Expanded(
//                                         child: Text(
//                                           'Spécialisé gestion entrepôts',
//                                           style: TextStyle(
//                                             fontSize: 11,
//                                             color: _yediePrimaryColor,
//                                             fontWeight: FontWeight.w600,
//                                           ),
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                                 const SizedBox(height: 12),
//                                 ModelSectionRoles(
//                                   title: 'Rôles internes Yedie',
//                                   roles: _donneesRolesYedie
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

//                     // Boutons d'action Yedie compacts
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

//                           // Bouton modifier Yedie
//                           Expanded(
//                             flex: 2,
//                             child: SafeActionButtons.custom(
//                               text: _isModifying
//                                   ? 'MODIFICATION...'
//                                   : 'MODIFIER YEDIE',
//                               onPressed: _saveModificationsYedie,
//                               color: _isModifying
//                                   ? Colors.grey.shade400
//                                   : _yediePrimaryColor,
//                               processingText: 'Modification...',
//                               icon: _isModifying
//                                   ? Icons.hourglass_empty
//                                   : Icons.warehouse,
//                               height: 44,
//                               borderRadius: 8,
//                               onError: (error) {
//                                 _showErrorMessage('Erreur Yedie: $error');
//                               },
//                               onSuccess: () {
//                                 // Géré dans _saveModificationsYedie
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
