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

// class AjouterUtilisateurYedieOrdi extends StatefulWidget {
//   final Function(Map<String, dynamic>) onUserSaved;

//   const AjouterUtilisateurYedieOrdi({
//     super.key,
//     required this.onUserSaved,
//   });

//   @override
//   State<AjouterUtilisateurYedieOrdi> createState() =>
//       _AjouterUtilisateurYedieOrdiState();
// }

// class _AjouterUtilisateurYedieOrdiState
//     extends State<AjouterUtilisateurYedieOrdi> {
//   // Contrôleurs des champs
//   final TextEditingController _nomController = TextEditingController();
//   final TextEditingController _telephoneController = TextEditingController();
//   final TextEditingController _motDePasseController = TextEditingController();

//   // Instance des données
//   final DonneesRolesYedie _donneesRoles = DonneesRolesYedie();
//   final DonneesTableau _donneesvilles = DonneesTableau();

//   // États des rôles sélectionnés
//   List<String> _rolesInternesSelectionnes = [];
//   List<String> _rolesExternesSelectionnes = [];

//   final LimitsService _limitsService = LimitsService();

//   // États du formulaire
//   String? _selectedVille;
//   String? _selectedImage;
//   bool _migrationMagasin = false;

//   // VARIABLES POUR LES ENTREPÔTS
//   final DonneesMagasins _dbMagasins = DonneesMagasins();
//   List<Magasin> _entrepotsExport = [];
//   bool _affecterEntrepot = false;
//   String? _selectedEntrepot;

//   // 🎯 NOUVEAU SERVICE UNIFIÉ ET VARIABLES DE PROGRESSION
//   final UnifiedUserCreationService _unifiedService =
//       UnifiedUserCreationService();
//   bool _isCreating = false;
//   String _progressMessage = '';
//   double _progressValue = 0.0;

//   // 🎯 CONFIGURATION YÉDIÉ
//   UserTypeConfig get _yedieConfig => UserTypeConfig.configs[UserType.yedie]!;

//   @override
//   void dispose() {
//     _nomController.dispose();
//     _telephoneController.dispose();
//     _motDePasseController.dispose();
//     super.dispose();
//   }

//   @override
//   void initState() {
//     super.initState();
//     _chargerEntrepotsExport();
//   }

//   // MÉTHODE POUR CHARGER LES ENTREPÔTS D'EXPORT
//   Future<void> _chargerEntrepotsExport() async {
//     try {
//       final entrepots = await _dbMagasins.getEntrepotsDeStockageAsync();
//       setState(() {
//         _entrepotsExport = entrepots;
//       });
//     } catch (e) {
//       print('Erreur lors du chargement des entrepôts d\'export: $e');
//     }
//   } // 🎯 MÉTHODE PRINCIPALE - CRÉATION YÉDIÉ AVEC SERVICE UNIFIÉ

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
//       _progressMessage = 'Initialisation Yédié...';
//     });

//     try {
//       // Combiner tous les rôles
//       final List<String> allRoles = [
//         ..._rolesInternesSelectionnes,
//         ..._rolesExternesSelectionnes
//       ];

//       // 🎯 UTILISATION DU SERVICE UNIFIÉ AVEC TYPE YÉDIÉ
//       final result = await _unifiedService.createUserOneClick(
//         name: _nomController.text.trim(),
//         phone: _telephoneController.text.trim(),
//         password: _motDePasseController.text.trim(),
//         ville: _selectedVille!,
//         roles: allRoles,
//         userType: UserType.yedie, // 🎯 TYPE YÉDIÉ SPÉCIFIQUE
//         magasinId: _affecterEntrepot ? _selectedEntrepot : null,
//         selectedImage: _selectedImage,
//         context: context,
//         additionalData: _getYedieSpecificData(), // 🎯 DONNÉES SPÉCIFIQUES YÉDIÉ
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
//         _showSuccessMessage('Utilisateur Yédié créé avec succès !');
//         widget.onUserSaved(result['userData']);
//         _resetForm();
//       } else {
//         _showErrorMessage(result['message']);
//       }
//     } catch (e) {
//       _showErrorMessage('Erreur inattendue: $e');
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

//   // 🎯 DONNÉES SPÉCIFIQUES YÉDIÉ
//   Map<String, dynamic> _getYedieSpecificData() {
//     return {
//       'typeYedie': true,
//       'accesEntrepot': true,
//       'gestionExport': true,
//       'privilegesSpeciaux': [
//         'acces_entrepot_export',
//         'gestion_stock_yedie',
//         'export_international'
//       ],
//       'entrepotAffecte': _selectedEntrepot,
//       'niveauAcces': 'yedie_premium',
//     };
//   }

//   // Méthode pour valider le formulaire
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

//     if (_rolesInternesSelectionnes.isEmpty &&
//         _rolesExternesSelectionnes.isEmpty) {
//       _showErrorMessage('Au moins un rôle doit être sélectionné');
//       return false;
//     }

//     if (_affecterEntrepot && _selectedEntrepot == null) {
//       _showErrorMessage(
//           'Veuillez sélectionner un entrepôt ou désactiver l\'affectation');
//       return false;
//     }

//     return true;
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

//   // Afficher un message de succès stylisé avec AppColors.vert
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

//   // Réinitialiser le formulaire
//   void _resetForm() {
//     _nomController.clear();
//     _telephoneController.clear();
//     _motDePasseController.clear();
//     setState(() {
//       _selectedVille = null;
//       _selectedImage = null;
//       _rolesInternesSelectionnes.clear();
//       _rolesExternesSelectionnes.clear();
//       _migrationMagasin = false;
//       _affecterEntrepot = false;
//       _selectedEntrepot = null;
//     });
//   }

//   // 🎯 EN-TÊTE AVEC PROGRESSION ADAPTÉE YÉDIÉ
//   Widget _buildHeaderWithProgress() {
//     return Container(
//       padding: const EdgeInsets.all(20),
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
//             color: AppColors.vert.withOpacity(0.3),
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
//                   _isCreating ? Icons.hourglass_empty : Icons.person_add_alt_1,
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
//                       _isCreating
//                           ? '${_yedieConfig.progressMessagePrefix.toUpperCase()}...'
//                           : 'CRÉER UTILISATEUR ${_yedieConfig.displayName.toUpperCase()}',
//                       style: const TextStyle(
//                         fontSize: 20,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.white,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       _isCreating
//                           ? _progressMessage
//                           : 'Type: ${_yedieConfig.displayName} - Accès entrepôts spécialisés',
//                       style: TextStyle(
//                         fontSize: 14,
//                         color: Colors.white.withOpacity(0.9),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // Badge Yédié
//               Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                 decoration: BoxDecoration(
//                   color: Colors.white.withOpacity(0.2),
//                   borderRadius: BorderRadius.circular(20),
//                   border: Border.all(color: Colors.white.withOpacity(0.3)),
//                 ),
//                 child: Text(
//                   _yedieConfig.displayName.toUpperCase(),
//                   style: const TextStyle(
//                     fontSize: 12,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.white,
//                     letterSpacing: 1,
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
//   } // === SECTION POUR LES ENTREPÔTS D'EXPORT ===

//   Widget _buildEntrepotExportSection() {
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
//               color: AppColors.vert.withOpacity(0.1),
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
//                     Icons.local_shipping_outlined,
//                     color: AppColors.vert,
//                     size: 20,
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 const Expanded(
//                   child: Text(
//                     'AFFECTATION À UN ENTREPÔT D\'EXPORT',
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.black87,
//                     ),
//                   ),
//                 ),
//                 Switch(
//                   value: _affecterEntrepot,
//                   onChanged: (value) {
//                     setState(() {
//                       _affecterEntrepot = value;
//                       if (!value) {
//                         _selectedEntrepot = null;
//                       }
//                     });
//                   },
//                   activeColor: AppColors.vert,
//                 ),
//               ],
//             ),
//           ),
//           if (_affecterEntrepot) ...[
//             Padding(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   if (_entrepotsExport.isEmpty) ...[
//                     Container(
//                       padding: const EdgeInsets.all(20),
//                       decoration: BoxDecoration(
//                         color: Colors.orange.shade50,
//                         borderRadius: BorderRadius.circular(8),
//                         border: Border.all(color: Colors.orange.shade200),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.info_outline,
//                             color: Colors.orange.shade600,
//                             size: 24,
//                           ),
//                           const SizedBox(width: 12),
//                           Expanded(
//                             child: Text(
//                               'Aucun entrepôt d\'export disponible. Créez d\'abord des entrepôts d\'export.',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 color: Colors.orange.shade700,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ] else ...[
//                     // Information spéciale pour Yédié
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
//                             size: 20,
//                           ),
//                           const SizedBox(width: 8),
//                           Expanded(
//                             child: Text(
//                               'Spécial ${_yedieConfig.displayName} : Sélectionnez l\'entrepôt d\'export pour cet utilisateur',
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
//                     Text(
//                       'Sélectionnez un entrepôt d\'export :',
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
//                       itemCount: _entrepotsExport.length,
//                       itemBuilder: (context, index) {
//                         final entrepot = _entrepotsExport[index];
//                         final isSelected = _selectedEntrepot == entrepot.id;

//                         return ModelMagasinGestionUser(
//                           ville: entrepot.ville,
//                           nomMagasin: entrepot.nom,
//                           typeMagasin: entrepot.type, // "Entrepôt d'Export"
//                           isSelected: isSelected,
//                           onTap: () {
//                             setState(() {
//                               _selectedEntrepot =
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

//   // === MÉTHODE POUR CONSTRUIRE UNE SECTION STYLÉE ===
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
//                         : AppColors.vert.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Icon(
//                     icon,
//                     color: isDisabled ? Colors.grey.shade500 : AppColors.vert,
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

//   @override
//   Widget build(BuildContext context) {
//     final List<String> _villes = _donneesvilles.ville;

//     return Container(
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//           colors: [
//             Colors.grey.shade50,
//             Colors.white,
//           ],
//         ),
//       ),
//       child: SingleChildScrollView(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // EN-TÊTE AVEC PROGRESSION
//             _buildHeaderWithProgress(),

//             const SizedBox(height: 32),

//             // Section Informations personnelles
//             _buildSection(
//               title: 'Informations personnelles',
//               icon: Icons.person_outline,
//               children: [
//                 Row(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // Photo de profil
//                     Column(
//                       children: [
//                         SizedBox(
//                           width: 140,
//                           height: 140,
//                           child: ImageForm(
//                             initialImage: _selectedImage,
//                             onImageSelected: (image) {
//                               setState(() {
//                                 _selectedImage = image;
//                               });
//                             },
//                             label: '',
//                           ),
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           'Photo de profil',
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: Colors.grey.shade600,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ],
//                     ),

//                     const SizedBox(width: 24),

//                     // Champs d'information
//                     Expanded(
//                       child: Column(
//                         children: [
//                           // Nom complet
//                           ModelChampsAvecSuffixe(
//                             controller: _nomController,
//                             hint: 'Exemple : Alphonse Samuel',
//                             prefixIcon: Icons.person_outline,
//                             onTap: () {},
//                           ),

//                           const SizedBox(height: 16),

//                           // Ligne téléphone et mot de passe
//                           Row(
//                             children: [
//                               Expanded(
//                                 child: ModelChampsAvecSuffixe(
//                                   controller: _telephoneController,
//                                   hint: '07 79 37 29 68',
//                                   prefixIcon: Icons.phone,
//                                   keyboardType: TextInputType.phone,
//                                   onTap: () {},
//                                 ),
//                               ),
//                               const SizedBox(width: 16),
//                               Expanded(
//                                 child: ModelChampsAvecSuffixe(
//                                   controller: _motDePasseController,
//                                   hint: 'Mot de passe',
//                                   prefixIcon: Icons.lock_outline,
//                                   onTap: () {},
//                                 ),
//                               ),
//                             ],
//                           ),

//                           const SizedBox(height: 16),

//                           // Sélection de ville
//                           ChampsSelectionAvecRecherche(
//                             availableOptions: _villes,
//                             selectedOption: _selectedVille,
//                             onOptionSelected: (value) {
//                               setState(() {
//                                 _selectedVille = value;
//                               });
//                             },
//                             hint: 'Sélectionner une ville',
//                             searchHint: 'Rechercher une ville...',
//                             dialogTitle: 'Sélectionner une ville',
//                             prefixIcon: Icons.location_city,
//                             showSuffixIcon: false,
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),

//             const SizedBox(height: 24),

//             // Section entrepôts d'export
//             _buildEntrepotExportSection(),

//             const SizedBox(height: 24),

//             // Section attribution des rôles Yédié
//             _buildSection(
//               title: 'Attribution des rôles ${_yedieConfig.displayName}',
//               icon: Icons.admin_panel_settings_outlined,
//               headerColor: AppColors.vert.withOpacity(0.1),
//               children: [
//                 // Information sur les rôles Yédié
//                 Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                       colors: [
//                         AppColors.vert.withOpacity(0.1),
//                         AppColors.vert.withOpacity(0.05),
//                       ],
//                     ),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//                   ),
//                   child: Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(
//                           color: AppColors.vert.withOpacity(0.2),
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                         child: Icon(
//                           Icons.stars,
//                           color: AppColors.vert,
//                           size: 20,
//                         ),
//                       ),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               'Rôles spécialisés ${_yedieConfig.displayName}',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.bold,
//                                 color: AppColors.vert.withOpacity(0.9),
//                               ),
//                             ),
//                             const SizedBox(height: 4),
//                             Text(
//                               'Sélectionnez les permissions spécifiques pour cet utilisateur ${_yedieConfig.displayName}',
//                               style: TextStyle(
//                                 fontSize: 12,
//                                 color: AppColors.vert.withOpacity(0.8),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),

//                 const SizedBox(height: 20),

//                 // Container pour les rôles Yédié
//                 Container(
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.05),
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: AppColors.vert.withOpacity(0.2)),
//                   ),
//                   child: ModelSectionRoles(
//                     title: 'Rôles disponibles',
//                     roles: _donneesRoles.getNomsRolesParCategorie('interne'),
//                     selectedRoles: _rolesInternesSelectionnes,
//                     onRolesChanged: (roles) {
//                       setState(() {
//                         _rolesInternesSelectionnes = roles;
//                       });
//                     },
//                     backgroundColor: Colors.transparent,
//                   ),
//                 ),

//                 const SizedBox(height: 16),

//                 // Feedback sur les rôles sélectionnés
//                 if (_rolesInternesSelectionnes.isNotEmpty) ...[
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
//                           Icons.check_circle_outline,
//                           color: AppColors.vert,
//                           size: 20,
//                         ),
//                         const SizedBox(width: 8),
//                         Expanded(
//                           child: Text(
//                             '${_rolesInternesSelectionnes.length} rôle(s) ${_yedieConfig.displayName} sélectionné(s)',
//                             style: TextStyle(
//                               fontSize: 12,
//                               color: AppColors.vert.withOpacity(0.9),
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ],
//             ),

//             const SizedBox(height: 40),

//             // 🎯 BOUTON DE CRÉATION ADAPTÉ AU TYPE YÉDIÉ
//             Container(
//               height: 56,
//               width: double.infinity,
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(12),
//                 gradient: _isCreating
//                     ? null
//                     : LinearGradient(
//                         begin: Alignment.topLeft,
//                         end: Alignment.bottomRight,
//                         colors: [
//                           AppColors.vert,
//                           AppColors.vert.withOpacity(0.8),
//                         ],
//                       ),
//                 color: _isCreating ? Colors.grey.shade400 : null,
//                 boxShadow: _isCreating
//                     ? null
//                     : [
//                         BoxShadow(
//                           color: AppColors.vert.withOpacity(0.3),
//                           blurRadius: 8,
//                           offset: const Offset(0, 4),
//                         ),
//                       ],
//               ),
//               child: Material(
//                 color: Colors.transparent,
//                 child: InkWell(
//                   borderRadius: BorderRadius.circular(12),
//                   onTap: _isCreating ? null : _sauvegarderUtilisateur,
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 24),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         if (_isCreating) ...[
//                           SizedBox(
//                             width: 20,
//                             height: 20,
//                             child: CircularProgressIndicator(
//                               strokeWidth: 2,
//                               valueColor:
//                                   AlwaysStoppedAnimation<Color>(Colors.white),
//                             ),
//                           ),
//                           const SizedBox(width: 12),
//                         ] else ...[
//                           const Icon(
//                             Icons.person_add_alt_1,
//                             color: Colors.white,
//                             size: 24,
//                           ),
//                           const SizedBox(width: 12),
//                         ],
//                         Text(
//                           _isCreating
//                               ? '${_yedieConfig.progressMessagePrefix.toUpperCase()}...'
//                               : 'CRÉER UTILISATEUR ${_yedieConfig.displayName.toUpperCase()}',
//                           style: const TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.bold,
//                             color: Colors.white,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),

//             // Message d'aide si en cours de création
//             if (_isCreating) ...[
//               const SizedBox(height: 16),
//               Container(
//                 padding: const EdgeInsets.all(12),
//                 decoration: BoxDecoration(
//                   color: AppColors.vert.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(8),
//                   border: Border.all(color: AppColors.vert.withOpacity(0.3)),
//                 ),
//                 child: Row(
//                   children: [
//                     Icon(
//                       Icons.info_outline,
//                       color: AppColors.vert,
//                       size: 20,
//                     ),
//                     const SizedBox(width: 8),
//                     Expanded(
//                       child: Text(
//                         'Création ${_yedieConfig.displayName} en cours... Veuillez patienter sans fermer cette page.',
//                         style: TextStyle(
//                           fontSize: 12,
//                           color: AppColors.vert.withOpacity(0.9),
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }
// }
