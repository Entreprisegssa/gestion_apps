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

// class ModifierUtilisateurYedie extends StatefulWidget {
//   final User utilisateur;
//   final Function(Map<String, dynamic>) onModified;
//   final VoidCallback onClose;

//   const ModifierUtilisateurYedie({
//     Key? key,
//     required this.utilisateur,
//     required this.onModified,
//     required this.onClose,
//   }) : super(key: key);

//   @override
//   State<ModifierUtilisateurYedie> createState() =>
//       _ModifierUtilisateurYedieState();
// }

// class _ModifierUtilisateurYedieState extends State<ModifierUtilisateurYedie>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _animation;

//   // 🎨 COULEUR PRINCIPALE YEDIE
//   static const Color _yediePrimaryColor = Color(0xFF37474F);

//   // Contrôleurs des champs
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _phoneController = TextEditingController();
//   final TextEditingController _passwordController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ DE MODIFICATION
//   final UnifiedUserModificationService _unifiedModificationService =
//       UnifiedUserModificationService();

//   // États du formulaire
//   bool _phoneFieldReadOnly = true;
//   String? _selectedVille;
//   String? _selectedImage;
//   String? _initialImage;
//   bool _imageModified = false;
//   bool _affecterMagasin = false;
//   String? _selectedMagasin;
//   String? _ancienMagasinId;

//   // Variables de progression
//   bool _isModifying = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;

//   // Rôles sélectionnés
//   List<String> _selectedRolesInternes = [];
//   List<String> _selectedRolesExternes = [];
//   List<String> _selectedRolesSuperUsers = [];

//   // Instances des données
//    final DonneeUsers _dbUsers = DonneeUsers();
//    final DonneesMagasins _dbMagasins = DonneesMagasins();
//    final DonneesTableau _donneesvilles = DonneesTableau();

//   // 🎯 AJOUT DE L'INSTANCE SPÉCIFIQUE YEDIE
//   final DonneesRolesYedie _donneesRolesYedie = DonneesRolesYedie();

//   // 🎯 LISTE SPÉCIFIQUE POUR UTILISATEURS YEDIE (ENTREPÔTS)
//   List<Magasin> _magasins = [];
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();

//     _animationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 300),
//     );

//     _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
//         CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

//     _animationController.forward();

//     // 🎯 CHARGER LES ENTREPÔTS POUR UTILISATEURS YEDIE
//     _chargerEntrepots().then((_) {
//       _loadUserData();
//     });
//   }

//   // 🎯 CHARGER SEULEMENT LES ENTREPÔTS POUR UTILISATEURS YEDIE
//   Future<void> _chargerEntrepots() async {
//     setState(() {
//       _isLoading = true;
//     });

//     try {
//       // Utiliser la méthode spécifique aux entrepôts
//       final entrepots = await _dbMagasins.getEntrepotsDeStockageAsync();
//       setState(() {
//         _magasins = entrepots;
//         _isLoading = false;
//       });
//       print('${_magasins.length} entrepôts chargés pour utilisateur Yedie');
//     } catch (e) {
//       print('Erreur lors du chargement des entrepôts: $e');
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }

//   // Charger les données de l'utilisateur
//   void _loadUserData() {
//     _nomController.text = widget.utilisateur.nomUtilisateur;
//     _phoneController.text = widget.utilisateur.telephone ?? '';

//     setState(() {
//       _selectedVille = widget.utilisateur.ville;
//       _selectedImage = widget.utilisateur.photoUrl;
//       _initialImage = widget.utilisateur.photoUrl;
//       _selectedRolesInternes = List.from(widget.utilisateur.rolesInternes);
//       _selectedRolesExternes = List.from(widget.utilisateur.rolesExternes);
//       _selectedRolesSuperUsers = List.from(widget.utilisateur.rolesSuperUsers);

//       // Récupérer le magasin actuel de l'utilisateur
//       String? userMagasinId;

//       if (widget.utilisateur.magasinId != null) {
//         userMagasinId = widget.utilisateur.magasinId;
//       } else if (widget.utilisateur.magasin != null &&
//           widget.utilisateur.magasin.isNotEmpty) {
//         try {
//           if (widget.utilisateur.magasin.first is String) {
//             userMagasinId = widget.utilisateur.magasin.first as String?;
//           } else if (widget.utilisateur.magasin.first is Map ||
//               widget.utilisateur.magasin.first is Object) {
//             userMagasinId = widget.utilisateur.magasin.first.id;
//           }
//         } catch (e) {
//           print('Erreur lors de l\'extraction de l\'ID du magasin: $e');
//         }
//       }

//       if (userMagasinId != null) {
//         bool magasinExists = _magasins.any((m) => m.id == userMagasinId);
//         if (magasinExists) {
//           _selectedMagasin = userMagasinId;
//           _ancienMagasinId = userMagasinId;
//           _affecterMagasin = true;
//         }
//       }
//     });
//   }

//   @override
//   void dispose() {
//     _animationController.dispose();
//     _nomController.dispose();
//     _phoneController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }

//   // Fermer le panneau avec animation
//   void _closePanel() {
//     _animationController.reverse().then((_) {
//       widget.onClose();
//     });
//   }

//   // 🎯 MÉTHODE PRINCIPALE - MODIFICATION AVEC SERVICE UNIFIÉ
//   Future<void> _saveModifications() async {
//     // Validations des champs
//     if (_nomController.text.isEmpty || _selectedVille == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Veuillez remplir tous les champs obligatoires'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     // Vérifier qu'au moins un rôle est sélectionné
//     List<String> allRoles = [
//       ..._selectedRolesInternes,
//       ..._selectedRolesExternes,
//       ..._selectedRolesSuperUsers
//     ];

//     if (allRoles.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text('Veuillez sélectionner au moins un rôle'),
//           backgroundColor: Colors.red,
//         ),
//       );
//       return;
//     }

//     setState(() {
//       _isModifying = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Initialisation de la modification...';
//     });

//     try {
//       // 🎯 UTILISATION DU SERVICE UNIFIÉ POUR UTILISATEUR YEDIE
//       final result = await _unifiedModificationService.modifyYedieUser(
//         originalUser: widget.utilisateur,
//         name: _nomController.text.trim(),
//         phone: _phoneController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRoles,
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
//         _showSuccessMessage('Utilisateur Yedie modifié avec succès ! ✅');
//         widget.onModified(result['userData']);
//         _closePanel();
//       } else {
//         _showErrorMessage(result['message']);
//       }
//     } catch (e) {
//       _showErrorMessage('Erreur inattendue: $e');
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

//   // Afficher un message d'erreur stylisé
//   void _showErrorMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               const Icon(Icons.error_outline, color: Colors.white),
//               const SizedBox(width: 8),
//               Expanded(child: Text(message)),
//             ],
//           ),
//           backgroundColor: Colors.red.shade600,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           duration: const Duration(seconds: 4),
//         ),
//       );
//     }
//   }

//   // Afficher un message de succès stylisé
//   void _showSuccessMessage(String message) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Row(
//             children: [
//               const Icon(Icons.check_circle_outline, color: Colors.white),
//               const SizedBox(width: 8),
//               Expanded(child: Text(message)),
//             ],
//           ),
//           backgroundColor: Colors.green.shade600,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           duration: const Duration(seconds: 3),
//         ),
//       );
//     }
//   } // 🎯 EN-TÊTE AVEC PROGRESSION POUR MODIFICATION YEDIE

//   Widget _buildHeaderWithProgress() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: [
//             _yediePrimaryColor,
//             _yediePrimaryColor.withOpacity(0.8),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: _yediePrimaryColor.withOpacity(0.3),
//             blurRadius: 12,
//             offset: const Offset(0, 6),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Icon(
//                   _isModifying ? Icons.hourglass_empty : Icons.warehouse,
//                   color: Colors.white,
//                   size: 28,
//                 ),
//               ),
//               const SizedBox(width: 16),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       _isModifying
//                           ? 'MODIFICATION EN COURS...'
//                           : 'MODIFIER UTILISATEUR',
//                       style: const TextStyle(
//                         fontSize: 20,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       _isModifying
//                           ? _progressMessage
//                           : 'Utilisateur: ${widget.utilisateur.nomUtilisateur}',
//                       style: TextStyle(
//                         fontSize: 14,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Yedie
//               Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(20),
//                   border: Border.all(color: Colors.white.withOpacity(0.3)),
//                 ),
//                 child: const Text(
//                   'YEDIE',
//                   style: TextStyle(
//                     fontSize: 12,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.white,
//                     letterSpacing: 1,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           if (_isModifying) ...[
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

//   // 🎯 MÉTHODE POUR CONSTRUIRE UNE SECTION STYLÉE YEDIE
//   Widget _buildSection({
//     required String title,
//     required IconData icon,
//     required List<Widget> children,
//     Widget? trailing,
//     Color? headerColor,
//     bool isDisabled = false,
//   }) {
//     return Container(
//       decoration: BoxDecoration(
//         color: isDisabled ? Colors.grey.shade100 : Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(
//             color: isDisabled ? Colors.grey.shade300 : Colors.grey.shade200),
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
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: headerColor ??
//                   (isDisabled ? Colors.grey.shade200 : Colors.grey.shade50),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(
//                     color: isDisabled
//                         ? Colors.grey.shade300
//                         : Colors.grey.shade200),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(8),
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
//                     size: 20,
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Text(
//                     title,
//                     style: TextStyle(
//                       fontSize: 16,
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
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: children,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // 🎯 SECTION ENTREPÔT AVEC STYLE AMÉLIORÉ POUR YEDIE
//   Widget _buildEntrepotAssignmentSection() {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: Colors.grey.shade200),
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
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             decoration: BoxDecoration(
//               color: Colors.grey.shade50,
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//               border: Border(
//                 bottom: BorderSide(color: Colors.grey.shade200),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(8),
//                   decoration: BoxDecoration(
//                     color: _yediePrimaryColor.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     Icons.warehouse_outlined,
//                     color: _yediePrimaryColor,
//                     size: 20,
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 const Expanded(
//                   child: Text(
//                     'AFFECTATION À UN ENTREPÔT',
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.black87,
//                     ),
//                   ),
//                 ),
//                 Switch(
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
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Message d'information pour utilisateurs Yedie
//                   Container(
//                     padding: const EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       color: _yediePrimaryColor.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                       border: Border.all(
//                           color: _yediePrimaryColor.withOpacity(0.3)),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.info_outline,
//                           color: _yediePrimaryColor,
//                           size: 20,
//                         ),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             'Sélectionnez un entrepôt pour cet utilisateur Yedie.',
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: _yediePrimaryColor,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),

//                   const SizedBox(height: 16),

//                   if (_magasins.isEmpty) ...[
//                     Container(
//                       padding: const EdgeInsets.all(20),
//                       decoration: BoxDecoration(
//                         color: Colors.grey.shade50,
//                         borderRadius: BorderRadius.circular(8),
//                         border: Border.all(color: Colors.grey.shade200),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.info_outline,
//                             color: Colors.grey.shade600,
//                             size: 24,
//                           ),
//                           const SizedBox(width: 12),
//                           Expanded(
//                             child: Text(
//                               'Aucun entrepôt disponible.',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 color: Colors.grey.shade700,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ] else ...[
//                     Text(
//                       'Entrepôts disponibles :',
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.grey.shade700,
//                       ),
//                     ),
//                     const SizedBox(height: 12),
//                     GridView.builder(
//                       shrinkWrap: true,
//                       physics: const NeverScrollableScrollPhysics(),
//                       gridDelegate:
//                           const SliverGridDelegateWithFixedCrossAxisCount(
//                         crossAxisCount: 3,
//                         childAspectRatio: 1.5,
//                         crossAxisSpacing: 10,
//                         mainAxisSpacing: 10,
//                       ),
//                       itemCount: _magasins.length,
//                       itemBuilder: (context, index) {
//                         final entrepot = _magasins[index];
//                         final isSelected = _selectedMagasin == entrepot.id;

//                         return ModelMagasinGestionUser(
//                           ville: entrepot.ville,
//                           nomMagasin: entrepot.nom,
//                           typeMagasin: entrepot.type, // Paramètre requis
//                           isSelected: isSelected,
//                           onTap: () {
//                             setState(() {
//                               _selectedMagasin =
//                                   isSelected ? null : entrepot.id;
//                             });
//                           },
//                         );
//                       },
//                     ),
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
//       animation: _animation,
//       builder: (context, child) {
//         return Stack(
//           children: [
//             // Panneau principal avec animation
//             Positioned(
//               top: 0,
//               bottom: 0,
//               right: 0,
//               width: MediaQuery.of(context).size.width * 0.6,
//               child: Transform.translate(
//                 offset: Offset(
//                     MediaQuery.of(context).size.width * 0.5 * _animation.value,
//                     0),
//                 child: Material(
//                   elevation: 16,
//                   child: Container(
//                     color: Colors.white,
//                     child: child,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//       child: Container(
//         decoration: BoxDecoration(
         
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // 🎯 EN-TÊTE AVEC PROGRESSION YEDIE
//             Padding(
//               padding: const EdgeInsets.all(24),
//               child: _buildHeaderWithProgress(),
//             ),

//             // Contenu du formulaire
//             Expanded(
//               child: SingleChildScrollView(
//                 padding: const EdgeInsets.symmetric(horizontal: 24),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const SizedBox(height: 8),

//                     // Section Informations personnelles
//                     _buildSection(
//                       title: 'Informations personnelles',
//                       icon: Icons.person_outline,
//                       children: [
//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             // Photo de profil
//                             Column(
//                               children: [
//                                 SizedBox(
//                                   width: 140,
//                                   height: 140,
//                                   child: Stack(
//                                     children: [
//                                       ImageForm(
//                                         initialImage: _selectedImage,
//                                         onImageSelected: (image) {
//                                           setState(() {
//                                             _selectedImage = image;
//                                             _imageModified = true;
//                                             print(
//                                                 "Nouvelle image sélectionnée: $image");
//                                           });
//                                         },
//                                         label: '',
//                                       ),
//                                       if (_imageModified)
//                                         Positioned(
//                                           right: 0,
//                                           top: 0,
//                                           child: Container(
//                                             padding: const EdgeInsets.all(4),
//                                             decoration: BoxDecoration(
//                                               color: _yediePrimaryColor,
//                                               shape: BoxShape.circle,
//                                             ),
//                                             child: const Icon(
//                                               Icons.edit,
//                                               color: Colors.white,
//                                               size: 16,
//                                             ),
//                                           ),
//                                         ),
//                                     ],
//                                   ),
//                                 ),
//                                 const SizedBox(height: 8),
//                                 Text(
//                                   'Photo de profil',
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     color: Colors.grey.shade600,
//                                     fontWeight: FontWeight.w500,
//                                   ),
//                                 ),
//                               ],
//                             ),

//                             const SizedBox(width: 24),

//                             // Champs d'information
//                             Expanded(
//                               child: Column(
//                                 children: [
//                                   // Nom complet
//                                   ModelChampsAvecSuffixe(
//                                     controller: _nomController,
//                                     hint: 'Nom de l\'utilisateur',
//                                     prefixIcon: Icons.person_outline,
//                                     onTap: () {},
//                                   ),

//                                   const SizedBox(height: 16),

//                                   // Ligne téléphone et mot de passe
//                                   Row(
//                                     children: [
//                                       Expanded(
//                                         child: ModelChampsAvecSuffixe(
//                                           controller: _phoneController,
//                                           hint: 'Téléphone',
//                                           prefixIcon: Icons.phone,
//                                           keyboardType: TextInputType.phone,
//                                           onTap: () {},
//                                           readOnly: _phoneFieldReadOnly,
//                                           enabled: !_phoneFieldReadOnly,
//                                         ),
//                                       ),
//                                       const SizedBox(width: 16),
//                                       Expanded(
//                                         child: ModelChampsAvecSuffixe(
//                                           controller: _passwordController,
//                                           hint: 'Nouveau mot de passe',
//                                           prefixIcon: Icons.lock_outline,
//                                           onTap: () {},
//                                         ),
//                                       ),
//                                     ],
//                                   ),

//                                   const SizedBox(height: 16),

//                                   // Sélection de ville
//                                   ChampsSelectionAvecRecherche(
//                                     availableOptions: _villes,
//                                     selectedOption: _selectedVille,
//                                     onOptionSelected: (value) {
//                                       setState(() {
//                                         _selectedVille = value;
//                                       });
//                                     },
//                                     hint: 'Sélectionner une ville',
//                                     searchHint: 'Rechercher une ville...',
//                                     dialogTitle: 'Sélectionner une ville',
//                                     prefixIcon: Icons.location_city,
//                                     showSuffixIcon: false,
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),

//                     const SizedBox(height: 24),

//                     // Section Affectation Entrepôt
//                     _buildEntrepotAssignmentSection(),

//                     const SizedBox(height: 24),

//                     // Section Attribution de rôles
//                     _buildSection(
//                       title: 'Attribution de rôles',
//                       icon: Icons.admin_panel_settings_outlined,
//                       headerColor: _yediePrimaryColor.withOpacity(0.1),
//                       children: [
//                         // Message d'information spécifique Yedie
//                         Container(
//                           padding: const EdgeInsets.all(12),
//                           decoration: BoxDecoration(
//                             color: _yediePrimaryColor.withOpacity(0.05),
//                             borderRadius: BorderRadius.circular(8),
//                             border: Border.all(
//                                 color: _yediePrimaryColor.withOpacity(0.2)),
//                           ),
//                           child: Row(
//                             children: [
//                               Icon(
//                                 Icons.info_outline,
//                                 color: _yediePrimaryColor,
//                                 size: 16,
//                               ),
//                               const SizedBox(width: 8),
//                               Expanded(
//                                 child: Text(
//                                   'Les utilisateurs Yedie sont spécialisés dans la gestion des entrepôts.',
//                                   style: TextStyle(
//                                     fontSize: 11,
//                                     color: _yediePrimaryColor,
//                                     fontWeight: FontWeight.w500,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),

//                         const SizedBox(height: 16),

//                         // 🎯 SECTIONS DE RÔLES CORRIGÉES POUR YEDIE
//                         ModelSectionRoles(
//                           title: 'User interne',
//                           roles: _donneesRolesYedie.getNomsRolesParCategorie(
//                               'interne'), // ✅ CORRECTION
//                           selectedRoles: _selectedRolesInternes,
//                           onRolesChanged: (roles) {
//                             setState(() {
//                               _selectedRolesInternes = roles;
//                             });
//                           },
//                           backgroundColor: Colors.white,
//                         ),

//                         const SizedBox(height: 16),
//                       ],
//                     ),
//                     const SizedBox(height: 32),
//                   ],
//                 ),
//               ),
//             ),

//             // Boutons d'action
//             Container(
//               padding: const EdgeInsets.all(24),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.05),
//                     blurRadius: 10,
//                     spreadRadius: 1,
//                     offset: const Offset(0, -2),
//                   ),
//                 ],
//               ),
//               child: Row(
//                 children: [
//                   Expanded(
//                     child: OutlinedButton(
//                       onPressed: _isModifying ? null : _closePanel,
//                       style: OutlinedButton.styleFrom(
//                         padding: const EdgeInsets.symmetric(vertical: 16),
//                         side: BorderSide(
//                           color: _isModifying
//                               ? Colors.grey.shade300
//                               : Colors.grey.shade400,
//                         ),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                       ),
//                       child: Text(
//                         'ANNULER',
//                         style: TextStyle(
//                           color: _isModifying
//                               ? Colors.grey.shade400
//                               : Colors.grey.shade600,
//                           fontWeight: FontWeight.bold,
//                           fontSize: 16,
//                         ),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 16),
//                   Expanded(
//                     child: SafeActionButtons.custom(
//                       text: _isModifying ? 'MODIFICATION...' : 'MODIFIER',
//                       onPressed: _saveModifications,
//                       color: _isModifying
//                           ? Colors.grey.shade400
//                           : _yediePrimaryColor,
//                       processingText: 'Modification en cours...',
//                       icon: _isModifying ? Icons.hourglass_empty : Icons.save,
//                       height: 48,
//                       borderRadius: 8,
//                       onError: (error) {
//                         _showErrorMessage(
//                             'Erreur lors de la modification: $error');
//                       },
//                       onSuccess: () {
//                         // Les actions de succès sont déjà incluses dans _saveModifications
//                       },
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // Note: Le widget ModelMagasinGestionUser est importé depuis MODELS/model_magasin_gestion_user.dart
// // et utilise le même design que le formulaire de création avec les types d'entrepôts colorés
