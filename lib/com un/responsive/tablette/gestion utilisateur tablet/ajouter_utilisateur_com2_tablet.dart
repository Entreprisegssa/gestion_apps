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

// class AjouterUtilisateurCom2Tablet extends StatefulWidget {
//   final Function(Map<String, dynamic>)? onUserAdded;
//   final String? selectedUserType;

//   const AjouterUtilisateurCom2Tablet({
//     super.key,
//     this.onUserAdded,
//     this.selectedUserType,
//   });

//   @override
//   State<AjouterUtilisateurCom2Tablet> createState() =>
//       _AjouterUtilisateurCom2TabletState();
// }

// class _AjouterUtilisateurCom2TabletState
//     extends State<AjouterUtilisateurCom2Tablet> {
//   // ===== CONTRÔLEURS ET SERVICES =====
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _telephoneController = TextEditingController();
//   final TextEditingController _motDePasseController = TextEditingController();

//   // 🎯 SERVICE UNIFIÉ RÉUTILISÉ DU DESKTOP
//   final UnifiedUserCreationService _unifiedService =
//       UnifiedUserCreationService();
      
//   final LimitsService _limitsService = LimitsService();

//   // Instances des bases de données
//   final DonneesRolesCom _donneesRoles = DonneesRolesCom();
//   final DonneesTableau _donneesvilles = DonneesTableau();
//   final DonneesMagasins _dbMagasins = DonneesMagasins();

//   // ===== ÉTATS DU FORMULAIRE =====
//   String? _selectedVille;
//   String? _selectedImage;
//   bool _affecterMagasin = false;
//   String? _selectedMagasin;
//    List<Magasin> _magasins = <Magasin>[];
//   List<String> _rolesInternesSelectionnes = <String>[];

//   // 🎯 ÉTATS POUR LA PROGRESSION TABLET
//   bool _isCreating = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;

//   @override
//   void initState() {
//     super.initState();

//     // 🎯 AJOUTER CES LIGNES
//     _magasins = <Magasin>[];
//     _rolesInternesSelectionnes = <String>[];

//     _chargerMagasins();
//   }

//   @override
//   void dispose() {
//     _nomController.dispose();
//     _telephoneController.dispose();
//     _motDePasseController.dispose();
//     super.dispose();
//   }

//   // 3. 🎯 REMPLACER _chargerMagasins() (lignes ~58-65)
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
//       print('Erreur chargement magasins: $e');
//       if (mounted) {
//         setState(() {
//           _magasins = <Magasin>[];
//         });
//         _showErrorMessage('Erreur lors du chargement des magasins');
//       }
//     }
//   }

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

//     if (_selectedVille == null) {
//       _showErrorMessage('La ville est requise');
//       return false;
//     }

//     final List<String> rolesInternes = _rolesInternesSelectionnes ?? <String>[];
//     if (rolesInternes.isEmpty) {
//       _showErrorMessage('Au moins un rôle doit être sélectionné');
//       return false;
//     }

//     if (_affecterMagasin && _selectedMagasin == null) {
//       _showErrorMessage(
//           'Veuillez sélectionner un magasin ou désactiver l\'affectation');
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
//           backgroundColor: AppColors.orange,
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
//       _rolesInternesSelectionnes = <String>[];
//       _affecterMagasin = false;
//       _selectedMagasin = null;
//     });
//   }

//   // 🎯 DONNÉES SPÉCIFIQUES COM TABLET
//   Map<String, dynamic> _getComSpecificData() {
//     return {
//       'typeCom': true,
//       'specialization': 'com',
//       'canAccessWarehouse': false,
//       'isAffectedToMagasin': _affecterMagasin,
//       'comPrivileges': <String>[
//         'communication_management',
//         'marketing_access',
//         'customer_relations',
//         'social_media_management'
//       ],
//       'accessLevel': 'com_premium',
//       'departement': 'communication',
//       'createdFrom': 'tablet',
//       'needsTraining': true,
//     };
//   }

//   // ===== EN-TÊTE TABLET COM =====
//   Widget _buildCompactHeaderCom() {
//     return Container(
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
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.orange.withOpacity(0.3),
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
//                   _isCreating ? Icons.hourglass_empty : Icons.campaign_outlined,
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
//                           ? 'CRÉATION COM EN COURS...'
//                           : 'NOUVEL UTILISATEUR COM',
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
//                           : 'Communication & Marketing - Version Tablet',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Com
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(16),
//                   border: Border.all(color: Colors.white.withOpacity(0.3)),
//                 ),
//                 child: const Text(
//                   'COM',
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

//   // ===== SECTION GÉNÉRIQUE TABLET (identique à AjouterUtilisateurTablet) =====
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
//                     color: AppColors.orange.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(6),
//                   ),
//                   child: Icon(icon, color: AppColors.orange, size: 18),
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
//   } // ===== SECTION INFORMATIONS PERSONNELLES COM =====

//   Widget _buildInformationsPersonnellesCom() {
//     final List<String> _villes = _donneesvilles.ville;

//     return _buildTabletSection(
//       title: 'INFORMATIONS PERSONNELLES',
//       icon: Icons.person_outline,
//       children: [
//         // Photo de profil centrée (identique à AjouterUtilisateurTablet)
//         Center(
//           child: SizedBox(
//             child: ImageForm(
//               height: 150,
//               width: 150,
//               initialImage: _selectedImage,
//               onImageSelected: (image) {
//                 setState(() {
//                   _selectedImage = image;
//                 });
//               },
//               label: '',
//             ),
//           ),
//         ),

//         const SizedBox(height: 16),

//         // Nom complet
//         ModelChampsAvecSuffixe(
//           controller: _nomController,
//           hint: 'Nom et prénom (Ex: Marie Dubois)',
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
//   }

//   // ===== SECTION AFFECTATION MAGASIN COM =====
//   Widget _buildMagasinSectionCom() {
//     return _buildTabletSection(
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
//           });
//         },
//         activeColor: AppColors.orange,
//       ),
//       children: [
//         if (_affecterMagasin) ...[
//           // Message d'information spécial Com
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: AppColors.orange.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: AppColors.orange.withOpacity(0.3)),
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.info_outline,
//                   color: AppColors.orange,
//                   size: 18,
//                 ),
//                 const SizedBox(width: 6),
//                 Expanded(
//                   child: Text(
//                     'Com: Gestion communication locale du magasin sélectionné',
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: AppColors.orange.withOpacity(0.9),
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(height: 12),

//           if ((_magasins?.isEmpty ?? true)) ...[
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
//                       'Aucun magasin disponible. Créez d\'abord des magasins.',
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
//               'Sélectionnez un magasin :',
//               style: TextStyle(
//                 fontSize: 14,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.grey.shade700,
//               ),
//             ),
//             const SizedBox(height: 12),

//             // 🎯 GRID MAGASINS (identique à AjouterUtilisateurTablet)
//             GridView.builder(
//               shrinkWrap: true,
//               physics: const NeverScrollableScrollPhysics(),
//               gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                 crossAxisCount: 3, // 3 colonnes pour tablet
//                 childAspectRatio: 1.3,
//                 crossAxisSpacing: 8,
//                 mainAxisSpacing: 8,
//               ),
//               // ✅ PAR :
//               itemCount: _magasins?.length ?? 0,
//               itemBuilder: (context, index) {
//                 final magasin = _magasins[index];
//                 final isSelected = _selectedMagasin == magasin.id;

//                 return ModelMagasinGestionUser(
//                   ville: magasin.ville,
//                   nomMagasin: magasin.nom,
//                   typeMagasin: magasin.type,
//                   isSelected: isSelected,
//                   onTap: () {
//                     setState(() {
//                       _selectedMagasin = isSelected ? null : magasin.id;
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
//                     'Utilisateur Com global - non affecté à un magasin spécifique',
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

//   // ===== SECTION RÔLES COM SPÉCIALISÉS =====
//   Widget _buildRolesSectionCom() {
//     return _buildTabletSection(
//       title: 'RÔLES COM SPÉCIALISÉS',
//       icon: Icons.admin_panel_settings_outlined,
//       headerColor: AppColors.orange.withOpacity(0.1),
//       trailing: (_rolesInternesSelectionnes?.isNotEmpty ?? false)
//           ? Container(
//               padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//               decoration: BoxDecoration(
//                 color: AppColors.orange.withOpacity(0.2),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Text(
//                 '${_rolesInternesSelectionnes.length}',
//                 style: TextStyle(
//                   fontSize: 11,
//                   fontWeight: FontWeight.bold,
//                   color: AppColors.orange,
//                 ),
//               ),
//             )
//           : null,
//       children: [
//         // Information spéciale Com
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [
//                 AppColors.orange.withOpacity(0.1),
//                 AppColors.orange.withOpacity(0.05),
//               ],
//             ),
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
//                   'Rôles spécialisés Communication & Marketing',
//                   style: TextStyle(
//                     fontSize: 12,
//                     color: AppColors.orange.withOpacity(0.9),
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),

//         const SizedBox(height: 16),

//         // Container pour les rôles Com
//         Container(
//           decoration: BoxDecoration(
//             color: AppColors.orange.withOpacity(0.05),
//             borderRadius: BorderRadius.circular(10),
//             border: Border.all(color: AppColors.orange.withOpacity(0.2)),
//           ),
//           child: ModelSectionRoles(
//             title: 'Sélectionner les rôles Com',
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

//         // Feedback sur les rôles sélectionnés
//         if ((_rolesInternesSelectionnes?.isNotEmpty ?? false)) ...[
//           const SizedBox(height: 12),
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: AppColors.orange.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: AppColors.orange.withOpacity(0.3)),
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.check_circle_outline,
//                   color: AppColors.orange,
//                   size: 18,
//                 ),
//                 const SizedBox(width: 6),
//                 Expanded(
//                   child: Text(
//                     '${_rolesInternesSelectionnes.length} rôle(s) Com sélectionné(s)',
//                     style: TextStyle(
//                       fontSize: 11,
//                       color: AppColors.orange.withOpacity(0.9),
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
//                     'Veuillez sélectionner au moins un rôle Com',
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

//   // ===== MÉTHODE DE CRÉATION UTILISATEUR COM =====
//   // ===== MÉTHODE DE CRÉATION UTILISATEUR COM CORRIGÉE =====
//   Future<void> _sauvegarderUtilisateurCom() async {
//     if (!_validateForm()) return;

//     setState(() {
//       _isCreating = true;
//       _progressValue = 0.0;
//       _progressMessage = 'Initialisation Com Tablet...';
//     });

//     try {
//       // 🎯 CONVERSION TYPÉE DES RÔLES
//       final List<String> allRoles =
//           List<String>.from(_rolesInternesSelectionnes ?? <String>[]);

//       // 🎯 UTILISATION SERVICE UNIFIÉ POUR TABLET
//       final Map<String, dynamic> result =
//           await _unifiedService.createUserOneClick(
//         name: _nomController.text.trim(),
//         phone: _telephoneController.text.trim(),
//         password: _motDePasseController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRoles,
//         userType: UserType.premium, // COM = PREMIUM TYPE
//         magasinId: _affecterMagasin ? _selectedMagasin : null,
//         selectedImage: _selectedImage,
//         context: context,
//         additionalData: _getComSpecificData(),
//         onProgress: (String message, double progress) {
//           if (mounted) {
//             setState(() {
//               _progressMessage = message;
//               _progressValue = progress;
//             });
//           }
//         },
//       );

//       // 🎯 VÉRIFICATION DU SUCCÈS
//       if (result['success'] == true) {
//         _showSuccessMessage('Utilisateur Com créé avec succès ! 🎉');

//         if (widget.onUserAdded != null) {
//           // 🎯 FORMATAGE SÉCURISÉ DES DONNÉES POUR LE CALLBACK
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
//             'isAffectedToMagasin': _affecterMagasin,
//             'selectedMagasin': _affecterMagasin ? _selectedMagasin : null,
//             'roles': allRoles, // 🎯 LISTE TYPÉE GARANTIE
//             'estInterne': _affecterMagasin,
//             'estEnLigne': false,
//             'userType': 'com',
//             'specialization': 'communication',
//             'departement': 'communication',
//             'createdFrom': 'tablet',
//             'comPrivileges': [
//               'communication_management',
//               'marketing_access',
//               'customer_relations',
//               'social_media_management'
//             ],
//             'accessLevel': 'com_premium',
//             'needsTraining': true,
//             'createdAt': DateTime.now().toIso8601String(),
//           };

//           widget.onUserAdded!(formattedUserData);
//         }

//         _resetForm();

//         // 🎯 FERMETURE SÉCURISÉE
//         if (mounted && Navigator.canPop(context)) {
//           Navigator.of(context).pop();
//         }
//       } else {
//         // 🎯 GESTION D'ERREUR AVEC MESSAGE DÉTAILLÉ
//         final String errorMessage = result['message'] ??
//             'Erreur lors de la création de l\'utilisateur Com';
//         _showErrorMessage(errorMessage);
//       }
//     } catch (e) {
//       // 🎯 GESTION D'EXCEPTION ROBUSTE
//       final String detailedError =
//           'Erreur inattendue lors de la création Com: $e';
//       print('Erreur _sauvegarderUtilisateurCom: $detailedError');
//       _showErrorMessage(
//           'Erreur technique lors de la création de l\'utilisateur Com');
//     } finally {
//       // 🎯 NETTOYAGE FINAL SÉCURISÉ
//       if (mounted) {
//         setState(() {
//           _isCreating = false;
//           _progressValue = 0.0;
//           _progressMessage = '';
//         });
//       }
//     }
//   }

//   // ===== BOUTON CRÉATION COM TABLET =====
//   Widget _buildCreateButtonCom() {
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
//                   AppColors.orange,
//                   AppColors.orange.withOpacity(0.8),
//                 ],
//               ),
//         color: _isCreating ? Colors.grey.shade400 : null,
//         boxShadow: _isCreating
//             ? null
//             : [
//                 BoxShadow(
//                   color: AppColors.orange.withOpacity(0.3),
//                   blurRadius: 6,
//                   offset: const Offset(0, 3),
//                 ),
//               ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           borderRadius: BorderRadius.circular(10),
//           onTap: _isCreating ? null : _sauvegarderUtilisateurCom,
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
//                   _isCreating ? 'CRÉATION COM...' : 'CRÉER UTILISATEUR COM',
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
//   } // ===== BUILD PRINCIPAL - ORGANISATION VERTICALE =====

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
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
//               'Ajouter Utilisateur Com',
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
//           // Badge type Com
//           Container(
//             margin: const EdgeInsets.only(right: 16),
//             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//             decoration: BoxDecoration(
//               color: AppColors.orange.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(color: AppColors.orange.withOpacity(0.3)),
//             ),
//             child: Text(
//               widget.selectedUserType ?? 'Commodities 2',
//               style: TextStyle(
//                 fontSize: 10,
//                 fontWeight: FontWeight.bold,
//                 color: AppColors.orange,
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
//               // ===== EN-TÊTE COM =====
//               _buildCompactHeaderCom(),

//               const SizedBox(height: 24),

//               // ===== SECTION 1: INFORMATIONS PERSONNELLES =====
//               _buildInformationsPersonnellesCom(),

//               const SizedBox(height: 16),

//               // ===== SECTION 2: AFFECTATION MAGASIN =====
//               _buildMagasinSectionCom(),

//               const SizedBox(height: 16),

//               // ===== SECTION 3: RÔLES COM =====
//               _buildRolesSectionCom(),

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

//                   // Bouton Créer Com
//                   Expanded(
//                     flex: 2,
//                     child: _buildCreateButtonCom(),
//                   ),
//                 ],
//               ),

//               // ===== MESSAGE D'AIDE PENDANT CRÉATION =====
//               if (_isCreating) ...[
//                 const SizedBox(height: 16),
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: AppColors.orange.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                     border:
//                         Border.all(color: AppColors.orange.withOpacity(0.3)),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.info_outline,
//                         color: AppColors.orange,
//                         size: 18,
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Text(
//                           'Création utilisateur Com en cours... Ne fermez pas cette page.',
//                           style: TextStyle(
//                             fontSize: 11,
//                             color: AppColors.orange.withOpacity(0.9),
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],

//               // ===== INFORMATIONS SUPPLÉMENTAIRES COM =====
//               if (!_isCreating) ...[
//                 const SizedBox(height: 20),
//                 Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                       colors: [
//                         AppColors.orange.withOpacity(0.05),
//                         Colors.transparent,
//                       ],
//                     ),
//                     borderRadius: BorderRadius.circular(12),
//                     border:
//                         Border.all(color: AppColors.orange.withOpacity(0.2)),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         children: [
//                           Icon(
//                             Icons.lightbulb_outline,
//                             color: AppColors.orange,
//                             size: 18,
//                           ),
//                           const SizedBox(width: 8),
//                           Text(
//                             'À propos des utilisateurs Com',
//                             style: TextStyle(
//                               fontSize: 14,
//                               fontWeight: FontWeight.bold,
//                               color: AppColors.orange,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 8),
//                       Text(
//                         '• Accès spécialisé aux outils de communication\n'
//                         '• Gestion des campagnes marketing\n'
//                         '• Interface optimisée pour les médias sociaux\n'
//                         '• Rapports et analyses de performance',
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

// // ===== FIN DE LA CLASSE AjouterUtilisateurCom2Tablet =====
