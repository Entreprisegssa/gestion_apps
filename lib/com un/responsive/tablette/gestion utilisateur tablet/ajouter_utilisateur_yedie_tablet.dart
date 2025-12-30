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

// class AjouterUtilisateurYedieTablet extends StatefulWidget {
//   final Function(Map<String, dynamic>)? onUserAdded;

//   const AjouterUtilisateurYedieTablet({
//     super.key,
//     this.onUserAdded,
//   });

//   @override
//   State<AjouterUtilisateurYedieTablet> createState() =>
//       _AjouterUtilisateurYedieTabletState();
// }

// class _AjouterUtilisateurYedieTabletState
//     extends State<AjouterUtilisateurYedieTablet> {
//   // ===== CONTRÔLEURS ET SERVICES =====

//   // ===== CONTRÔLEURS ET SERVICES =====
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _telephoneController = TextEditingController();
//   final TextEditingController _motDePasseController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ RÉUTILISÉ DU DESKTOP
//   final UnifiedUserCreationService _unifiedService =
//       UnifiedUserCreationService();

//   final LimitsService _limitsService = LimitsService();

//   // Instances des bases de données
//   final DonneesRolesYedie _donneesRoles = DonneesRolesYedie();
//   final DonneesTableau _donneesvilles = DonneesTableau();
//   final DonneesMagasins _dbMagasins = DonneesMagasins();

//   // ===== ÉTATS DU FORMULAIRE AVEC TYPES EXPLICITES =====
//   String? _selectedVille;
//   String? _selectedImage;
//   bool _affecterEntrepot = false;
//   String? _selectedEntrepot;
//   List<Magasin> _entrepotsExport = <Magasin>[]; // 🎯 TYPÉ EXPLICITEMENT

//   // 🎯 ÉTATS POUR LA PROGRESSION TABLET
//   bool _isCreating = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;

//   // 🎯 ÉTATS DES RÔLES SÉLECTIONNÉS YÉDIÉ - TYPÉS EXPLICITEMENT
//   List<String> _rolesInternesSelectionnes = <String>[];
//   List<String> _rolesExternesSelectionnes = <String>[];

//   // 🎯 CONFIGURATION YÉDIÉ
//   UserTypeConfig get _yedieConfig => UserTypeConfig.configs[UserType.yedie]!;

//   @override
//   void initState() {
//     super.initState();

//     // 🎯 INITIALISATION EXPLICITE DES LISTES
//     _entrepotsExport = <Magasin>[];
//     _rolesInternesSelectionnes = <String>[];
//     _rolesExternesSelectionnes = <String>[];

//     _chargerEntrepotsExport();
//   }

//   @override
//   void dispose() {
//     _nomController.dispose();
//     _telephoneController.dispose();
//     _motDePasseController.dispose();
//     super.dispose();
//   }

//   // ===== MÉTHODES UTILITAIRES =====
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
//       print('Erreur lors du chargement des entrepôts d\'export: $e');
//       if (mounted) {
//         setState(() {
//           _entrepotsExport = <Magasin>[];
//         });
//         _showErrorMessage('Erreur lors du chargement des entrepôts');
//       }
//     }
//   }

// // 4. 🎯 VALIDATION SÉCURISÉE
//   bool _validateForm() {
//     if (_nomController.text.trim().isEmpty) {
//       _showErrorMessage('Le nom d\'utilisateur est requis');
//       return false;
//     }

//     if (_telephoneController.text.trim().isEmpty) {
//       _showErrorMessage('Le numéro de téléphone est requis');
//       return false;
//     }

//     if (_motDePasseController.text.trim().isEmpty) {
//       _showErrorMessage('Le mot de passe est requis');
//       return false;
//     }

//     if (_selectedVille == null || _selectedVille!.isEmpty) {
//       _showErrorMessage('La ville est requise');
//       return false;
//     }

//     // 🎯 VÉRIFICATION SÉCURISÉE DES RÔLES
//     final List<String> rolesInternes = _rolesInternesSelectionnes ?? <String>[];
//     final List<String> rolesExternes = _rolesExternesSelectionnes ?? <String>[];

//     if (rolesInternes.isEmpty && rolesExternes.isEmpty) {
//       _showErrorMessage('Au moins un rôle doit être sélectionné');
//       return false;
//     }

//     if (_affecterEntrepot &&
//         (_selectedEntrepot == null || _selectedEntrepot!.isEmpty)) {
//       _showErrorMessage(
//           'Veuillez sélectionner un entrepôt ou désactiver l\'affectation');
//       return false;
//     }

//     // 🎯 VALIDATIONS ADDITIONNELLES
//     if (_motDePasseController.text.trim().length < 6) {
//       _showErrorMessage('Le mot de passe doit contenir au moins 6 caractères');
//       return false;
//     }

//     final phonePattern = RegExp(r'^\d{8,15}$');
//     if (!phonePattern
//         .hasMatch(_telephoneController.text.trim().replaceAll(' ', ''))) {
//       _showErrorMessage('Veuillez entrer un numéro de téléphone valide');
//       return false;
//     }

//     return true;
//   }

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
//           backgroundColor: AppColors.vert,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           duration: const Duration(seconds: 3),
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
//       _affecterEntrepot = false;
//       _selectedEntrepot = null;
//       // 🎯 RÉINITIALISATION TYPÉE
//       _rolesInternesSelectionnes = <String>[];
//       _rolesExternesSelectionnes = <String>[];
//     });
//   }

//   // 🎯 DONNÉES SPÉCIFIQUES YÉDIÉ TABLET
//   Map<String, dynamic> _getYedieSpecificData() {
//     return {
//       'typeYedie': true,
//       'accesEntrepot': true,
//       'gestionExport': true,
//       'privilegesSpeciaux': <String>[
//         'acces_entrepot_export',
//         'gestion_stock_yedie',
//         'export_international'
//       ],
//       'entrepotAffecte': _selectedEntrepot,
//       'niveauAcces': 'yedie_premium',
//       'createdFrom': 'tablet',
//       'formationRequise': true,
//       'estInterne': _affecterEntrepot,
//       'isAffectedToMagasin': _affecterEntrepot,
//     };
//   } // ===== MÉTHODE PRINCIPALE CRÉATION YÉDIÉ TABLET =====

//   Future<void> _sauvegarderUtilisateur() async {
//     bool canCreate = await _limitsService.canCreateUser(context);
//     if (!canCreate) {
//       // La fonction canCreateProduct affichera automatiquement une alerte animée
//       return;
//     }

//     if (!_validateForm()) return;

//     setState(() {
//       _isCreating = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Initialisation Yédié Tablet...';
//     });

//     try {
      
//       // 🎯 CONVERSION SÉCURISÉE DES LISTES DE RÔLES
//       final List<String> allRoles = <String>[
//         ...(_rolesInternesSelectionnes ?? <String>[]),
//         ...(_rolesExternesSelectionnes ?? <String>[])
//       ];

//       // 🎯 UTILISATION SERVICE UNIFIÉ POUR TABLET
//       final result = await _unifiedService.createUserOneClick(
//         name: _nomController.text.trim(),
//         phone: _telephoneController.text.trim(),
//         password: _motDePasseController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRoles,
//         userType: UserType.yedie,
//         magasinId: _affecterEntrepot ? _selectedEntrepot : null,
//         selectedImage: _selectedImage,
//         context: context,
//         additionalData: _getYedieSpecificData(),
//         onProgress: (message, progress) {
//           if (mounted) {
//             setState(() {
//               _progressMessage = message;
//               _progressValue = progress;
//             });
//           }
//         },
//       );

//       if (result['success'] == true) {
//         _showSuccessMessage('Utilisateur Yédié créé avec succès !');

//         // 🎯 CALLBACK AVEC DONNÉES FORMATÉES CORRECTEMENT
//         if (widget.onUserAdded != null) {
//           final Map<String, dynamic> formattedUserData = {
//             'id': result['userData']?['id'] ?? '',
//             'nomUtilisateur': result['userData']?['nomUtilisateur'] ??
//                 _nomController.text.trim(),
//             'phone': result['userData']?['phone'] ??
//                 _telephoneController.text.trim(),
//             'ville': result['userData']?['ville'] ?? _selectedVille,
//             'password': result['userData']?['password'] ??
//                 _motDePasseController.text.trim(),
//             'photoUrl': result['userData']?['photoUrl'] ?? _selectedImage ?? '',
//             'isAffectedToMagasin': _affecterEntrepot,
//             'selectedMagasin': _affecterEntrepot ? _selectedEntrepot : null,
//             'roles': allRoles, // 🎯 LISTE TYPÉE
//             'estInterne': _affecterEntrepot,
//             'estEnLigne': false,
//             'userType': 'yedie',
//             'createdFrom': 'tablet',
//           };

//           widget.onUserAdded!(formattedUserData);
//         }

//         _resetForm();
//         Navigator.of(context).pop();
//       } else {
//         _showErrorMessage(result['message'] ?? 'Erreur lors de la création');
//       }
//     } catch (e) {
//       print('Erreur dans _sauvegarderUtilisateur: $e');
//       _showErrorMessage('Erreur inattendue: ${e.toString()}');
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isCreating = false;
//           _progressValue = 0.0;
//           _progressMessage = '';
//         });
//       }
//     }
//   }

//   // ===== EN-TÊTE TABLET YÉDIÉ COMPACT =====
//   Widget _buildCompactHeaderYedie() {
//     return Container(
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
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.vert.withOpacity(0.3),
//             blurRadius: 8,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Icon(
//                   _isCreating
//                       ? Icons.hourglass_empty
//                       : Icons.local_shipping_outlined,
//                   color: Colors.white,
//                   size: 24,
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
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       _isCreating
//                           ? _progressMessage
//                           : 'Accès Entrepôts Export - Version Tablet',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Yédié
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
//                 Text(
//                   '${(_progressValue * 100).toInt()}%',
//                   style: TextStyle(
//                     fontSize: 10,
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

//   // ===== SECTION GÉNÉRIQUE TABLET (identique à Com) =====
//   Widget _buildTabletSection({
//     required String title,
//     required IconData icon,
//     required List<Widget> children,
//     Widget? trailing,
//     Color? headerColor,
//   }) {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(color: Colors.grey.shade200),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.03),
//             blurRadius: 6,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
//             decoration: BoxDecoration(
//               color: headerColor ?? Colors.grey.shade50,
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(10),
//                 topRight: Radius.circular(10),
//               ),
//               border: Border(
//                 bottom: BorderSide(color: Colors.grey.shade200),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(6),
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(6),
//                   ),
//                   child: Icon(icon, color: AppColors.vert, size: 18),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text(
//                     title,
//                     style: const TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.black87,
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
//   }

//   // ===== SECTION INFORMATIONS PERSONNELLES YÉDIÉ =====
//   Widget _buildInformationsPersonnellesYedie() {
//     final List<String> _villes = _donneesvilles.ville;

//     return _buildTabletSection(
//       title: 'INFORMATIONS PERSONNELLES',
//       icon: Icons.person_outline,
//       children: [
//         // Photo de profil centrée
//         Center(
//           child: ImageForm(
//             width: 140,
//             height: 140,
//             initialImage: _selectedImage,
//             onImageSelected: (image) {
//               setState(() {
//                 _selectedImage = image;
//               });
//             },
//             label: '',
//           ),
//         ),

//         const SizedBox(height: 16),

//         // Nom complet
//         ModelChampsAvecSuffixe(
//           controller: _nomController,
//           hint: 'Nom et prénom (Ex: Jean Kouassi)',
//           prefixIcon: Icons.person_outline,
//           onTap: () {},
//         ),

//         const SizedBox(height: 12),

//         // Téléphone et Mot de passe (ligne horizontale)
//         Row(
//           children: [
//             Expanded(
//               child: ModelChampsAvecSuffixe(
//                 controller: _telephoneController,
//                 hint: '07 79 37 29 68',
//                 prefixIcon: Icons.phone,
//                 keyboardType: TextInputType.phone,
//                 onTap: () {},
//               ),
//             ),
//             const SizedBox(width: 12),
//             Expanded(
//               child: ModelChampsAvecSuffixe(
//                 controller: _motDePasseController,
//                 hint: 'Mot de passe',
//                 prefixIcon: Icons.lock_outline,
//                 onTap: () {},
//               ),
//             ),
//           ],
//         ),

//         const SizedBox(height: 12),

//         // Sélection de ville
//         ChampsSelectionAvecRecherche(
//           availableOptions: _villes,
//           selectedOption: _selectedVille,
//           onOptionSelected: (value) {
//             setState(() {
//               _selectedVille = value;
//             });
//           },
//           hint: 'Sélectionner une ville',
//           searchHint: 'Rechercher une ville...',
//           dialogTitle: 'Sélectionner une ville',
//           prefixIcon: Icons.location_city,
//           showSuffixIcon: false,
//         ),
//       ],
//     );
//   } // ===== SECTION AFFECTATION ENTREPÔT YÉDIÉ =====

//   // 9. 🎯 SECTION ENTREPÔT SÉCURISÉE
//   Widget _buildEntrepotSectionYedie() {
//     return _buildTabletSection(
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
//           });
//         },
//         activeColor: AppColors.vert,
//       ),
//       children: [
//         if (_affecterEntrepot) ...[
//           // Message d'information spécial Yédié
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: AppColors.vert.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.info_outline,
//                   color: AppColors.vert,
//                   size: 18,
//                 ),
//                 const SizedBox(width: 6),
//                 Expanded(
//                   child: Text(
//                     'Yédié: Gestion et supervision de l\'entrepôt sélectionné',
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: AppColors.vert.withOpacity(0.9),
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(height: 12),

//           // 🎯 VÉRIFICATION SÉCURISÉE DES ENTREPÔTS
//           if ((_entrepotsExport?.isEmpty ?? true)) ...[
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade50,
//                 borderRadius: BorderRadius.circular(8),
//                 border: Border.all(color: Colors.grey.shade200),
//               ),
//               child: Row(
//                 children: [
//                   Icon(
//                     Icons.info_outline,
//                     color: Colors.grey.shade600,
//                     size: 20,
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       'Aucun entrepôt disponible. Créez d\'abord des entrepôts.',
//                       style: TextStyle(
//                         fontSize: 13,
//                         color: Colors.grey.shade700,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ] else ...[
//             Text(
//               'Sélectionnez un entrepôt :',
//               style: TextStyle(
//                 fontSize: 14,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.grey.shade700,
//               ),
//             ),
//             const SizedBox(height: 12),

//             // 🎯 GRID ENTREPÔTS SÉCURISÉ
//             GridView.builder(
//               shrinkWrap: true,
//               physics: const NeverScrollableScrollPhysics(),
//               gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                 crossAxisCount: 3,
//                 childAspectRatio: 1.3,
//                 crossAxisSpacing: 8,
//                 mainAxisSpacing: 8,
//               ),
//               itemCount: _entrepotsExport?.length ?? 0,
//               itemBuilder: (context, index) {
//                 final entrepot = _entrepotsExport![index];
//                 final isSelected = _selectedEntrepot == entrepot.id;

//                 return ModelMagasinGestionUser(
//                   ville: entrepot.ville,
//                   nomMagasin: entrepot.nom,
//                   typeMagasin: entrepot.type,
//                   isSelected: isSelected,
//                   onTap: () {
//                     setState(() {
//                       _selectedEntrepot = isSelected ? null : entrepot.id;
//                     });
//                   },
//                 );
//               },
//             ),
//           ],
//         ] else ...[
//           // Message quand l'affectation est désactivée
//           Container(
//             padding: const EdgeInsets.all(12),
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
//                   size: 18,
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     'Utilisateur Yédié global - non affecté à un entrepôt spécifique',
//                     style: TextStyle(
//                       fontSize: 12,
//                       color: Colors.grey.shade600,
//                       fontStyle: FontStyle.italic,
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

//   // ===== SECTION RÔLES YÉDIÉ SPÉCIALISÉS =====
//   // 8. 🎯 SECTION RÔLES YÉDIÉ SÉCURISÉE
//   Widget _buildRolesSectionYedie() {
//     return _buildTabletSection(
//       title: 'RÔLES YÉDIÉ SPÉCIALISÉS',
//       icon: Icons.admin_panel_settings_outlined,
//       headerColor: AppColors.vert.withOpacity(0.1),
//       trailing: (_rolesInternesSelectionnes?.isNotEmpty ?? false)
//           ? Container(
//               padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//               decoration: BoxDecoration(
//                 color: AppColors.vert.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Text(
//                 '${_rolesInternesSelectionnes?.length ?? 0}',
//                 style: TextStyle(
//                   fontSize: 11,
//                   fontWeight: FontWeight.bold,
//                   color: AppColors.vert,
//                 ),
//               ),
//             )
//           : null,
//       children: [
//         // Information spéciale Yédié
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [
//                 AppColors.vert.withOpacity(0.1),
//                 AppColors.vert.withOpacity(0.05),
//               ],
//             ),
//             borderRadius: BorderRadius.circular(8),
//             border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//           ),
//           child: Row(
//             children: [
//               Icon(
//                 Icons.stars,
//                 color: AppColors.vert,
//                 size: 18,
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: Text(
//                   'Rôles spécialisés Gestion Entrepôts & Export',
//                   style: TextStyle(
//                     fontSize: 12,
//                     color: AppColors.vert.withOpacity(0.9),
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),

//         const SizedBox(height: 16),

//         // 🎯 CONTAINER POUR LES RÔLES YÉDIÉ AVEC GESTION SÉCURISÉE
//         Container(
//           decoration: BoxDecoration(
//             color: AppColors.vert.withOpacity(0.05),
//             borderRadius: BorderRadius.circular(10),
//             border: Border.all(color: AppColors.vert.withOpacity(0.2)),
//           ),
//           child: ModelSectionRoles(
//             title: 'Sélectionner les rôles Yédié',
//             roles:
//                 _donneesRoles.getNomsRolesParCategorie('interne') ?? <String>[],
//             selectedRoles: _rolesInternesSelectionnes,
//             onRolesChanged: (List<String> roles) {
//               setState(() {
//                 _rolesInternesSelectionnes =
//                     List<String>.from(roles ?? <String>[]);
//               });
//             },
//             backgroundColor: Colors.transparent,
//           ),
//         ),

//         // 🎯 FEEDBACK SUR LES RÔLES SÉLECTIONNÉS SÉCURISÉ
//         if ((_rolesInternesSelectionnes?.isNotEmpty ?? false)) ...[
//           const SizedBox(height: 12),
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: AppColors.vert.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.check_circle_outline,
//                   color: AppColors.vert,
//                   size: 18,
//                 ),
//                 const SizedBox(width: 6),
//                 Expanded(
//                   child: Text(
//                     '${_rolesInternesSelectionnes?.length ?? 0} rôle(s) Yédié sélectionné(s)',
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: AppColors.vert.withOpacity(0.9),
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ] else ...[
//           const SizedBox(height: 12),
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: Colors.red.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Colors.red.withOpacity(0.3)),
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.warning,
//                   color: Colors.red,
//                   size: 18,
//                 ),
//                 const SizedBox(width: 6),
//                 Expanded(
//                   child: Text(
//                     'Veuillez sélectionner au moins un rôle Yédié',
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: Colors.red.withOpacity(0.9),
//                       fontWeight: FontWeight.w500,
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

//   // ===== BOUTON CRÉATION YÉDIÉ TABLET =====
//   Widget _buildCreateButtonYedie() {
//     return Container(
//       height: 48,
//       width: double.infinity,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(10),
//         gradient: _isCreating
//             ? null
//             : LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [
//                   AppColors.vert,
//                   AppColors.vert.withOpacity(0.8),
//                 ],
//               ),
//         color: _isCreating ? Colors.grey.shade400 : null,
//         boxShadow: _isCreating
//             ? null
//             : [
//                 BoxShadow(
//                   color: AppColors.vert.withOpacity(0.3),
//                   blurRadius: 6,
//                   offset: const Offset(0, 3),
//                 ),
//               ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           borderRadius: BorderRadius.circular(10),
//           onTap: _isCreating ? null : _sauvegarderUtilisateur,
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 if (_isCreating) ...[
//                   const SizedBox(
//                     width: 16,
//                     height: 16,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                     ),
//                   ),
//                   const SizedBox(width: 8),
//                 ] else ...[
//                   const Icon(Icons.person_add_alt_1,
//                       color: Colors.white, size: 20),
//                   const SizedBox(width: 8),
//                 ],
//                 Text(
//                   _isCreating ? 'CRÉATION YÉDIÉ...' : 'CRÉER UTILISATEUR YÉDIÉ',
//                   style: const TextStyle(
//                     fontSize: 14,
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
//   }

//   // ===== BUILD PRINCIPAL - ORGANISATION VERTICALE =====
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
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
//               'Ajouter Utilisateur Yédié',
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
//             icon: const Icon(Icons.arrow_back, color: Colors.black87),
//             onPressed: () => Navigator.of(context).pop()),
//         actions: [
//           // Badge type Yédié
//           Container(
//             margin: const EdgeInsets.only(right: 16),
//             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//             decoration: BoxDecoration(
//               color: AppColors.vert.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//             ),
//             child: const Text(
//               'YÉDIÉ',
//               style: TextStyle(
//                 fontSize: 10,
//                 fontWeight: FontWeight.bold,
//                 color: AppColors.vert,
//                 letterSpacing: 0.5,
//               ),
//             ),
//           ),
//         ],
//       ),
//       body: Container(
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topCenter,
//             end: Alignment.bottomCenter,
//             colors: [
//               Colors.grey.shade50,
//               Colors.white,
//             ],
//           ),
//         ),
//         child: SingleChildScrollView(
//           padding: const EdgeInsets.all(20),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // ===== EN-TÊTE YÉDIÉ =====
//               _buildCompactHeaderYedie(),

//               const SizedBox(height: 24),

//               // ===== SECTION 1: INFORMATIONS PERSONNELLES =====
//               _buildInformationsPersonnellesYedie(),

//               const SizedBox(height: 16),

//               // ===== SECTION 2: AFFECTATION ENTREPÔT =====
//               _buildEntrepotSectionYedie(),

//               const SizedBox(height: 16),

//               // ===== SECTION 3: RÔLES YÉDIÉ =====
//               _buildRolesSectionYedie(),

//               const SizedBox(height: 24),

//               // ===== BOUTONS D'ACTION =====
//               Row(
//                 children: [
//                   // Bouton Annuler
//                   Expanded(
//                     child: TextButton(
//                       onPressed: _isCreating
//                           ? null
//                           : () {
//                               Navigator.pop(context);
//                             },
//                       style: TextButton.styleFrom(
//                         padding: const EdgeInsets.symmetric(vertical: 14),
//                         backgroundColor: Colors.grey[200],
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                       ),
//                       child: const Text(
//                         'ANNULER',
//                         style: TextStyle(
//                           color: AppColors.gris,
//                           fontWeight: FontWeight.bold,
//                           fontSize: 13,
//                         ),
//                       ),
//                     ),
//                   ),

//                   const SizedBox(width: 12),

//                   // Bouton Créer Yédié
//                   Expanded(
//                     flex: 2,
//                     child: _buildCreateButtonYedie(),
//                   ),
//                 ],
//               ),

//               // ===== MESSAGE D'AIDE PENDANT CRÉATION =====
//               if (_isCreating) ...[
//                 const SizedBox(height: 16),
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                     border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.info_outline,
//                         color: AppColors.vert,
//                         size: 18,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           'Création utilisateur Yédié en cours... Ne fermez pas cette page.',
//                           style: TextStyle(
//                             fontSize: 11,
//                             color: AppColors.vert.withOpacity(0.9),
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],

//               // ===== INFORMATIONS SUPPLÉMENTAIRES YÉDIÉ =====
//               if (!_isCreating) ...[
//                 const SizedBox(height: 20),
//                 Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                       colors: [
//                         AppColors.vert.withOpacity(0.05),
//                         Colors.transparent,
//                       ],
//                     ),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.vert.withOpacity(0.2)),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         children: [
//                           Icon(
//                             Icons.lightbulb_outline,
//                             color: AppColors.vert,
//                             size: 18,
//                           ),
//                           const SizedBox(width: 8),
//                           Text(
//                             'À propos des utilisateurs Yédié',
//                             style: TextStyle(
//                               fontSize: 14,
//                               fontWeight: FontWeight.bold,
//                               color: AppColors.vert,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 8),
//                       Text(
//                         '• Accès privilégié aux entrepôts d\'export\n'
//                         '• Gestion des stocks et mouvements\n'
//                         '• Supervision des opérations logistiques\n'
//                         '• Rapports de performance entrepôt',
//                         style: TextStyle(
//                           fontSize: 12,
//                           color: Colors.grey.shade600,
//                           height: 1.4,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],

//               const SizedBox(height: 20),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// // ===== FIN DE LA CLASSE AjouterUtilisateurYedieTablet =====
