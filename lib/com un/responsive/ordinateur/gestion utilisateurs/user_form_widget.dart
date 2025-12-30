// // widgets/user_form_widget.dart
// import 'package:flutter/material.dart';
// import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/ajouter_utilisateur_com2_ordi.dart';
// import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/ajouter_utilisateur_ordi.dart';
// import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/ajouter_utilisateur_yedie_ordi.dart';
// import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20utilisateurs/user_save_global_function.dart';
// import 'package:gestion_apps/variable/couleur.dart';

// class UserFormWidget extends StatefulWidget {
//   final String selectedUserType;
//   final bool isLoading;
//   final bool isAdmin;
//   final bool canManageAccounts;
//   final Function(Map<String, dynamic>) onUserSaved;

//   const UserFormWidget({
//     super.key,
//     required this.selectedUserType,
//     required this.isLoading,
//     required this.isAdmin,
//     required this.canManageAccounts,
//     required this.onUserSaved,
//   });

//   @override
//   State<UserFormWidget> createState() => _UserFormWidgetState();
// }

// class _UserFormWidgetState extends State<UserFormWidget>
//     with TickerProviderStateMixin {
//   late AnimationController _animationController;
//   late Animation<double> _fadeAnimation;
//   late Animation<Offset> _slideAnimation;
//   late Animation<double> _scaleAnimation;

//   String? _previousUserType;

//   @override
//   void initState() {
//     super.initState();
//     _previousUserType = widget.selectedUserType;

//     // Initialisation du contrôleur d'animation
//     _animationController = AnimationController(
//       duration: const Duration(milliseconds: 300),
//       vsync: this,
//     );

//     // Animation de fondu simple et élégante
//     _fadeAnimation = Tween<double>(
//       begin: 0.0,
//       end: 1.0,
//     ).animate(CurvedAnimation(
//       parent: _animationController,
//       curve: Curves.easeInOut,
//     ));

//     // Animation de glissement léger
//     _slideAnimation = Tween<Offset>(
//       begin: const Offset(0.1, 0.0),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(
//       parent: _animationController,
//       curve: Curves.easeOut,
//     ));

//     // Animation d'échelle subtile
//     _scaleAnimation = Tween<double>(
//       begin: 0.95,
//       end: 1.0,
//     ).animate(CurvedAnimation(
//       parent: _animationController,
//       curve: Curves.easeOut,
//     ));

//     // Démarrer l'animation
//     _animationController.forward();
//   }

//   @override
//   void didUpdateWidget(UserFormWidget oldWidget) {
//     super.didUpdateWidget(oldWidget);

//     // Déclencher l'animation si le type d'utilisateur change
//     if (oldWidget.selectedUserType != widget.selectedUserType) {
//       _previousUserType = oldWidget.selectedUserType;
//       _triggerTransition();
//     }
//   }

//   void _triggerTransition() async {
//     // Animation de sortie (fade out + slide out)
//     await _animationController.reverse();

//     // Changer le contenu (setState est appelé automatiquement par didUpdateWidget)
//     if (mounted) {
//       // Animation d'entrée (fade in + slide in)
//       await _animationController.forward();
//     }
//   }

//   @override
//   void dispose() {
//     _animationController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     // Afficher un indicateur de chargement pendant l'initialisation
//     if (widget.isLoading) {
//       return _buildLoadingWidget();
//     }

//     // Vérifier les permissions
//     if (!widget.isAdmin && !widget.canManageAccounts) {
//       return _buildAnimatedContent(_buildNoPermissionWidget());
//     }

//     // Afficher le bon formulaire selon le type sélectionné avec animation
//     return _buildAnimatedContent(_getFormWidget());
//   }

//   // Widget animé qui encapsule le contenu
//   Widget _buildAnimatedContent(Widget child) {
//     return AnimatedBuilder(
//       animation: _animationController,
//       builder: (context, _) {
//         return FadeTransition(
//           opacity: _fadeAnimation,
//           child: SlideTransition(
//             position: _slideAnimation,
//             child: ScaleTransition(
//               scale: _scaleAnimation,
//               child: child,
//             ),
//           ),
//         );
//       },
//     );
//   }

//   // Widget de chargement avec animation
//   Widget _buildLoadingWidget() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           // Animation de pulsation pour l'indicateur de chargement
//           TweenAnimationBuilder<double>(
//             duration: const Duration(seconds: 1),
//             tween: Tween(begin: 0.8, end: 1.2),
//             builder: (context, scale, child) {
//               return Transform.scale(
//                 scale: scale,
//                 child: Container(
//                   width: 60,
//                   height: 60,
//                   decoration: BoxDecoration(
//                     color: AppColors.vert.withOpacity(0.1),
//                     borderRadius: BorderRadius.circular(30),
//                   ),
//                   child: const CircularProgressIndicator(
//                     color: AppColors.vert,
//                     strokeWidth: 3,
//                   ),
//                 ),
//               );
//             },
//             onEnd: () {
//               // Relancer l'animation en boucle
//               setState(() {});
//             },
//           ),
//           const SizedBox(height: 20),
//           // Texte avec animation de fondu
//           TweenAnimationBuilder<double>(
//             duration: const Duration(milliseconds: 800),
//             tween: Tween(begin: 0.0, end: 1.0),
//             builder: (context, opacity, child) {
//               return Opacity(
//                 opacity: opacity,
//                 child: const Text(
//                   'Préparation du formulaire...',
//                   style: TextStyle(
//                     color: AppColors.gris,
//                     fontSize: 16,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   // Obtenir le widget de formulaire approprié
//   Widget _getFormWidget() {
//     switch (widget.selectedUserType) {
//       case 'Commodities 1':
//         return FormulaireAjoutUtilisateur(
//           onUserSaved: widget.onUserSaved,
//           userType: UserType.classique,
//         );
//       case 'Commodities 2':
//         return AjouterUtilisateurCom2Ordi(
//           onUserSaved: widget.onUserSaved,
//         );
//       case 'Yédié':
//         return AjouterUtilisateurYedieOrdi(
//           onUserSaved: widget.onUserSaved,
//         );
//       default:
//         return _buildDefaultWidget();
//     }
//   }

//   // Widget affiché quand l'utilisateur n'a pas les permissions
//   Widget _buildNoPermissionWidget() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           // Animation de rotation pour l'icône
//           TweenAnimationBuilder<double>(
//             duration: const Duration(seconds: 2),
//             tween: Tween(begin: 0, end: 1),
//             builder: (context, value, child) {
//               return Transform.rotate(
//                 angle: value * 0.1,
//                 child: Icon(
//                   Icons.no_encryption_rounded,
//                   size: 64,
//                   color: Colors.red.withOpacity(0.6),
//                 ),
//               );
//             },
//             onEnd: () => setState(() {}), // Relancer l'animation
//           ),
//           const SizedBox(height: 24),
//           Text(
//             'Accès Restreint',
//             style: TextStyle(
//               fontSize: 24,
//               fontWeight: FontWeight.bold,
//               color: Colors.grey[700],
//             ),
//           ),
//           const SizedBox(height: 16),
//           Text(
//             'Vous n\'avez pas les permissions nécessaires\npour ajouter des utilisateurs',
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               fontSize: 16,
//               color: Colors.grey[600],
//               height: 1.4,
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Contactez votre administrateur pour obtenir les droits requis',
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               fontSize: 14,
//               color: Colors.grey[500],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // Widget par défaut (fallback)
//   Widget _buildDefaultWidget() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           // Animation de rebond pour l'icône d'erreur
//           TweenAnimationBuilder<double>(
//             duration: const Duration(milliseconds: 1000),
//             tween: Tween(begin: 0, end: 1),
//             curve: Curves.elasticOut,
//             builder: (context, value, child) {
//               return Transform.scale(
//                 scale: value,
//                 child: Icon(
//                   Icons.error_outline,
//                   size: 64,
//                   color: Colors.orange.withOpacity(0.7),
//                 ),
//               );
//             },
//           ),
//           const SizedBox(height: 24),
//           Text(
//             'Type d\'utilisateur non reconnu',
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               fontSize: 20,
//               fontWeight: FontWeight.w600,
//               color: Colors.grey[700],
//             ),
//           ),
//           const SizedBox(height: 16),
//           Text(
//             'Veuillez sélectionner un type d\'utilisateur valide',
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               fontSize: 16,
//               color: Colors.grey[600],
//             ),
//           ),
//           const SizedBox(height: 24),
//           // Bouton animé pour revenir en arrière
//           TweenAnimationBuilder<double>(
//             duration: const Duration(milliseconds: 600),
//             tween: Tween(begin: 0, end: 1),
//             builder: (context, value, child) {
//               return Transform.translate(
//                 offset: Offset(0, 20 * (1 - value)),
//                 child: Opacity(
//                   opacity: value,
//                   child: ElevatedButton.icon(
//                     onPressed: () {
//                       // Action pour revenir ou rafraîchir
//                     },
//                     icon: const Icon(Icons.refresh),
//                     label: const Text('Réessayer'),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: AppColors.orange,
//                       foregroundColor: Colors.white,
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 24,
//                         vertical: 12,
//                       ),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                     ),
//                   ),
//                 ),
//               );
//             },
//           ),
//         ],
//       ),
//     );
//   }
// }
