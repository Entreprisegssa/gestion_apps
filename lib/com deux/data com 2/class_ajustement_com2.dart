import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';

/// CLASSE MISE À JOUR - Modèle pour les ajustements de stock com2 avec gestion par magasin uniquement
class AjustementStockcom2 {
  final String idAjustement;
  final String codeAjustement; // Code de 4 caractères

  // Informations magasin uniquement
  final String idMagasin;
  final String nomMagasin;

  // Informations sur l'origine de l'ajustement
  final String? idBonEntree; // ID du bon d'entrée si applicable
  final String? codeBonEntree; // Code du bon d'entrée si applicable
  final String originAjustement; // manuel, entree, inventaire, etc.

  // Array des produits ajustés
  final List<Map<String, dynamic>>
      produitsAjustes; // Liste des produits avec leurs ajustements

  // Informations générales
  final int nombreProduitsAjustes; // Nombre de produits dans l'ajustement
  final Timestamp dateAjustement;
  final String? ajustePar; // Nom de l'utilisateur
  final String? ajusteParId; // ID de l'utilisateur
  final String? commentaire;
  final String? motifGeneral; // Motif général pour tous les ajustements
  final Timestamp dateCreation;
  final bool isActif;

  AjustementStockcom2({
    required this.idAjustement,
    required this.codeAjustement,
    required this.idMagasin,
    required this.nomMagasin,
    this.idBonEntree,
    this.codeBonEntree,
    this.originAjustement = 'manuel',
    required this.produitsAjustes,
    required this.nombreProduitsAjustes,
    required this.dateAjustement,
    this.ajustePar,
    this.ajusteParId,
    this.commentaire,
    this.motifGeneral,
    required this.dateCreation,
    this.isActif = true,
  });

  // ✅ CORRECTION : Méthode pour obtenir le nom de la collection de stock spécifique au magasin
  String get collectionStockMagasin => 'produits_stock';

  /// Génère un code de 4 caractères aléatoire pour l'ajustement
  static String genererCodeAjustement() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random random = Random();
    return String.fromCharCodes(Iterable.generate(
        4, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
  }

  /// Crée une map pour un produit ajusté avec informations magasin
  static Map<String, dynamic> creerMapProduitAjuste({
    required String idProduit,
    required String nomProduit,
    required String unite,
    required num quantiteAvant,
    required num quantiteAjustee,
    required TypeAjustement typeAjustement,
    required String motifAjustement,
    required String idMagasin,
    required String nomMagasin,
    String? marque,
    String? modele,
    String? categorieNom,
    String? imageUrl,
    String? description,
  }) {
    final quantiteApres = calculerQuantiteApres(
      quantiteAvant: quantiteAvant,
      quantiteAjustee: quantiteAjustee,
      typeAjustement: typeAjustement,
    );

    return {
      'idProduit': idProduit,
      'nomProduit': nomProduit,
      'unite': unite,
      'marque': marque,
      'modele': modele,
      'categorieNom': categorieNom,
      'imageUrl': imageUrl,
      'description': description,
      'idMagasin': idMagasin,
      'nomMagasin': nomMagasin,
      'quantiteAvant': quantiteAvant,
      'quantiteAjustee': quantiteAjustee,
      'quantiteApres': quantiteApres,
      'typeAjustement': typeAjustement.toString().split('.').last,
      'motifAjustement': motifAjustement,
      'dateAjustement': Timestamp.now(),
    };
  }

  /// Calcule la quantité après ajustement
  static num calculerQuantiteApres({
    required num quantiteAvant,
    required num quantiteAjustee,
    required TypeAjustement typeAjustement,
  }) {
    switch (typeAjustement) {
      case TypeAjustement.ajout:
        return quantiteAvant + quantiteAjustee;
      case TypeAjustement.retrait:
        return quantiteAvant - quantiteAjustee;
    }
  }

  /// Vérifie si l'ajustement est valide
  bool get isValidAjustement {
    if (produitsAjustes.isEmpty) return false;
    if (idMagasin.isEmpty || nomMagasin.isEmpty) return false;

    for (var produit in produitsAjustes) {
      final quantiteAjustee = produit['quantiteAjustee'] ?? 0;
      final quantiteApres = produit['quantiteApres'] ?? 0;
      final motif = produit['motifAjustement'] ?? '';
      final produitMagasin = produit['idMagasin'] ?? '';

      if (quantiteAjustee <= 0 ||
          quantiteApres < 0 ||
          motif.isEmpty ||
          produitMagasin != idMagasin) {
        return false;
      }
    }
    return true;
  }

  /// Retourne un produit spécifique par son ID
  Map<String, dynamic>? getProduitById(String idProduit) {
    try {
      return produitsAjustes.firstWhere((p) => p['idProduit'] == idProduit);
    } catch (e) {
      return null;
    }
  }

  /// Retourne tous les produits ajustés pour ce magasin
  List<Map<String, dynamic>> get produitsAjustesMagasin {
    return produitsAjustes
        .where((produit) => produit['idMagasin'] == idMagasin)
        .toList();
  }

  /// Calcule le total des ajustements (positifs et négatifs)
  Map<String, num> get totauxAjustements {
    num totalAjouts = 0;
    num totalRetraits = 0;

    for (var produit in produitsAjustes) {
      final type = produit['typeAjustement'] ?? '';
      final quantite = produit['quantiteAjustee'] ?? 0;

      if (type == 'ajout') {
        totalAjouts += quantite;
      } else if (type == 'retrait') {
        totalRetraits += quantite;
      }
    }

    return {
      'ajouts': totalAjouts,
      'retraits': totalRetraits,
      'net': totalAjouts - totalRetraits,
    };
  }

  /// Obtient le résumé de l'ajustement pour ce magasin
  String get resumeAjustement {
    final totaux = totauxAjustements;
    return 'Magasin $nomMagasin: ${totaux['ajouts']} ajout(s), ${totaux['retraits']} retrait(s) - Net: ${totaux['net']}';
  }

  factory AjustementStockcom2.fromMap(Map<String, dynamic> map) {
    return AjustementStockcom2(
      idAjustement: map['idAjustement'] ?? '',
      codeAjustement: map['codeAjustement'] ?? '',
      idMagasin: map['idMagasin'] ?? '',
      nomMagasin: map['nomMagasin'] ?? '',
      idBonEntree: map['idBonEntree'],
      codeBonEntree: map['codeBonEntree'],
      originAjustement: map['originAjustement'] ?? 'manuel',
      produitsAjustes:
          List<Map<String, dynamic>>.from(map['produitsAjustes'] ?? []),
      nombreProduitsAjustes: map['nombreProduitsAjustes'] ?? 0,
      dateAjustement: map['dateAjustement'] ?? Timestamp.now(),
      ajustePar: map['ajustePar'],
      ajusteParId: map['ajusteParId'],
      commentaire: map['commentaire'],
      motifGeneral: map['motifGeneral'],
      dateCreation: map['dateCreation'] ?? Timestamp.now(),
      isActif: map['isActif'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idAjustement': idAjustement,
      'codeAjustement': codeAjustement,
      'idMagasin': idMagasin,
      'nomMagasin': nomMagasin,
      'idBonEntree': idBonEntree,
      'codeBonEntree': codeBonEntree,
      'originAjustement': originAjustement,
      'produitsAjustes': produitsAjustes,
      'nombreProduitsAjustes': nombreProduitsAjustes,
      'dateAjustement': dateAjustement,
      'ajustePar': ajustePar,
      'ajusteParId': ajusteParId,
      'commentaire': commentaire,
      'motifGeneral': motifGeneral,
      'dateCreation': dateCreation,
      'isActif': isActif,
    };
  }

  /// ✅ CORRECTION : Crée un ajustement basé sur une entrée de stock avec validation magasin
  static AjustementStockcom2 creerAjustementDepuisEntree({
    required EntreeStockcom2 entreeStock,
    required List<Map<String, dynamic>> produitsAjustesData,
    String? ajustePar,
    String? ajusteParId,
    String? commentaire,
    String? motifGeneral,
  }) {
    // Validation : vérifier que tous les produits sont pour le même magasin
    for (var produit in produitsAjustesData) {
      if (produit['idMagasin'] != entreeStock.idMagasin) {
        throw Exception(
            'Tous les produits doivent appartenir au magasin ${entreeStock.nomMagasin}');
      }
    }

    // ✅ CORRECTION : Utiliser la structure magasins_com2/{magasinId}/ajustements
    final idAjustement = FirebaseFirestore.instance
        .collection('magasins_com2')
        .doc(entreeStock.idMagasin)
        .collection('ajustements')
        .doc()
        .id;

    final codeAjustement = genererCodeAjustement();

    return AjustementStockcom2(
      idAjustement: idAjustement,
      codeAjustement: codeAjustement,
      idMagasin: entreeStock.idMagasin,
      nomMagasin: entreeStock.nomMagasin,
      idBonEntree: entreeStock.idEntree,
      codeBonEntree: entreeStock.codeEntree,
      originAjustement: 'entree',
      produitsAjustes: produitsAjustesData,
      nombreProduitsAjustes: produitsAjustesData.length,
      dateAjustement: Timestamp.now(),
      ajustePar: ajustePar,
      ajusteParId: ajusteParId,
      commentaire: commentaire,
      motifGeneral: motifGeneral ??
          'Ajustement basé sur le bon d\'entrée ${entreeStock.codeEntree} - Magasin ${entreeStock.nomMagasin}',
      dateCreation: Timestamp.now(),
      isActif: true,
    );
  }

  /// ✅ CORRECTION : Crée un ajustement manuel avec validation magasin
  static AjustementStockcom2 creerAjustementManuel({
    required String idMagasin,
    required String nomMagasin,
    required List<Map<String, dynamic>> produitsAjustesData,
    String? ajustePar,
    String? ajusteParId,
    String? commentaire,
    String? motifGeneral,
  }) {
    // Validation magasin
    if (idMagasin.isEmpty || nomMagasin.isEmpty) {
      throw Exception('ID et nom du magasin sont obligatoires');
    }

    // Validation : vérifier que tous les produits sont pour le même magasin
    for (var produit in produitsAjustesData) {
      if (produit['idMagasin'] != idMagasin) {
        throw Exception(
            'Tous les produits doivent appartenir au magasin $nomMagasin');
      }
    }

    // ✅ CORRECTION : Utiliser la structure magasins_com2/{magasinId}/ajustements
    final idAjustement = FirebaseFirestore.instance
        .collection('magasins_com2')
        .doc(idMagasin)
        .collection('ajustements')
        .doc()
        .id;

    final codeAjustement = genererCodeAjustement();

    return AjustementStockcom2(
      idAjustement: idAjustement,
      codeAjustement: codeAjustement,
      idMagasin: idMagasin,
      nomMagasin: nomMagasin,
      idBonEntree: null,
      codeBonEntree: null,
      originAjustement: 'manuel',
      produitsAjustes: produitsAjustesData,
      nombreProduitsAjustes: produitsAjustesData.length,
      dateAjustement: Timestamp.now(),
      ajustePar: ajustePar,
      ajusteParId: ajusteParId,
      commentaire: commentaire,
      motifGeneral: motifGeneral ?? 'Ajustement manuel - Magasin $nomMagasin',
      dateCreation: Timestamp.now(),
      isActif: true,
    );
  }

  /// ✅ CORRECTION : Crée un ajustement à partir d'un inventaire
  static AjustementStockcom2 creerAjustementInventaire({
    required String idMagasin,
    required String nomMagasin,
    required List<Map<String, dynamic>> produitsAjustesData,
    required String idInventaire,
    required String codeInventaire,
    String? ajustePar,
    String? ajusteParId,
    String? commentaire,
  }) {
    // ✅ CORRECTION : Utiliser la structure magasins_com2/{magasinId}/ajustements
    final idAjustement = FirebaseFirestore.instance
        .collection('magasins_com2')
        .doc(idMagasin)
        .collection('ajustements')
        .doc()
        .id;

    final codeAjustement = genererCodeAjustement();

    return AjustementStockcom2(
      idAjustement: idAjustement,
      codeAjustement: codeAjustement,
      idMagasin: idMagasin,
      nomMagasin: nomMagasin,
      idBonEntree: idInventaire,
      codeBonEntree: codeInventaire,
      originAjustement: 'inventaire',
      produitsAjustes: produitsAjustesData,
      nombreProduitsAjustes: produitsAjustesData.length,
      dateAjustement: Timestamp.now(),
      ajustePar: ajustePar,
      ajusteParId: ajusteParId,
      commentaire: commentaire,
      motifGeneral:
          'Ajustement suite à inventaire $codeInventaire - Magasin $nomMagasin',
      dateCreation: Timestamp.now(),
      isActif: true,
    );
  }

  /// Obtient les statistiques de l'ajustement
  Map<String, dynamic> get statistiques {
    final totaux = totauxAjustements;

    return {
      'codeAjustement': codeAjustement,
      'magasin': {
        'id': idMagasin,
        'nom': nomMagasin,
      },
      'origine': originAjustement,
      'nombreProduits': nombreProduitsAjustes,
      'totaux': totaux,
      'resume': resumeAjustement,
      'dateAjustement': dateAjustement.toDate(),
      'ajustePar': ajustePar,
      'isValide': isValidAjustement,
    };
  }

  @override
  String toString() {
    return 'AjustementStockcom2(code: $codeAjustement, magasin: $nomMagasin, produits: $nombreProduitsAjustes, origine: $originAjustement)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is AjustementStockcom2 &&
        other.idAjustement == idAjustement &&
        other.idMagasin == idMagasin;
  }

  @override
  int get hashCode {
    return Object.hash(idAjustement, idMagasin);
  }
}

/// Énumération pour les types d'ajustement
enum TypeAjustement {
  ajout, // Ajout de stock
  retrait, // Retrait de stock
}

/// Extension pour TypeAjustement
extension TypeAjustementExtension on TypeAjustement {
  String get nom {
    switch (this) {
      case TypeAjustement.ajout:
        return 'Ajout';
      case TypeAjustement.retrait:
        return 'Retrait';
    }
  }

  String get description {
    switch (this) {
      case TypeAjustement.ajout:
        return 'Ajouter des produits au stock';
      case TypeAjustement.retrait:
        return 'Retirer des produits du stock';
    }
  }

  IconData get icone {
    switch (this) {
      case TypeAjustement.ajout:
        return Icons.add_circle;
      case TypeAjustement.retrait:
        return Icons.remove_circle;
    }
  }

  Color get couleur {
    switch (this) {
      case TypeAjustement.ajout:
        return Colors.green;
      case TypeAjustement.retrait:
        return Colors.red;
    }
  }
}
