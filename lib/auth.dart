// import 'package:firebase_auth/firebase_auth.dart';

// class AuthService {
//   final FirebaseAuth _auth = FirebaseAuth.instance;
  
//   /// Convertit un numéro de téléphone en format email
//   /// Example: "0102030405" -> "0102030405@gestion-apps.com"
//   String _convertPhoneToEmail(String phone) {
//     // Nettoyer le numéro de téléphone (enlever les espaces et tirets)
//     String cleanPhone = phone.replaceAll(RegExp(r'[\s-]'), '');
    
//     // Si le numéro commence par +225, le supprimer
//     if (cleanPhone.startsWith('+225')) {
//       cleanPhone = cleanPhone.substring(4);
//     }
//     // Si le numéro commence par 225, le supprimer
//     else if (cleanPhone.startsWith('225')) {
//       cleanPhone = cleanPhone.substring(3);
//     }
    
//     return '$cleanPhone@gestion-apps.com';
//   }
  
//   /// Vérifie si le numéro de téléphone est valide
//   bool _isValidPhoneNumber(String phone) {
//     // Nettoyer le numéro
//     String cleanPhone = phone.replaceAll(RegExp(r'[\s-]'), '');
    
//     // Vérifier si le numéro (sans code pays) a 10 chiffres
//     if (cleanPhone.startsWith('+225') || cleanPhone.startsWith('225')) {
//       cleanPhone = cleanPhone.replaceAll(RegExp(r'^\+225|^225'), '');
//     }
    
//     // Vérifier que le numéro contient exactement 10 chiffres
//     return RegExp(r'^\d{10}$').hasMatch(cleanPhone);
//   }
  
//   /// Connexion avec numéro de téléphone et mot de passe
//   Future<UserCredential?> signInWithPhone({
//     required String phone,
//     required String password,
//   }) async {
//     if (!_isValidPhoneNumber(phone)) {
//       throw 'Numéro de téléphone invalide. Veuillez entrer un numéro à 10 chiffres.';
//     }
    
//     try {
//       final email = _convertPhoneToEmail(phone);
//       final UserCredential userCredential =
//           await _auth.signInWithEmailAndPassword(
//         email: email,
//         password: password,
//       );
//       return userCredential;
//     } on FirebaseAuthException catch (e) {
//       throw _handleAuthException(e);
//     }
//   }
  
//   /// Création de compte avec numéro de téléphone et mot de passe
//   Future<UserCredential?> createAccountWithPhone({
//     required String phone,
//     required String password,
//   }) async {
//     if (!_isValidPhoneNumber(phone)) {
//       throw 'Numéro de téléphone invalide. Veuillez entrer un numéro à 10 chiffres.';
//     }
    
//     try {
//       final email = _convertPhoneToEmail(phone);
//       final UserCredential userCredential =
//           await _auth.createUserWithEmailAndPassword(
//         email: email,
//         password: password,
//       );
//       return userCredential;
//     } on FirebaseAuthException catch (e) {
//       throw _handleAuthException(e);
//     }
//   }
  
//   /// Déconnexion
//   Future<void> signOut() async {
//     await _auth.signOut();
//   }
  
//   /// Obtenir l'utilisateur actuel
//   User? get currentUser => _auth.currentUser;
  
//   /// Obtenir l'ID de l'utilisateur actuel
//   String? getCurrentUserId() {
//     return currentUser?.uid;
//   }
  
//   /// Vérifier si l'utilisateur est connecté
//   bool isUserLoggedIn() {
//     return currentUser != null;
//   }
  
//   /// Gestion des erreurs Firebase Auth
//   String _handleAuthException(FirebaseAuthException e) {
//     switch (e.code) {
//       case 'user-not-found':
//         return 'Aucun compte trouvé avec ce numéro de téléphone.';
//       case 'wrong-password':
//         return 'Mot de passe incorrect.';
//       case 'invalid-email':
//         return 'Numéro de téléphone invalide.';
//       case 'user-disabled':
//         return 'Ce compte a été désactivé.';
//       case 'email-already-in-use':
//         return 'Un compte existe déjà avec ce numéro de téléphone.';
//       case 'operation-not-allowed':
//         return 'Cette opération n\'est pas autorisée.';
//       case 'weak-password':
//         return 'Le mot de passe est trop faible.';
//       default:
//         return 'Une erreur s\'est produite: ${e.message}';
//     }
//   }
// }