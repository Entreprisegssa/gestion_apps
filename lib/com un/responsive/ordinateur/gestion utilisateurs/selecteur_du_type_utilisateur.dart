// // widgets/user_type_selector.dart
// import 'package:flutter/material.dart';
// import 'package:gestion_apps/variable/couleur.dart';

// class UserTypeSelector extends StatelessWidget {
//   final String selectedType;
//   final Function(String) onTypeSelected;

//   const UserTypeSelector({
//     super.key,
//     required this.selectedType,
//     required this.onTypeSelected,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Titre de la section
//           const Text(
//             'TYPE D\'UTILISATEUR',
//             style: TextStyle(
//               fontSize: 14,
//               fontWeight: FontWeight.w600,
//               color: AppColors.gris,
//             ),
//           ),

//           const SizedBox(height: 12),

//           // Sélecteurs de type d'utilisateur
//           Row(
//             children: [
//               // Commodities 1
//               Expanded(
//                 child: _buildTypeCard(
//                   type: 'Commodities 1',
//                   icon: Icons.store_outlined,
//                   color: Colors.green,
//                   isSelected: selectedType == 'Commodities 1',
//                   onTap: () => onTypeSelected('Commodities 1'),
//                 ),
//               ),

//               const SizedBox(width: 8),

//               // Commodities 2
//               Expanded(
//                 child: _buildTypeCard(
//                   type: 'Commodities 2',
//                   icon: Icons.storefront_outlined,
//                   color: AppColors.orange,
//                   isSelected: selectedType == 'Commodities 2',
//                   onTap: () => onTypeSelected('Commodities 2'),
//                 ),
//               ),

//               const SizedBox(width: 8),
//               // Yédié
//               Expanded(
//                 child: _buildTypeCard(
//                   type: 'Yédié',
//                   icon: Icons.business_center_outlined,
//                   color: Colors.green,
//                   isSelected: selectedType == 'Yédié',
//                   onTap: () => onTypeSelected('Yédié'),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildTypeCard({
//     required String type,
//     required IconData icon,
//     required Color color,
//     required bool isSelected,
//     required VoidCallback onTap,
//   }) {
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
//         decoration: BoxDecoration(
//           color: isSelected ? color.withOpacity(0.1) : Colors.white,
//           border: Border.all(
//             color: isSelected ? color : Colors.grey.shade300,
//             width: isSelected ? 2 : 1,
//           ),
//           borderRadius: BorderRadius.circular(8),
//           boxShadow: isSelected
//               ? [
//                   BoxShadow(
//                     color: color.withOpacity(0.15),
//                     blurRadius: 4,
//                     spreadRadius: 0,
//                     offset: const Offset(0, 1),
//                   ),
//                 ]
//               : [
//                   BoxShadow(
//                     color: Colors.black.withOpacity(0.03),
//                     blurRadius: 1,
//                     spreadRadius: 0,
//                     offset: const Offset(0, 1),
//                   ),
//                 ],
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             // Icône
//             Container(
//               width: 32,
//               height: 32,
//               decoration: BoxDecoration(
//                 color: isSelected ? color : color.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Icon(
//                 icon,
//                 color: isSelected ? Colors.white : color,
//                 size: 18,
//               ),
//             ),

//             const SizedBox(height: 6),

//             // Nom du type
//             Text(
//               type,
//               style: TextStyle(
//                 fontSize: 11,
//                 fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
//                 color: isSelected ? color : AppColors.gris,
//               ),
//               textAlign: TextAlign.center,
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//             ),

//             // Indicateur de sélection
//             if (isSelected) ...[
//               const SizedBox(height: 3),
//               Container(
//                 width: 4,
//                 height: 4,
//                 decoration: BoxDecoration(
//                   color: color,
//                   shape: BoxShape.circle,
//                 ),
//               ),
//             ] else ...[
//               const SizedBox(height: 7), // Pour maintenir la hauteur constante
//             ],
//           ],
//         ),
//       ),
//     );
//   }
// }
