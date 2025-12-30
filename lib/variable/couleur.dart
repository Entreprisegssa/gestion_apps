import 'package:flutter/material.dart';

class AppColors {
  // Palette dynamique teal/coral - Idéale pour applications de gestion de projets, collaboration
  static const Color vert = Color(
    0xFF0D9488,
  ); // Teal profond - couleur principale
  static const Color jaune = Color(
    0xFF14B8A6,
  ); // Teal moyen - couleur secondaire
  static Color orange = Color(0xFFFF7849); // Coral chaud - couleur d'accent
  static const Color blanc = Color.fromARGB(255, 255, 255, 255);
  static const Color noir = Color(0x00000000);
  static const Color gris = Color.fromARGB(255, 117, 116, 116);

  // Dégradé combinant les trois couleurs
  static LinearGradient gradient = LinearGradient(
    colors: [vert, orange, jaune],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
